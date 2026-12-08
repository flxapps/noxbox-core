// The owner's denoise and sharpen, drawn the way the app draws them: a port of
// applyDetail in packages/core_media/lib/src/photo_detail.dart, step for step,
// with the same constants, the same float32 planes and the same order of
// arithmetic, so a shared photo looks as it does in the app. A change there is
// made here too. build.dart puts it in front of tone.js, which runs it after
// the tone, on the same worker or on the page in slices.
'use strict';
(function (scope) {
  // Luma bands go out to about this many pixels of the original, colour ones
  // to this many; coarser noise is rare in a finished photo.
  const LUMA_REACH = 16;
  const CHROMA_REACH = 48;

  // Colour works at about this many original pixels per sample, and at no
  // less than half the buffer's resolution.
  const CHROMA_STEP = 4;

  // Where a band's local RMS stands at this many noise sigmas (times denoise)
  // a coefficient keeps half of itself. Colour has the higher bar.
  const LUMA_BAR = 2.5;
  const CHROMA_BAR = 5;

  // The bar for colour drops where the luma of the same band stands this many
  // sigmas above its noise; on a strong edge to this share.
  const EDGE_SIGMAS = 3;
  const EDGE_FLOOR = 0.2;

  // The unsharp mask's Gaussian in original pixels. It fades out between these
  // radii in buffer pixels.
  const SHARPEN_RADIUS = 1.2;
  const FADE_FROM = 0.25;
  const FADE_WIDTH = 0.25;

  // Sharpen at 1 adds this much of the detail again; detail at this many noise
  // sigmas gets half of it.
  const SHARPEN_GAIN = 2.0;
  const SHARPEN_BAR = 2.5;

  // A sharpened pixel goes this share of its 3 by 3 neighbourhood's range,
  // plus this many levels, past the neighbourhood's darkest or lightest pixel
  // at most.
  const OVERSHOOT = 0.08;
  const OVERSHOOT_LEVELS = 1;

  // Ranges of lightness with a noise level of their own, and how many blocks
  // one needs before its level counts.
  const BINS = 8;
  const MIN_BLOCKS = 4;

  // A range's noise is the RMS of its block at this share from the quietest.
  const QUIET_SHARE = 0.1;

  // No range's level goes above another's by more than this factor per range
  // between them.
  const RANGE_STEP = 1.25;

  // For denoise, a range's level may go above the next lighter range's by
  // this factor instead: towards black the sRGB curve and a tone that lifts
  // the shadows stretch the noise most. Sharpening keeps RANGE_STEP.
  const DARKER_STEP = 2;

  // A band's noise is at most this many times the next finer band's: a
  // camera's noise reduction leaves blotches that a coarser band holds more
  // of, content grows faster still.
  const BAND_STEP = 1.5;

  // Blocks on the darkest or lightest few levels say nothing about the noise.
  const CLIP_MARGIN = 3;

  // In a coefficient's local energy the coefficient itself counts this much
  // against each of its eight neighbours.
  const CENTRE_WEIGHT = 0.5;
  const CENTRE_REST = 1 - CENTRE_WEIGHT;
  const ENERGY_NORM = 1 / (8 + CENTRE_WEIGHT);

  const MIN_SIDE = 8;

  // Rows between two pauses when the page runs it in slices.
  const SLICE_ROWS = 16;

  // Luma weights, BT.601 like the JPEG colour transform.
  const W_R = 0.299;
  const W_G = 0.587;
  const W_B = 0.114;

  // The long side of an original whose size is not known: a 12 MP photo's.
  const ASSUMED_ORIGINAL_SIDE = 4032;

  const clampTo = (v, lo, hi) => v < lo ? lo : v > hi ? hi : v;

  const unitOf = (v) => typeof v === 'number' && Number.isFinite(v) ? clampTo(v, 0, 1) : 0;

  const level = (v) => v <= 0 ? 0 : v >= 255 ? 255 : Math.trunc(v);

  const byte = (v) => v <= 0 ? 0 : v >= 255 ? 255 : Math.trunc(v + 0.5);

  // Wavelet bands needed to reach [reach] pixels, from 1 to [most].
  const levels = (reach, most) => reach <= 2 ? 1 : Math.min(most, Math.round(Math.log(reach) / Math.LN2));

  // [i] reflected into 0 until [n], for filters that reach past an edge.
  function mirror(i, n) {
    if (i < 0) i = -i;
    if (i >= n) i = 2 * n - 2 - i;
    return i < 0 ? 0 : i >= n ? n - 1 : i;
  }

  // Float planes of one size, handed back when done so the next step reuses
  // them.
  class Planes {
    constructor(size) {
      this.size = size;
      this.free = [];
    }

    take() {
      return this.free.length === 0 ? new Float32Array(this.size) : this.free.pop();
    }

    give(plane) {
      this.free.push(plane);
    }

    // Lets go of the planes handed back, so the result can have their room.
    drop() {
      this.free.length = 0;
    }
  }

  // The B3 spline [1 4 6 4 1] / 16 with [step] - 1 holes between its taps,
  // across and then down: one level of the undecimated wavelet split.
  function* spline(src, dst, tmp, w, h, step) {
    const s2 = 2 * step;
    const lo = Math.min(s2, w);
    const hi = Math.max(lo, w - s2);
    for (let y = 0; y < h; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const o = y * w;
      for (let i = o + lo; i < o + hi; i++) {
        tmp[i] = (src[i - s2] + src[i + s2] + 4 * (src[i - step] + src[i + step]) + 6 * src[i]) * 0.0625;
      }
      for (let x = 0; x < w; x++) {
        if (x === lo) x = hi;
        if (x >= w) break;
        tmp[o + x] = (src[o + mirror(x - s2, w)] + src[o + mirror(x + s2, w)] +
          4 * (src[o + mirror(x - step, w)] + src[o + mirror(x + step, w)]) +
          6 * src[o + x]) * 0.0625;
      }
    }
    for (let y = 0; y < h; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const o = y * w;
      const a = mirror(y - s2, h) * w;
      const b = mirror(y - step, h) * w;
      const c = mirror(y + step, h) * w;
      const e = mirror(y + s2, h) * w;
      for (let x = 0; x < w; x++) {
        dst[o + x] = (tmp[a + x] + tmp[e + x] + 4 * (tmp[b + x] + tmp[c + x]) + 6 * tmp[o + x]) * 0.0625;
      }
    }
  }

  // A sampled Gaussian of [sigma] pixels, across and then down.
  function* gauss(src, dst, tmp, w, h, sigma) {
    const r = Math.max(1, Math.ceil(3 * sigma));
    const kernel = new Float64Array(r + 1);
    let total = 0;
    for (let j = 0; j <= r; j++) {
      kernel[j] = Math.exp(-j * j / (2 * sigma * sigma));
      total += j === 0 ? kernel[j] : 2 * kernel[j];
    }
    for (let j = 0; j <= r; j++) kernel[j] /= total;
    const k0 = kernel[0];
    const lo = Math.min(r, w);
    const hi = Math.max(lo, w - r);
    for (let y = 0; y < h; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const o = y * w;
      for (let i = o + lo; i < o + hi; i++) {
        let v = k0 * src[i];
        for (let j = 1; j <= r; j++) v += kernel[j] * (src[i - j] + src[i + j]);
        tmp[i] = v;
      }
      for (let x = 0; x < w; x++) {
        if (x === lo) x = hi;
        if (x >= w) break;
        let v = k0 * src[o + x];
        for (let j = 1; j <= r; j++) {
          v += kernel[j] * (src[o + mirror(x - j, w)] + src[o + mirror(x + j, w)]);
        }
        tmp[o + x] = v;
      }
    }
    const rows = new Int32Array(2 * r + 1);
    for (let y = 0; y < h; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      for (let j = -r; j <= r; j++) rows[j + r] = mirror(y + j, h) * w;
      const o = y * w;
      for (let x = 0; x < w; x++) {
        let v = k0 * tmp[o + x];
        for (let j = 1; j <= r; j++) v += kernel[j] * (tmp[rows[r - j] + x] + tmp[rows[r + j] + x]);
        dst[o + x] = v;
      }
    }
  }

  const numeric = (a, b) => a - b;

  // Sums of a band's square and of the lightness in square blocks of [size]
  // pixels, from which sigma() reads the band's noise.
  class Blocks {
    constructor(width, height, size) {
      const count = Math.trunc((width + size - 1) / size) * Math.trunc((height + size - 1) / size);
      this.width = width;
      this.size = size;
      this.columns = Math.trunc((width + size - 1) / size);
      this.sq = new Float64Array(count);
      this.lit = new Float64Array(count);
      this.count = new Int32Array(count);
    }

    // Adds row [y]: the band's [squares] from 0 until width, and the
    // lightness from [light] at [o] on.
    add(y, squares, light, o) {
      const { width, size, sq, lit, count } = this;
      let c = Math.trunc(y / size) * this.columns;
      for (let x = 0; x < width; c++) {
        const end = Math.min(width, x + size);
        let s = 0;
        let l = 0;
        for (let i = x; i < end; i++) {
          s += squares[i];
          l += light[o + i];
        }
        sq[c] += s;
        lit[c] += l;
        count[c] += end - x;
        x = end;
      }
    }

    // The band's noise in each of BINS ranges of lightness, as a standard
    // deviation: the RMS of a block near the quietest in each range, held near
    // the ranges that have flat parts, by RANGE_STEP or [darker] above a
    // lighter range, and, when [finer] is given, near the band below times
    // [falloff].
    sigma(finer = null, falloff = 1, darker = RANGE_STEP) {
      const { sq, lit, count, size } = this;
      const ranges = [];
      for (let i = 0; i < BINS; i++) ranges.push([]);
      const all = [];
      for (let c = 0; c < sq.length; c++) {
        const n = count[c];
        if (n * 2 < size * size) continue;
        const l = lit[c] / n;
        if (l < CLIP_MARGIN || l > 255 - CLIP_MARGIN) continue;
        const rms = Math.sqrt(sq[c] / n);
        ranges[Math.min(BINS - 1, Math.trunc(l * BINS / 256))].push(rms);
        all.push(rms);
      }
      const quiet = (values) => {
        values.sort(numeric);
        return values[Math.floor(values.length * QUIET_SHARE)];
      };

      const own = new Float64Array(BINS).fill(-1);
      let known = false;
      for (let bin = 0; bin < BINS; bin++) {
        if (ranges[bin].length < MIN_BLOCKS) continue;
        own[bin] = quiet(ranges[bin]);
        known = true;
      }
      const sigma = new Float64Array(BINS);
      if (!known) {
        if (all.length > 0) sigma.fill(quiet(all));
      } else {
        for (let bin = 0; bin < BINS; bin++) {
          let s = Infinity;
          for (let o = 0; o < BINS; o++) {
            if (own[o] < 0) continue;
            const t = own[o] * Math.pow(o > bin ? darker : RANGE_STEP, Math.abs(o - bin));
            if (t < s) s = t;
          }
          sigma[bin] = s;
        }
      }
      if (finer) {
        for (let bin = 0; bin < BINS; bin++) sigma[bin] = Math.min(sigma[bin], finer[bin] * falloff);
      }
      return sigma;
    }
  }

  // (gain * sigma)^4 for each lightness from 0 to 255, [sigma] given per range
  // and interpolated between the ranges' centres.
  function bars(sigma, gain) {
    const table = new Float32Array(256);
    const span = 256 / BINS;
    for (let v = 0; v < 256; v++) {
      const p = clampTo((v + 0.5) / span - 0.5, 0, BINS - 1);
      const b0 = Math.floor(p);
      const b1 = Math.min(b0 + 1, BINS - 1);
      const s = (sigma[b0] + (sigma[b1] - sigma[b0]) * (p - b0)) * gain;
      const s2 = s * s;
      table[v] = Math.max(1e-9, s2 * s2);
    }
    return table;
  }

  // Each pixel's (a - b)^2, or the mean of that and (a2 - b2)^2 when they are
  // given, summed with the pixels [step] to its left and right into [out], and
  // added to [blocks] with [light] as the lightness.
  function* energy(a, b, out, row, w, h, step, blocks, light, a2, b2) {
    for (let y = 0; y < h; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const o = y * w;
      if (a2 && b2) {
        for (let x = 0; x < w; x++) {
          const i = o + x;
          const u = a[i] - b[i];
          const v = a2[i] - b2[i];
          row[x] = (u * u + v * v) * 0.5;
        }
      } else {
        for (let x = 0; x < w; x++) {
          const v = a[o + x] - b[o + x];
          row[x] = v * v;
        }
      }
      blocks.add(y, row, light, o);
      for (let x = 0; x < w; x++) {
        if (x < step || x >= w - step) {
          out[o + x] = row[mirror(x - step, w)] + row[x] + row[mirror(x + step, w)];
        } else {
          out[o + x] = row[x - step] + row[x] + row[x + step];
        }
      }
    }
  }

  // Adds band c - next to [acc], each coefficient w kept as w e^2 / (e^2 + t^4)
  // by its local energy e from the row sums [sums] against the bars [t4],
  // looked up by next.
  function* shrink(c, next, sums, acc, t4, w, h, step) {
    for (let row = 0; row < h; row++) {
      if (row % SLICE_ROWS === 0 && row > 0) yield;
      const o = row * w;
      const up = (mirror(row - step, h) - row) * w;
      const down = (mirror(row + step, h) - row) * w;
      for (let i = o; i < o + w; i++) {
        const n = next[i];
        const v = c[i] - n;
        const e = (sums[i] + sums[i + up] + sums[i + down] - CENTRE_REST * v * v) * ENERGY_NORM;
        const e2 = e * e;
        const l = n <= 0 ? 0 : n >= 255 ? 255 : Math.trunc(n);
        acc[i] += v * e2 / (e2 + t4[l]);
      }
    }
  }

  // [from] added to [to], the first [n] values.
  function addInto(to, from, n) {
    for (let i = 0; i < n; i++) to[i] += from[i];
  }

  // The luma with its noise taken out, one wavelet band per step. Hands [y]
  // back to [planes].
  function* denoiseLuma(y, w, h, d, k, planes) {
    const n = w * h;
    const depth = levels(LUMA_REACH / k, 4);
    let c = y;
    let next = planes.take();
    const tmp = planes.take();
    const acc = planes.take().fill(0, 0, n);
    let sigma = null;
    const line = new Float32Array(w);
    for (let j = 0; j < depth; j++) {
      const step = 1 << j;
      yield* spline(c, next, tmp, w, h, step);
      const blocks = new Blocks(w, h, j === 0 ? 16 : 32);
      yield* energy(c, next, tmp, line, w, h, step, blocks, next);
      sigma = blocks.sigma(sigma, BAND_STEP, DARKER_STEP);
      yield* shrink(c, next, tmp, acc, bars(sigma, LUMA_BAR * d), w, h, step);
      const t = c;
      c = next;
      next = t;
    }
    addInto(acc, c, n);
    planes.give(c);
    planes.give(next);
    planes.give(tmp);
    return acc;
  }

  // The colour version of shrink: both bands go by their joint energy [sums]
  // against [t4], and the bar drops by the luma band's energy [edges] against
  // [e4], all looked up by the coarser luma [ny].
  function* shrinkColour(ny, edges, cb, nb, cr, nr, sums, fixB, fixR, e4, t4, w, h, step) {
    for (let row = 0; row < h; row++) {
      if (row % SLICE_ROWS === 0 && row > 0) yield;
      const o = row * w;
      const up = (mirror(row - step, h) - row) * w;
      const down = (mirror(row + step, h) - row) * w;
      for (let i = o; i < o + w; i++) {
        const n = ny[i];
        const l = n <= 0 ? 0 : n >= 255 ? 255 : Math.trunc(n);
        const edge = (edges[i] + edges[i + up] + edges[i + down]) * (1 / 9);
        const guard = e4[l] / (e4[l] + edge * edge);
        const bar = t4[l] * (EDGE_FLOOR + (1 - EDGE_FLOOR) * guard);
        const e = (sums[i] + sums[i + up] + sums[i + down]) * (1 / 9);
        const e2 = e * e;
        const keep = e2 / (e2 + bar + 1e-9);
        fixB[i] += (cb[i] - nb[i]) * keep;
        fixR[i] += (cr[i] - nr[i]) * keep;
      }
    }
  }

  // Per pixel column of a bilinear upsampling from [columns] cells of
  // [factor] pixels: the cell either side and the share of the right one.
  class Upsample {
    constructor(width, factor, columns) {
      this.left = new Int32Array(width);
      this.right = new Int32Array(width);
      this.frac = new Float32Array(width);
      for (let x = 0; x < width; x++) {
        const g = clampTo((x + 0.5) / factor - 0.5, 0, columns - 1);
        const g0 = Math.floor(g);
        this.left[x] = g0;
        this.right[x] = Math.min(g0 + 1, columns - 1);
        this.frac[x] = g - g0;
      }
    }

    at(row, x) {
      const a = row[this.left[x]];
      return a + (row[this.right[x]] - a) * this.frac[x];
    }
  }

  // The small planes' sums made means by each cell's pixel [count].
  function averageCells(yl, bl, rl, count, m) {
    for (let c = 0; c < m; c++) {
      const s = 1 / count[c];
      yl[c] *= s;
      bl[c] *= s;
      rl[c] *= s;
    }
  }

  // What the coarsest band [cb] and [cr] changed against the small planes
  // [bl] and [rl], added to the fixes.
  function addCoarse(fixB, fixR, cb, cr, bl, rl, m) {
    for (let i = 0; i < m; i++) {
      fixB[i] += cb[i] - bl[i];
      fixR[i] += cr[i] - rl[i];
    }
  }

  // Colour noise taken out at a fraction of the resolution: small planes of
  // luma, B - Y and R - Y through the same shrinkage as the luma with a higher
  // bar, and the bar for the fine colour detail they cannot hold.
  function* chromaOf(rgba, luma, width, height, d, k) {
    let f = Math.max(2, Math.round(CHROMA_STEP / k));
    while (f > 1 && (width < f * MIN_SIDE || height < f * MIN_SIDE)) f--;
    const lw = Math.trunc((width + f - 1) / f);
    const lh = Math.trunc((height + f - 1) / f);
    const m = lw * lh;
    const yl = new Float32Array(m);
    const bl = new Float32Array(m);
    const rl = new Float32Array(m);
    const count = new Float32Array(m);
    for (let y = 0; y < height; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const row = Math.trunc(y / f) * lw;
      const o = y * width;
      for (let c = 0; c < lw; c++) {
        const end = Math.min(width, (c + 1) * f);
        let sy = 0;
        let sb = 0;
        let sr = 0;
        for (let x = c * f; x < end; x++) {
          const l = luma[o + x];
          const p = (o + x) * 4;
          sy += l;
          sb += rgba[p + 2] - l;
          sr += rgba[p] - l;
        }
        yl[row + c] += sy;
        bl[row + c] += sb;
        rl[row + c] += sr;
        count[row + c] += end - c * f;
      }
    }
    averageCells(yl, bl, rl, count, m);

    const depth = levels(CHROMA_REACH / (f * k), 5);
    let cy = yl;
    let cb = Float32Array.from(bl);
    let cr = Float32Array.from(rl);
    let ny = new Float32Array(m);
    let nb = new Float32Array(m);
    let nr = new Float32Array(m);
    const tmp = new Float32Array(m);
    const ey = new Float32Array(m);
    const ec = new Float32Array(m);
    const line = new Float32Array(lw);
    const fixB = new Float32Array(m);
    const fixR = new Float32Array(m);
    let sy = null;
    let sc = null;
    for (let j = 0; j < depth; j++) {
      const step = 1 << j;
      yield* spline(cy, ny, tmp, lw, lh, step);
      yield* spline(cb, nb, tmp, lw, lh, step);
      yield* spline(cr, nr, tmp, lw, lh, step);
      const block = j === 0 ? 8 : 16;
      const blocksY = new Blocks(lw, lh, block);
      const blocksC = new Blocks(lw, lh, block);
      yield* energy(cy, ny, ey, line, lw, lh, step, blocksY, ny);
      yield* energy(cb, nb, ec, line, lw, lh, step, blocksC, ny, cr, nr);
      sy = blocksY.sigma(sy, BAND_STEP, DARKER_STEP);
      sc = blocksC.sigma(sc, BAND_STEP, DARKER_STEP);
      const e4 = bars(sy, EDGE_SIGMAS);
      const t4 = bars(sc, CHROMA_BAR * d);
      yield* shrinkColour(ny, ey, cb, nb, cr, nr, ec, fixB, fixR, e4, t4, lw, lh, step);
      let t = cy;
      cy = ny;
      ny = t;
      t = cb;
      cb = nb;
      nb = t;
      t = cr;
      cr = nr;
      nr = t;
    }
    addCoarse(fixB, fixR, cb, cr, bl, rl, m);

    const up = new Upsample(width, f, lw);
    const fine = yield* fineBars(rgba, width, height, f, lw, lh, bl, rl, d);
    return { factor: f, columns: lw, rows: lh, up, blue: bl, red: rl, blueFix: fixB, redFix: fixR, fine };
  }

  // Row [y] of a full-size picture interpolated between the rows of [plane]
  // of [chroma].
  function chromaRow(chroma, plane, out, y) {
    const { factor, rows, columns } = chroma;
    const g = clampTo((y + 0.5) / factor - 0.5, 0, rows - 1);
    const g0 = Math.floor(g);
    const t = g - g0;
    const a = g0 * columns;
    const b = Math.min(g0 + 1, rows - 1) * columns;
    for (let c = 0; c < columns; c++) out[c] = plane[a + c] + (plane[b + c] - plane[a + c]) * t;
  }

  // The bar for the colour detail finer than the small planes, from its noise
  // on a grid of every other pixel.
  function* fineBars(rgba, width, height, factor, columns, rows, blue, red, d) {
    const sw = Math.trunc(width / 2);
    const sh = Math.trunc(height / 2);
    const squares = new Float32Array(sw);
    const light = new Float32Array(sw);
    const rowB = new Float32Array(columns);
    const rowR = new Float32Array(columns);
    const up = new Upsample(width, factor, columns);
    const blocks = new Blocks(sw, sh, 8);
    for (let sy = 0; sy < sh; sy++) {
      if (sy % SLICE_ROWS === 0 && sy > 0) yield;
      const y = sy * 2;
      const g = clampTo((y + 0.5) / factor - 0.5, 0, rows - 1);
      const g0 = Math.floor(g);
      const t = g - g0;
      const a = g0 * columns;
      const b = Math.min(g0 + 1, rows - 1) * columns;
      for (let c = 0; c < columns; c++) {
        rowB[c] = blue[a + c] + (blue[b + c] - blue[a + c]) * t;
        rowR[c] = red[a + c] + (red[b + c] - red[a + c]) * t;
      }
      for (let sx = 0; sx < sw; sx++) {
        const x = sx * 2;
        const p = (y * width + x) * 4;
        const r = rgba[p];
        const b = rgba[p + 2];
        const l = W_R * r + W_G * rgba[p + 1] + W_B * b;
        const fb = b - l - up.at(rowB, x);
        const fr = r - l - up.at(rowR, x);
        squares[sx] = (fb * fb + fr * fr) * 0.5;
        light[sx] = l;
      }
      blocks.add(sy, squares, light, 0);
    }
    return bars(blocks.sigma(null, 1, DARKER_STEP), CHROMA_BAR * d);
  }

  // [y] with an unsharp mask of [radius] pixels at [amount] from 0 to 1, the
  // detail cored against its own noise and the result held to the range of the
  // pixel's 3 by 3 neighbourhood plus a little. Hands [y] back to [planes].
  function* sharpenLuma(y, w, h, amount, radius, planes) {
    const blur = planes.take();
    const tmp = planes.take();
    yield* gauss(y, blur, tmp, w, h, radius);
    const blocks = new Blocks(w, h, 16);
    const squares = new Float32Array(w);
    for (let row = 0; row < h; row++) {
      if (row % SLICE_ROWS === 0 && row > 0) yield;
      const o = row * w;
      for (let x = 0; x < w; x++) {
        const v = y[o + x] - blur[o + x];
        squares[x] = v * v;
      }
      blocks.add(row, squares, blur, o);
    }
    const t4 = bars(blocks.sigma(), SHARPEN_BAR);

    // Three rows of each pixel's horizontal minimum, maximum and detail energy
    // over itself and its neighbours, row r in slot r % 3; row r of the output
    // goes into blur once row r + 1 is in, as nothing reads its blur after.
    const lo = [new Float32Array(w), new Float32Array(w), new Float32Array(w)];
    const hi = [new Float32Array(w), new Float32Array(w), new Float32Array(w)];
    const sq = [new Float32Array(w), new Float32Array(w), new Float32Array(w)];
    const prepare = (row) => {
      const o = row * w;
      const l = lo[row % 3];
      const u = hi[row % 3];
      const e = sq[row % 3];
      for (let x = 0; x < w; x++) {
        const v = y[o + x] - blur[o + x];
        squares[x] = v * v;
      }
      for (let x = 0; x < w; x++) {
        const i = o + x;
        const b = y[i];
        const a = x > 0 ? y[i - 1] : b;
        const c = x < w - 1 ? y[i + 1] : b;
        l[x] = a < b ? (a < c ? a : c) : (b < c ? b : c);
        u[x] = a > b ? (a > c ? a : c) : (b > c ? b : c);
        e[x] = squares[x > 0 ? x - 1 : x] + squares[x] + squares[x < w - 1 ? x + 1 : x];
      }
    };

    const gain = amount * SHARPEN_GAIN;
    prepare(0);
    if (h > 1) prepare(1);
    for (let row = 0; row < h; row++) {
      if (row % SLICE_ROWS === 0 && row > 0) yield;
      const above = (row > 0 ? row - 1 : row) % 3;
      const here = row % 3;
      const below = (row < h - 1 ? row + 1 : row) % 3;
      const l0 = lo[above], l1 = lo[here], l2 = lo[below];
      const u0 = hi[above], u1 = hi[here], u2 = hi[below];
      const e0 = sq[above], e1 = sq[here], e2 = sq[below];
      const o = row * w;
      for (let x = 0; x < w; x++) {
        let min = l1[x];
        if (l0[x] < min) min = l0[x];
        if (l2[x] < min) min = l2[x];
        let max = u1[x];
        if (u0[x] > max) max = u0[x];
        if (u2[x] > max) max = u2[x];
        const i = o + x;
        const v = y[i];
        const g = blur[i];
        const e = (e0[x] + e1[x] + e2[x]) * (1 / 9);
        const ee = e * e;
        const lv = g <= 0 ? 0 : g >= 255 ? 255 : Math.trunc(g);
        let out = v + gain * (v - g) * ee / (ee + t4[lv]);
        const room = OVERSHOOT * (max - min) + OVERSHOOT_LEVELS;
        if (out < min - room) out = min - room;
        if (out > max + room) out = max + room;
        blur[i] = out;
      }
      if (row + 2 < h) prepare(row + 2);
    }
    planes.give(y);
    planes.give(tmp);
    return blur;
  }

  // The picture back as RGBA from the new luma [y] and, when given, the colour
  // differences corrected by [chroma]; alpha stays.
  function* compose(rgba, width, height, y, chroma) {
    const out = new Uint8Array(rgba.length);
    if (!chroma) {
      for (let row = 0, i = 0, p = 0; row < height; row++) {
        if (row % SLICE_ROWS === 0 && row > 0) yield;
        for (let x = 0; x < width; x++, i++, p += 4) {
          const r = rgba[p];
          const g = rgba[p + 1];
          const b = rgba[p + 2];
          const dy = y[i] - (W_R * r + W_G * g + W_B * b);
          out[p] = byte(r + dy);
          out[p + 1] = byte(g + dy);
          out[p + 2] = byte(b + dy);
          out[p + 3] = rgba[p + 3];
        }
      }
      return out;
    }
    const c = chroma;
    const left = c.up.left;
    const right = c.up.right;
    const frac = c.up.frac;
    const rowB = new Float32Array(c.columns);
    const rowR = new Float32Array(c.columns);
    const fixB = new Float32Array(c.columns);
    const fixR = new Float32Array(c.columns);
    const t4 = c.fine;
    const gr = W_R / W_G;
    const gb = W_B / W_G;
    for (let row = 0; row < height; row++) {
      if (row % SLICE_ROWS === 0 && row > 0) yield;
      chromaRow(c, c.blue, rowB, row);
      chromaRow(c, c.red, rowR, row);
      chromaRow(c, c.blueFix, fixB, row);
      chromaRow(c, c.redFix, fixR, row);
      let i = row * width;
      let p = i * 4;
      for (let x = 0; x < width; x++, i++, p += 4) {
        const r = rgba[p];
        const b = rgba[p + 2];
        const l = W_R * r + W_G * rgba[p + 1] + W_B * b;
        const lv = level(l);
        const xl = left[x];
        const xr = right[x];
        const t = frac[x];
        // The fine detail is what the small planes miss. With e its joint
        // square it keeps e^2 / (e^2 + t^4) of itself and loses the rest.
        let a = rowB[xl];
        const fb = b - l - (a + (rowB[xr] - a) * t);
        a = rowR[xl];
        const fr = r - l - (a + (rowR[xr] - a) * t);
        const e = (fb * fb + fr * fr) * 0.5;
        const lose = t4[lv] / (e * e + t4[lv]);
        a = fixB[xl];
        const db = b - l + (a + (fixB[xr] - a) * t) - fb * lose;
        a = fixR[xl];
        const dr = r - l + (a + (fixR[xr] - a) * t) - fr * lose;
        const v = y[i];
        out[p] = byte(v + dr);
        out[p + 1] = byte(v - gr * dr - gb * db);
        out[p + 2] = byte(v + db);
        out[p + 3] = rgba[p + 3];
      }
    }
    return out;
  }

  // How many pixels of the original one pixel of a [width] by [height]
  // picture stands for, for an original [originalSide] pixels on its long
  // side: never below 1, and a 12 MP photo's when the side is not known.
  function detailScale(width, height, originalSide) {
    const long = Math.max(width, height);
    if (long <= 0) return 1;
    const side = typeof originalSide === 'number' && originalSide > 0 ? originalSide : ASSUMED_ORIGINAL_SIDE;
    return Math.max(1, side / long);
  }

  // The luma of the first [n] pixels of [rgba] into [luma].
  function lumaOf(rgba, luma, n) {
    for (let i = 0, p = 0; i < n; i++, p += 4) {
      luma[i] = W_R * rgba[p] + W_G * rgba[p + 1] + W_B * rgba[p + 2];
    }
  }

  // [rgba], straight RGBA of a [width] by [height] picture, with noise taken
  // out by [denoise] and edges sharpened by [sharpen], both from 0 to 1, as a
  // new Uint8Array, which the generator returns. [scale] is how many pixels of
  // the original one pixel of this picture stands for. It pauses every
  // SLICE_ROWS rows of a pass; run through at once it is applyDetail.
  function* detailSteps(rgba, width, height, denoise, sharpen, scale) {
    const d = unitOf(denoise);
    const k = Number.isFinite(scale) && scale > 0 ? scale : 1;
    const radius = SHARPEN_RADIUS / k;
    const s = unitOf(sharpen) * clampTo((radius - FADE_FROM) / FADE_WIDTH, 0, 1);
    const n = width * height;
    if ((d === 0 && s === 0) || width < MIN_SIDE || height < MIN_SIDE || rgba.length < n * 4) {
      return new Uint8Array(rgba);
    }
    const planes = new Planes(n);
    let luma = planes.take();
    lumaOf(rgba, luma, n);
    yield;
    let chroma = null;
    if (d > 0) {
      chroma = yield* chromaOf(rgba, luma, width, height, d, k);
      luma = yield* denoiseLuma(luma, width, height, d, k, planes);
    }
    if (s > 0) luma = yield* sharpenLuma(luma, width, height, s, radius, planes);
    planes.drop();
    return yield* compose(rgba, width, height, luma, chroma);
  }

  function applyDetail(rgba, width, height, denoise, sharpen, scale) {
    const steps = detailSteps(rgba, width, height, denoise, sharpen, scale);
    for (;;) {
      const next = steps.next();
      if (next.done) return next.value;
    }
  }

  scope.__detail = { detailSteps, applyDetail, detailScale };
})(this);
