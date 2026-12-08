// The owner's tone, drawn the way the app draws it: a port of applyTone and
// applyToneAndDetail in packages/core_media/lib/src/photo_tone.dart, step for
// step, with the same constants, curves and order, so a shared photo looks as
// it does in the app. Denoise and sharpen come from detail.js, after the tone.
// A change there is made here too. Runs on a worker made from this text, or on
// the page in slices if a browser will not start one.
'use strict';
(function (scope) {
  const LUMA_R = 0.299;
  const LUMA_G = 0.587;
  const LUMA_B = 0.114;

  // Steps of the curves, which are looked up by a value from 0 to 1.
  const STEPS = 1024;

  // Cells along the long side of the map under shadows and highlights, and how
  // much a window's variance has to be before the base follows the pixels.
  const COARSE_CELLS = 40;
  const COARSE_EPS = 0.02;

  // The same for clarity: a finer map, smaller windows.
  const FINE_CELLS = 192;
  const FINE_EPS = 0.01;

  // Windows reach this many cells either way.
  const RADIUS = 2;

  const SHADOW_LIFT = 1.8;
  const SHADOW_DEEPEN = 0.5;
  const HIGHLIGHT_HOLD = 1.0;
  const HIGHLIGHT_LIFT = 0.6;

  const CONTRAST_UP = 0.45;
  const CONTRAST_DOWN = 0.4;

  const EXPOSURE_STOPS = 1.5;
  const LN2 = 0.6931471805599453;
  const WHITES_UP = 0.3;
  const WHITES_DOWN = 0.25;
  const BLACK_DEEPEN = 0.12;
  const BLACK_LIFT = 0.1;

  const CLARITY_UP = 1.2;
  const CLARITY_DOWN = 0.85;
  const CLARITY_LIMIT = 0.1;

  const WARMTH_LOG = 0.18;
  const WARM_RED = 0.75;
  const WARM_BLUE = 1.25;
  const TINT_LOG = 0.1;

  const WHITE_KEPT = 0.9;
  const KNEE = 0.9;
  const LIFT_CHROMA = 0.35;

  const SATURATION_UP = 0.8;
  const VIBRANCE_UP = 0.9;
  const VIBRANCE_DOWN = 1.0;

  const SKIN_HUE = 0.42;
  const SKIN_WIDTH = 0.35;
  const SKIN_KEPT = 0.7;

  // Local light: exposure's curve and stops around faces and in the sky.
  const LOCAL_STOPS = EXPOSURE_STOPS * LN2 / 2.2;
  const FACE_REACH = 1.0;
  const FACE_SPREAD = 0.9;
  const FACE_CORE = 0.55;
  const SKY_DEPTH = 1.5;
  const SKY_COLOUR = 0.3;
  const SKY_CELLS = 32;
  const SKY_DIMMEST = 0.4;
  const SKY_LIT = 0.6;
  const SKY_SMOOTH = 0.035;
  const SKY_ROUGH = 0.08;
  const SKY_TOP_SHARE = 0.25;
  const SKY_LOWEST = 0.8;
  const SKY_LEAST = 0.08;
  const SKY_KEPT = 0.85;
  const SKY_LOST = 0.6;
  const SKY_BLUE_KEPT = 0.04;
  const SKY_BLUE_LOST = 0.12;

  // Rows between two pauses when the page runs it in slices.
  const SLICE_ROWS = 16;

  const NONE = new Float64Array(0);
  const NO_INDEX = new Int32Array(0);

  // A byte as a value from 0 to 1.
  const UNIT = new Float64Array(256);
  // Each byte's share of the luma: red, then green, then blue, 256 apiece.
  const LUMA = new Float64Array(768);
  for (let i = 0; i < 256; i++) {
    UNIT[i] = i / 255;
    LUMA[i] = LUMA_R * i / 255;
    LUMA[256 + i] = LUMA_G * i / 255;
    LUMA[512 + i] = LUMA_B * i / 255;
  }

  const hasFaces = (tone) => tone.faceLight > 0 && Array.isArray(tone.faces) &&
    tone.faces.length > 0;

  const isNone = (tone) => !tone.exposure && !tone.blacks && !tone.whites &&
    tone.contrast === 0 && tone.highlights === 0 &&
    tone.shadows === 0 && tone.warmth === 0 && tone.tint === 0 &&
    tone.saturation === 0 && tone.vibrance === 0 && tone.clarity === 0 &&
    !hasFaces(tone) && !tone.sky;

  // The step of a curve for a value from 0 to 1.
  const step = (v) => v <= 0 ? 0 : v >= 1 ? STEPS : Math.trunc(v * STEPS + 0.5);

  const byte = (v) => v <= 0 ? 0 : v >= 1 ? 255 : Math.trunc(v * 255 + 0.5);

  // Identity up to KNEE, then a smooth approach to 1.
  const soft = (v) => v <= KNEE ? v : KNEE + (1 - KNEE) * (1 - Math.exp(-(v - KNEE) / (1 - KNEE)));

  const clampTo = (v, lo, hi) => v < lo ? lo : v > hi ? hi : v;

  const ramp = (v, from, to) => clampTo((v - from) / (to - from), 0, 1);

  const smoothstep = (t) => t * t * (3 - 2 * t);

  // How light a pixel reads for shadows and highlights: halfway between its
  // luma and its strongest channel.
  function light(luma, r8, g8, b8) {
    let m = r8 > g8 ? r8 : g8;
    if (b8 > m) m = b8;
    return (luma + UNIT[m]) * 0.5;
  }

  // The gain shadows and highlights give a base of each lightness.
  function gainTable(shadows, highlights) {
    const table = new Float64Array(STEPS + 1);
    const s = shadows * (shadows > 0 ? SHADOW_LIFT : SHADOW_DEEPEN);
    const h = highlights * (highlights < 0 ? HIGHLIGHT_HOLD : HIGHLIGHT_LIFT);
    for (let i = 0; i <= STEPS; i++) {
      const base = i === 0 ? 0.5 / STEPS : i / STEPS;
      const d = 1 - base;
      const lifted = base * (1 + s * d * d * d);
      const l2 = lifted * lifted;
      const held = 1 - (1 - lifted) * (1 - h * l2 * l2);
      table[i] = held / base;
    }
    return table;
  }

  // The black point and the contrast curve as a ratio of each luma.
  function contrastTable(contrast, blacks) {
    const a = contrast * (contrast > 0 ? CONTRAST_UP : CONTRAST_DOWN);
    const d = -blacks * BLACK_DEEPEN;
    const table = new Float64Array(STEPS + 1);
    for (let i = 0; i <= STEPS; i++) {
      const y = i === 0 ? 0.5 / STEPS : i / STEPS;
      const u = 1 - y;
      let z = y - d * u * u * u * u;
      if (z < 0) z = 0;
      table[i] = (z + 2 * a * z * (1 - z) * (2 * z - 1)) / y;
    }
    return table;
  }

  // Exposure and whites as a ratio of the strongest channel.
  function levelTable(exposure, whites) {
    const g = Math.exp(exposure * EXPOSURE_STOPS * LN2 / 2.2);
    const c = whites * (whites > 0 ? WHITES_UP : WHITES_DOWN);
    const table = new Float64Array(STEPS + 1);
    for (let i = 0; i <= STEPS; i++) {
      const v = i === 0 ? 0.5 / STEPS : i / STEPS;
      const e = g * v / (1 + (g - 1) * v * v);
      let w = e * (1 + c * e * e);
      if (c > 0) w = soft(w);
      table[i] = w / v;
    }
    return table;
  }

  // Interleaved gradient noise from -0.5 to 0.5 of an 8-bit level.
  function dither(x, y) {
    const t = 0.06711056 * x + 0.00583715 * y;
    const u = 52.9829189 * (t - Math.floor(t));
    return (u - Math.floor(u) - 0.5) / 255;
  }

  // Channel gains of a white balance shift, scaled so a grey keeps its luma.
  // Warmth moves blue more than red, as a light's colour does with its
  // temperature.
  function balanceGains(warmth, tint) {
    const r = Math.exp(WARMTH_LOG * WARM_RED * warmth + TINT_LOG * tint / 2);
    const g = Math.exp(-TINT_LOG * tint);
    const b = Math.exp(-WARMTH_LOG * WARM_BLUE * warmth + TINT_LOG * tint / 2);
    const n = LUMA_R * r + LUMA_G * g + LUMA_B * b;
    return [r / n, g / n, b / n];
  }

  // The mean over a window of RADIUS cells either way, cut at the grid's edges.
  function box(src, w, h) {
    const across = new Float64Array(w * h);
    for (let y = 0; y < h; y++) {
      const row = y * w;
      for (let x = 0; x < w; x++) {
        const x0 = Math.max(0, x - RADIUS);
        const x1 = Math.min(w - 1, x + RADIUS);
        let s = 0;
        for (let k = x0; k <= x1; k++) s += src[row + k];
        across[row + x] = s / (x1 - x0 + 1);
      }
    }
    const out = new Float64Array(w * h);
    for (let y = 0; y < h; y++) {
      const y0 = Math.max(0, y - RADIUS);
      const y1 = Math.min(h - 1, y + RADIUS);
      for (let x = 0; x < w; x++) {
        let s = 0;
        for (let k = y0; k <= y1; k++) s += across[k * w + x];
        out[y * w + x] = s / (y1 - y0 + 1);
      }
    }
    return out;
  }

  // An edge-aware local mean of the luma: a guided filter with the luma as its
  // own guide, solved on a grid of cells and spread back over the pixels
  // bilinearly.
  class Base {
    constructor(width, height, cells, eps) {
      const cell = Math.max(1, Math.round(Math.max(width, height) / cells));
      this.width = width;
      this.height = height;
      this.cell = cell;
      this.columns = Math.trunc((width + cell - 1) / cell);
      this.rows = Math.trunc((height + cell - 1) / cell);
      this.eps = eps;
      const columns = this.columns;
      this.sum = new Float64Array(columns * this.rows);
      this.sumSq = new Float64Array(columns * this.rows);
      this.cellOfX = new Int32Array(width);
      this.left = new Int32Array(width);
      this.right = new Int32Array(width);
      this.frac = new Float64Array(width);
      this.rowA = new Float64Array(columns);
      this.rowB = new Float64Array(columns);
      this.a = NONE;
      this.b = NONE;
      for (let x = 0; x < width; x++) {
        this.cellOfX[x] = Math.trunc(x / cell);
        const g = clampTo((x + 0.5) / cell - 0.5, 0, columns - 1);
        const g0 = Math.floor(g);
        this.left[x] = g0;
        this.right[x] = Math.min(g0 + 1, columns - 1);
        this.frac[x] = g - g0;
      }
    }

    solve() {
      const { columns, rows, cell, width, height, sum, sumSq } = this;
      const mean = new Float64Array(columns * rows);
      const meanSq = new Float64Array(columns * rows);
      for (let cy = 0; cy < rows; cy++) {
        const h = Math.min(cell, height - cy * cell);
        for (let cx = 0; cx < columns; cx++) {
          const w = Math.min(cell, width - cx * cell);
          const c = cy * columns + cx;
          mean[c] = sum[c] / (w * h);
          meanSq[c] = sumSq[c] / (w * h);
        }
      }
      const m = box(mean, columns, rows);
      const m2 = box(meanSq, columns, rows);
      const a = new Float64Array(columns * rows);
      const b = new Float64Array(columns * rows);
      for (let c = 0; c < a.length; c++) {
        const variance = Math.max(0, m2[c] - m[c] * m[c]);
        a[c] = variance / (variance + this.eps);
        b[c] = m[c] * (1 - a[c]);
      }
      this.a = box(a, columns, rows);
      this.b = box(b, columns, rows);
    }

    prepareRow(y) {
      const { columns, rows, cell, rowA, rowB, a, b } = this;
      const g = clampTo((y + 0.5) / cell - 0.5, 0, rows - 1);
      const top = Math.floor(g);
      const bottom = Math.min(top + 1, rows - 1);
      const f = g - top;
      const t = top * columns;
      const u = bottom * columns;
      for (let c = 0; c < columns; c++) {
        rowA[c] = a[t + c] + (a[u + c] - a[t + c]) * f;
        rowB[c] = b[t + c] + (b[u + c] - b[t + c]) * f;
      }
    }
  }

  // The soft ellipses faceLight lights, in pixels of the picture being toned.
  class Faces {
    constructor(boxes, width, height) {
      const n = boxes.length;
      this.cx = new Float64Array(n);
      this.cy = new Float64Array(n);
      this.rx = new Float64Array(n);
      this.ry = new Float64Array(n);
      let top = height;
      let bottom = 0;
      for (let k = 0; k < n; k++) {
        const f = boxes[k];
        const cx = (f.x + f.w / 2) * width;
        const cy = (f.y + f.h / 2) * height;
        const rx = Math.max(1, f.w * FACE_SPREAD * width);
        const ry = Math.max(1, f.h * FACE_SPREAD * height);
        this.cx[k] = cx;
        this.cy[k] = cy;
        this.rx[k] = rx;
        this.ry[k] = ry;
        top = Math.min(top, Math.floor(cy - ry));
        bottom = Math.max(bottom, Math.ceil(cy + ry));
      }
      this.top = Math.max(0, top);
      this.bottom = Math.min(height, bottom);
    }

    covers(y) {
      return y >= this.top && y < this.bottom;
    }

    weightAt(x, y) {
      let most = 0;
      const px = x + 0.5;
      const py = y + 0.5;
      const { cx, cy, rx, ry } = this;
      for (let k = 0; k < cx.length; k++) {
        const dx = (px - cx[k]) / rx[k];
        if (dx >= 1 || dx <= -1) continue;
        const dy = (py - cy[k]) / ry[k];
        const d2 = dx * dx + dy * dy;
        if (d2 >= 1) continue;
        const t = (1 - Math.sqrt(d2)) / (1 - FACE_CORE);
        const w = t >= 1 ? 1 : smoothstep(t);
        if (w > most) most = w;
      }
      return most;
    }
  }

  // Where a picture shows sky: cells that read as bright, smooth, blue or grey
  // and not green, joined up with the top row, holes filled, spread over the
  // pixels and gated by each pixel's own colour against the sky around it.
  class Sky {
    constructor(width, height) {
      const cell = Math.max(1, Math.round(Math.max(width, height) / SKY_CELLS));
      this.width = width;
      this.height = height;
      this.cell = cell;
      this.columns = Math.trunc((width + cell - 1) / cell);
      this.rows = Math.trunc((height + cell - 1) / cell);
      const columns = this.columns;
      const n = columns * this.rows;
      this.luma = new Float64Array(n);
      this.lumaSq = new Float64Array(n);
      this.blue = new Float64Array(n);
      this.green = new Float64Array(n);
      this.cellOfX = new Int32Array(width);
      this.left = new Int32Array(width);
      this.right = new Int32Array(width);
      this.frac = new Float64Array(width);
      this.rowSky = new Float64Array(columns);
      this.rowLight = new Float64Array(columns);
      this.rowBlue = new Float64Array(columns);
      this.found = false;
      this.sky = NONE;
      this.light = NONE;
      this.blueRef = NONE;
      for (let x = 0; x < width; x++) {
        this.cellOfX[x] = Math.trunc(x / cell);
        const g = clampTo((x + 0.5) / cell - 0.5, 0, columns - 1);
        const g0 = Math.floor(g);
        this.left[x] = g0;
        this.right[x] = Math.min(g0 + 1, columns - 1);
        this.frac[x] = g - g0;
      }
    }

    solve() {
      const { columns, rows, cell, width, height, luma, lumaSq, blue, green } = this;
      const n = columns * rows;
      const like = new Float64Array(n);
      const meanLight = new Float64Array(n);
      const meanBlue = new Float64Array(n);
      for (let cy = 0; cy < rows; cy++) {
        const h = Math.min(cell, height - cy * cell);
        for (let cx = 0; cx < columns; cx++) {
          const w = Math.min(cell, width - cx * cell);
          const c = cy * columns + cx;
          const p = w * h;
          const l = luma[c] / p;
          const spread = Math.sqrt(Math.max(0, lumaSq[c] / p - l * l));
          const d = blue[c] / p;
          const bright = Math.max(
            ramp(l, SKY_DIMMEST, SKY_LIT),
            ramp(d, 0.08, 0.16) * ramp(l, 0.15, 0.3));
          like[c] = bright *
            (1 - ramp(spread, SKY_SMOOTH, SKY_ROUGH)) *
            ramp(d, -0.04, 0.04) *
            (1 - ramp(green[c] / p, 0, 0.05));
          meanLight[c] = l;
          meanBlue[c] = d;
        }
      }

      const sky = new Uint8Array(n);
      const stack = [];
      for (let cx = 0; cx < columns; cx++) {
        if (like[cx] > 0.5) {
          sky[cx] = 1;
          stack.push(cx);
        }
      }
      if (stack.length < columns * SKY_TOP_SHARE) return;
      const lowest = Math.ceil(rows * SKY_LOWEST);
      const spreadOver = (into, joins, below) => {
        while (stack.length > 0) {
          const c = stack.pop();
          const cx = c % columns;
          const cy = Math.trunc(c / columns);
          for (let k = 0; k < 4; k++) {
            const x = cx + (k === 0 ? 1 : (k === 1 ? -1 : 0));
            const y = cy + (k === 2 ? 1 : (k === 3 ? -1 : 0));
            if (x < 0 || y < 0 || x >= columns || y >= below) continue;
            const d = y * columns + x;
            if (into[d] === 0 && joins(d)) {
              into[d] = 1;
              stack.push(d);
            }
          }
        }
      };
      spreadOver(sky, (d) => like[d] > 0.5, lowest);

      const ground = new Uint8Array(n);
      for (let c = 0; c < n; c++) {
        const cx = c % columns;
        const cy = Math.trunc(c / columns);
        if (sky[c] === 0 && (cy === rows - 1 || cx === 0 || cx === columns - 1)) {
          ground[c] = 1;
          stack.push(c);
        }
      }
      spreadOver(ground, (d) => sky[d] === 0, rows);
      let count = 0;
      for (let c = 0; c < n; c++) {
        if (ground[c] === 0) sky[c] = 1;
        if (sky[c] === 1) count++;
      }
      if (count < n * SKY_LEAST) return;
      this.found = true;

      const soft = new Float64Array(n);
      const light = new Float64Array(n);
      const blueRef = new Float64Array(n);
      for (let cy = 0; cy < rows; cy++) {
        for (let cx = 0; cx < columns; cx++) {
          let seen = 0;
          let inSky = 0;
          let l = 0;
          let d = 0;
          for (let y = Math.max(0, cy - 1); y <= Math.min(rows - 1, cy + 1); y++) {
            for (let x = Math.max(0, cx - 1); x <= Math.min(columns - 1, cx + 1); x++) {
              const c = y * columns + x;
              seen++;
              if (sky[c] === 1) {
                inSky++;
                l += meanLight[c];
                d += meanBlue[c];
              }
            }
          }
          const c = cy * columns + cx;
          soft[c] = inSky / seen;
          if (sky[c] === 1) {
            light[c] = meanLight[c];
            blueRef[c] = meanBlue[c];
          } else if (inSky > 0) {
            light[c] = l / inSky;
            blueRef[c] = d / inSky;
          }
        }
      }
      this.sky = soft;
      this.light = light;
      this.blueRef = blueRef;
    }

    prepareRow(y) {
      const { columns, rows, cell, rowSky, rowLight, rowBlue, sky, light, blueRef } = this;
      const g = clampTo((y + 0.5) / cell - 0.5, 0, rows - 1);
      const top = Math.floor(g);
      const bottom = Math.min(top + 1, rows - 1);
      const f = g - top;
      const t = top * columns;
      const u = bottom * columns;
      for (let c = 0; c < columns; c++) {
        rowSky[c] = sky[t + c] + (sky[u + c] - sky[t + c]) * f;
        rowLight[c] = light[t + c] + (light[u + c] - light[t + c]) * f;
        rowBlue[c] = blueRef[t + c] + (blueRef[u + c] - blueRef[t + c]) * f;
      }
    }

    weightAt(x, l, r8, b8) {
      const x0 = this.left[x];
      const x1 = this.right[x];
      const f = this.frac[x];
      const rowSky = this.rowSky;
      const w = rowSky[x0] + (rowSky[x1] - rowSky[x0]) * f;
      if (w <= 0) return 0;
      const rowLight = this.rowLight;
      const sl = rowLight[x0] + (rowLight[x1] - rowLight[x0]) * f;
      if (sl <= 0) return 0;
      const rowBlue = this.rowBlue;
      const sd = rowBlue[x0] + (rowBlue[x1] - rowBlue[x0]) * f;
      const d = UNIT[b8] - UNIT[r8];
      return w *
        ramp(l, sl * SKY_LOST, sl * SKY_KEPT) *
        ramp(d, sd - SKY_BLUE_LOST, sd - SKY_BLUE_KEPT);
    }
  }

  // Every pixel summed into the cells of [coarse], as its light, of [fine],
  // as its luma, and of [sky]. Pauses every SLICE_ROWS rows.
  function* gather(rgba, width, height, coarse, fine, sky) {
    const luma = LUMA;
    const cCell = coarse ? coarse.cellOfX : NO_INDEX;
    const cSum = coarse ? coarse.sum : NONE;
    const cSq = coarse ? coarse.sumSq : NONE;
    const fCell = fine ? fine.cellOfX : NO_INDEX;
    const fSum = fine ? fine.sum : NONE;
    const fSq = fine ? fine.sumSq : NONE;
    const unit = UNIT;
    const sCell = sky ? sky.cellOfX : NO_INDEX;
    const sLuma = sky ? sky.luma : NONE;
    const sSq = sky ? sky.lumaSq : NONE;
    const sBlue = sky ? sky.blue : NONE;
    const sGreen = sky ? sky.green : NONE;
    let i = 0;
    for (let y = 0; y < height; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      const cRow = coarse ? Math.trunc(y / coarse.cell) * coarse.columns : 0;
      const fRow = fine ? Math.trunc(y / fine.cell) * fine.columns : 0;
      const sRow = sky ? Math.trunc(y / sky.cell) * sky.columns : 0;
      for (let x = 0; x < width; x++, i += 4) {
        const r8 = rgba[i];
        const g8 = rgba[i + 1];
        const b8 = rgba[i + 2];
        const l = luma[r8] + luma[256 + g8] + luma[512 + b8];
        if (coarse) {
          const c = cRow + cCell[x];
          const t = light(l, r8, g8, b8);
          cSum[c] += t;
          cSq[c] += t * t;
        }
        if (fine) {
          const c = fRow + fCell[x];
          fSum[c] += l;
          fSq[c] += l * l;
        }
        if (sky) {
          const c = sRow + sCell[x];
          sLuma[c] += l;
          sSq[c] += l * l;
          sBlue[c] += unit[b8] - unit[r8];
          sGreen[c] += unit[g8] - unit[r8 > b8 ? r8 : b8];
        }
      }
    }
  }

  // [rgba], straight RGBA of a [width] by [height] picture, with [tone]
  // applied, as a new Uint8Array, which the generator returns. It pauses every
  // SLICE_ROWS rows; run through at once it is applyTone.
  function* toneSteps(rgba, width, height, tone) {
    const count = width * height;
    if (isNone(tone) || width <= 0 || height <= 0 || rgba.length < count * 4) {
      return Uint8Array.from(rgba);
    }
    const coarse = tone.shadows !== 0 || tone.highlights !== 0
      ? new Base(width, height, COARSE_CELLS, COARSE_EPS)
      : null;
    const fine = tone.clarity !== 0 ? new Base(width, height, FINE_CELLS, FINE_EPS) : null;
    const skyGrid = tone.sky ? new Sky(width, height) : null;
    if (coarse || fine || skyGrid) {
      yield* gather(rgba, width, height, coarse, fine, skyGrid);
      if (coarse) coarse.solve();
      if (fine) fine.solve();
      if (skyGrid) skyGrid.solve();
      yield;
    }
    const sky = skyGrid && skyGrid.found ? skyGrid : null;
    const faces = hasFaces(tone) ? new Faces(tone.faces, width, height) : null;
    const lit = sky !== null || faces !== null;
    const faceExposure = (tone.faceLight || 0) * FACE_REACH;
    const skyExposure = -(tone.sky || 0) * SKY_DEPTH;
    const skyColour = (tone.sky || 0) * SKY_COLOUR;

    const local = coarse !== null;
    const clear = fine !== null;
    const gain = local ? gainTable(tone.shadows, tone.highlights) : NONE;
    const exposure = tone.exposure || 0;
    const blacks = tone.blacks || 0;
    const whites = tone.whites || 0;
    const levelled = exposure !== 0 || whites !== 0;
    const level = levelled ? levelTable(exposure, whites) : NONE;
    const contrasty = tone.contrast !== 0 || blacks < 0;
    const contrast = contrasty ? contrastTable(tone.contrast, Math.min(0, blacks)) : NONE;
    const fade = blacks > 0 ? blacks * BLACK_LIFT : 0;
    const clarity = tone.clarity * (tone.clarity > 0 ? CLARITY_UP : CLARITY_DOWN);
    const balance = tone.warmth !== 0 || tone.tint !== 0;
    const [gainR, gainG, gainB] = balanceGains(tone.warmth, tone.tint);
    const saturate = 1 + tone.saturation * (tone.saturation > 0 ? SATURATION_UP : 1);
    const vibrance = tone.vibrance * (tone.vibrance > 0 ? VIBRANCE_UP : VIBRANCE_DOWN);
    const vibrant = vibrance !== 0;
    const colourful = saturate !== 1 || vibrant;

    const unit = UNIT;
    const luma = LUMA;
    const cLeft = coarse ? coarse.left : NO_INDEX;
    const cRight = coarse ? coarse.right : NO_INDEX;
    const cFrac = coarse ? coarse.frac : NONE;
    const cA = coarse ? coarse.rowA : NONE;
    const cB = coarse ? coarse.rowB : NONE;
    const fLeft = fine ? fine.left : NO_INDEX;
    const fRight = fine ? fine.right : NO_INDEX;
    const fFrac = fine ? fine.frac : NONE;
    const fA = fine ? fine.rowA : NONE;
    const fB = fine ? fine.rowB : NONE;

    const out = new Uint8Array(count * 4);
    let i = 0;
    for (let y = 0; y < height; y++) {
      if (y % SLICE_ROWS === 0 && y > 0) yield;
      if (coarse) coarse.prepareRow(y);
      if (fine) fine.prepareRow(y);
      if (sky) sky.prepareRow(y);
      const faceRow = faces !== null && faces.covers(y);
      for (let x = 0; x < width; x++, i += 4) {
        const r8 = rgba[i];
        const g8 = rgba[i + 1];
        const b8 = rgba[i + 2];
        // Half a level of noise either way, so a curve that stretches the
        // 8-bit steps apart leaves grain rather than bands.
        const n = dither(x, y);
        let r = unit[r8] + n;
        let g = unit[g8] + n;
        let b = unit[b8] + n;
        const l = luma[r8] + luma[256 + g8] + luma[512 + b8];

        let k = 1;
        if (local) {
          const x0 = cLeft[x];
          const x1 = cRight[x];
          const f = cFrac[x];
          const a = cA[x0] + (cA[x1] - cA[x0]) * f;
          const o = cB[x0] + (cB[x1] - cB[x0]) * f;
          k = gain[step(a * light(l, r8, g8, b8) + o)];
        }

        let detail = 0;
        if (clear) {
          const x0 = fLeft[x];
          const x1 = fRight[x];
          const f = fFrac[x];
          const a = fA[x0] + (fA[x1] - fA[x0]) * f;
          const o = fB[x0] + (fB[x1] - fB[x0]) * f;
          detail = (l - (a * l + o)) * clarity * 4 * l * (1 - l);
          if (detail > CLARITY_LIMIT) {
            detail = CLARITY_LIMIT;
          } else if (detail < -CLARITY_LIMIT) {
            detail = -CLARITY_LIMIT;
          }
        }

        if (balance) {
          let m = r > g ? r : g;
          if (b > m) m = b;
          if (m > WHITE_KEPT) {
            // Towards white the gains fade out, so a blown sky or a lamp stays
            // white instead of taking on the shift.
            const t = (m - WHITE_KEPT) / (1 - WHITE_KEPT);
            r *= gainR + (1 - gainR) * t;
            g *= gainG + (1 - gainG) * t;
            b *= gainB + (1 - gainB) * t;
          } else {
            r *= gainR;
            g *= gainG;
            b *= gainB;
          }
        }

        if (detail !== 0) {
          r += detail;
          g += detail;
          b += detail;
        }

        if (k !== 1) {
          if (k > 1) {
            let m = r > g ? r : g;
            if (b > m) m = b;
            if (m > 1e-6 && m * k > KNEE) {
              k = (soft(m * k) - soft(m) + m) / m;
            }
          }
          r *= k;
          g *= k;
          b *= k;
          if (k > 1) {
            // Lifted, a colour keeps its hue but not all of its chroma.
            const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
            const f = 1 - LIFT_CHROMA * (k - 1) / k;
            r = v + (r - v) * f;
            g = v + (g - v) * f;
            b = v + (b - v) * f;
          }
        }

        if (lit) {
          // Light of its own around faces and in the sky, on the strongest
          // channel, by how much the pixel belongs to either.
          const onFace = faceRow ? faces.weightAt(x, y) : 0;
          const inSky = sky !== null ? sky.weightAt(x, l, r8, b8) : 0;
          const e = faceExposure * onFace + skyExposure * inSky;
          if (e !== 0) {
            let m = r > g ? r : g;
            if (b > m) m = b;
            if (m > 1) m = 1;
            if (m > 0) {
              const lift = Math.exp(e * LOCAL_STOPS);
              const q = lift / (1 + (lift - 1) * m * m);
              r *= q;
              g *= q;
              b *= q;
              if (q > 1) {
                const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
                const f = 1 - LIFT_CHROMA * (q - 1) / q;
                r = v + (r - v) * f;
                g = v + (g - v) * f;
                b = v + (b - v) * f;
              }
            }
          }
          if (inSky > 0) {
            const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
            const f = 1 + skyColour * inSky;
            r = v + (r - v) * f;
            g = v + (g - v) * f;
            b = v + (b - v) * f;
          }
        }

        if (levelled) {
          // On the strongest channel, which the curve keeps under white.
          let m = r > g ? r : g;
          if (b > m) m = b;
          if (m > 0) {
            const q = level[step(m)];
            r *= q;
            g *= q;
            b *= q;
          }
        }

        if (contrasty) {
          const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
          if (v > 0) {
            const q = contrast[step(v)];
            r *= q;
            g *= q;
            b *= q;
          }
        }

        if (fade !== 0) {
          const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
          const d = v < 1 ? 1 - v : 0;
          const add = fade * d * d * d * d;
          r += add;
          g += add;
          b += add;
        }

        if (colourful) {
          const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
          let f = saturate;
          if (vibrant) {
            let hi = r > g ? r : g;
            if (b > hi) hi = b;
            let lo = r < g ? r : g;
            if (b < lo) lo = b;
            const chroma = hi - lo;
            let s = hi > 1e-3 ? chroma / hi : 0;
            if (s > 1) s = 1;
            let more = vibrance * (1 - s) * (1 - s);
            if (more > 0 && r >= g && g >= b && chroma > 0.02) {
              // Skin sits between red and yellow, a little under halfway.
              const off = Math.abs((g - b) / chroma - SKIN_HUE);
              if (off < SKIN_WIDTH) {
                more *= 1 - SKIN_KEPT * (1 - off / SKIN_WIDTH);
              }
            }
            f *= 1 + more;
          }
          r = v + (r - v) * f;
          g = v + (g - v) * f;
          b = v + (b - v) * f;
        }

        let hi = r > g ? r : g;
        if (b > hi) hi = b;
        let lo = r < g ? r : g;
        if (b < lo) lo = b;
        if (hi > 1 || lo < 0) {
          const v = LUMA_R * r + LUMA_G * g + LUMA_B * b;
          if (v >= 1) {
            r = g = b = 1;
          } else if (v <= 0) {
            r = g = b = 0;
          } else {
            let t = hi > 1 ? (1 - v) / (hi - v) : 1;
            if (lo < 0) {
              const t0 = v / (v - lo);
              if (t0 < t) t = t0;
            }
            r = v + (r - v) * t;
            g = v + (g - v) * t;
            b = v + (b - v) * t;
          }
        }

        out[i] = byte(r);
        out[i + 1] = byte(g);
        out[i + 2] = byte(b);
        out[i + 3] = rgba[i + 3];
      }
    }
    return out;
  }

  function applyTone(rgba, width, height, tone) {
    const steps = toneSteps(rgba, width, height, tone);
    for (;;) {
      const next = steps.next();
      if (next.done) return next.value;
    }
  }

  // [rgba] with all of [tone] drawn, as a new Uint8Array, which the generator
  // returns: the tone, then denoise and sharpen at the scale of an original
  // [side] pixels on its long side, 0 when not known. It pauses like
  // toneSteps; run through at once it is applyToneAndDetail.
  function* toneAndDetailSteps(rgba, width, height, tone, side) {
    const detail = scope.__detail;
    if (!(tone.denoise > 0 || tone.sharpen > 0)) return yield* toneSteps(rgba, width, height, tone);
    const toned = isNone(tone) ? rgba : yield* toneSteps(rgba, width, height, tone);
    return yield* detail.detailSteps(toned, width, height, tone.denoise, tone.sharpen,
      detail.detailScale(width, height, side));
  }

  function applyToneAndDetail(rgba, width, height, tone, side) {
    const steps = toneAndDetailSteps(rgba, width, height, tone, side);
    for (;;) {
      const next = steps.next();
      if (next.done) return next.value;
    }
  }

  if (typeof document === 'undefined') {
    scope.onmessage = (event) => {
      const { id, pixels, width, height, tone, side } = event.data;
      let out = null;
      try {
        out = applyToneAndDetail(pixels, width, height, tone, side);
      } catch (_) {
        out = null;
      }
      scope.postMessage({ id, pixels: out }, out ? [out.buffer] : []);
    };
    scope.postMessage({ ready: true });
  } else {
    scope.__tone = { toneSteps, applyTone, toneAndDetailSteps, applyToneAndDetail };
  }
})(this);
