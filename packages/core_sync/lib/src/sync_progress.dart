/// What a sync round is busy with right now.
enum SyncPhase {
  /// Asking the bucket what is new, with nothing known yet.
  checking,

  /// Reading a snapshot into the library, a first load or a rebuild.
  loadingSnapshot,

  /// Applying other devices' op batches.
  catchingUp,

  /// Sending this device's waiting changes.
  pushing,

  /// Writing a snapshot other devices can start from.
  writingSnapshot,

  /// The rest of a full pull: opening what could not be opened before, pruning
  /// snapshots, the janitor, the multipart sweep.
  tidying,
}

/// Batches of one device's log in the current catch-up.
class DeviceCatchUp {
  const DeviceCatchUp(this.deviceId, this.applied, this.total);

  final String deviceId;
  final int applied;
  final int total;
}

/// One report from [SyncEngine.onProgress], with every count as of that moment.
class SyncProgress {
  const SyncProgress({
    required this.phase,
    this.chunksDone = 0,
    this.chunks = 0,
    this.chunkShare = 0,
    this.filesLoaded = 0,
    this.filesTotal,
    this.rebuilding = false,
    this.batchesApplied = 0,
    this.batchesTotal = 0,
    this.listing = false,
    this.changesApplied = 0,
    this.devices = const [],
    this.batchesPushed = 0,
    this.batchesToPush = 0,
    this.changesToPush = 0,
    this.chunksWritten = 0,
  });

  final SyncPhase phase;

  /// Chunks of the snapshot in the library, and how many it has.
  final int chunksDone;
  final int chunks;

  /// How far the chunk after [chunksDone] has come, 0 to 1.
  final double chunkShare;

  /// Files of the snapshot whose metadata is open, so the grid can show them.
  final int filesLoaded;

  /// Null for a snapshot whose manifest does not say.
  final int? filesTotal;

  /// The load replaces a library that had to be emptied for it.
  final bool rebuilding;

  /// Batches applied this round, and how many are known to exist. The total
  /// only grows, and while [listing] it is not final yet.
  final int batchesApplied;
  final int batchesTotal;
  final bool listing;

  /// Ops that changed something this round.
  final int changesApplied;

  /// Each device with batches in this catch-up.
  final List<DeviceCatchUp> devices;

  /// Batches this push has sent, how many it will send, and the changes they
  /// hold.
  final int batchesPushed;
  final int batchesToPush;
  final int changesToPush;

  /// Chunks of the snapshot being written that are in the bucket.
  final int chunksWritten;
}

/// The counts behind [SyncProgress] for one round.
class SyncRoundTally {
  int chunksDone = 0;
  int chunks = 0;
  double chunkShare = 0;
  int filesLoaded = 0;
  int? filesTotal;
  bool rebuilding = false;

  int batchesApplied = 0;
  int changesApplied = 0;
  bool listing = false;

  /// Batches applied before the pass that is running, which a rebuild starts
  /// over. The total stays above them, so it never falls.
  int _appliedBefore = 0;
  final Map<String, int> _listed = {};
  final Map<String, int> _seen = {};
  final Map<String, int> _applied = {};

  int batchesPushed = 0;
  int batchesToPush = 0;
  int changesToPush = 0;
  int chunksWritten = 0;

  void startPass() {
    _appliedBefore = batchesApplied;
    _listed.clear();
    _seen.clear();
    _applied.clear();
  }

  /// [count] batches of [deviceId] so far in the count ahead of a pass.
  void listed(String deviceId, int count) => _listed[deviceId] = count;

  /// One more batch of [deviceId] in the listing that applies them. It can go
  /// past what the count ahead found, when a batch landed in between, or when
  /// the count failed and the listing did not.
  void seen(String deviceId) => _seen[deviceId] = (_seen[deviceId] ?? 0) + 1;

  void applied(String deviceId, int changes) {
    batchesApplied++;
    changesApplied += changes;
    _applied[deviceId] = (_applied[deviceId] ?? 0) + 1;
  }

  int _totalOf(String deviceId) {
    final listed = _listed[deviceId] ?? 0;
    final seen = _seen[deviceId] ?? 0;
    return listed > seen ? listed : seen;
  }

  int get batchesTotal {
    var total = _appliedBefore;
    for (final id in {..._listed.keys, ..._seen.keys}) {
      total += _totalOf(id);
    }
    return total;
  }

  SyncProgress report(SyncPhase phase) => SyncProgress(
    phase: phase,
    chunksDone: chunksDone,
    chunks: chunks,
    chunkShare: chunkShare,
    filesLoaded: filesLoaded,
    filesTotal: filesTotal,
    rebuilding: rebuilding,
    batchesApplied: batchesApplied,
    batchesTotal: batchesTotal,
    listing: listing,
    changesApplied: changesApplied,
    devices: [
      for (final id in {..._listed.keys, ..._seen.keys})
        if (_totalOf(id) > 0)
          DeviceCatchUp(id, _applied[id] ?? 0, _totalOf(id)),
    ],
    batchesPushed: batchesPushed,
    batchesToPush: batchesToPush,
    changesToPush: changesToPush,
    chunksWritten: chunksWritten,
  );
}
