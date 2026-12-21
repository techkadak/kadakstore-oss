import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/storage/local_database.dart';
import '../models/cleaner_models.dart';
import '../services/cleaner_platform_service.dart';

final cleanerPlatformProvider = Provider<CleanerPlatformService>((ref) {
  return CleanerPlatformService();
});

class CleanerState {
  final StorageOverview overview;
  final CleanerPermissionStatus permissions;
  final CleanerScanResult? scanResult;
  final CleanerScanProgress scanProgress;
  final bool loadingOverview;
  final bool scanning;
  final bool cleaning;
  final double cleanProgress;
  final String cleanStatusLabel;
  final CleanExecutionResult? lastCleanResult;
  final Set<String> selectedIds;
  final MascotState mascotState;
  final List<CleanerHistoryEntry> history;
  final List<StorageHistoryPoint> storageHistory;
  final String? error;

  const CleanerState({
    this.overview = const StorageOverview(),
    this.permissions = const CleanerPermissionStatus(),
    this.scanResult,
    this.scanProgress = const CleanerScanProgress(),
    this.loadingOverview = false,
    this.scanning = false,
    this.cleaning = false,
    this.cleanProgress = 0.0,
    this.cleanStatusLabel = '',
    this.lastCleanResult,
    this.selectedIds = const {},
    this.mascotState = MascotState.welcome,
    this.history = const [],
    this.storageHistory = const [],
    this.error,
  });

  int get selectedBytes {
    final res = scanResult;
    if (res == null || selectedIds.isEmpty) return 0;
    var sum = 0;
    for (final item in res.allDiscoveredUniqueItems()) {
      if (selectedIds.contains(item.id)) sum += item.sizeBytes;
    }
    return sum;
  }

  CleanerHistoryEntry? get lastScanEntry =>
      history.where((e) => e.actionType == 'scan').firstOrNull;

  int get totalBytesFreedAllTime =>
      history.fold<int>(0, (sum, e) => sum + e.bytesFreed);

  CleanerState copyWith({
    StorageOverview? overview,
    CleanerPermissionStatus? permissions,
    CleanerScanResult? Function()? scanResult,
    CleanerScanProgress? scanProgress,
    bool? loadingOverview,
    bool? scanning,
    bool? cleaning,
    double? cleanProgress,
    String? cleanStatusLabel,
    CleanExecutionResult? Function()? lastCleanResult,
    Set<String>? selectedIds,
    MascotState? mascotState,
    List<CleanerHistoryEntry>? history,
    List<StorageHistoryPoint>? storageHistory,
    String? Function()? error,
  }) => CleanerState(
    overview: overview ?? this.overview,
    permissions: permissions ?? this.permissions,
    scanResult: scanResult != null ? scanResult() : this.scanResult,
    scanProgress: scanProgress ?? this.scanProgress,
    loadingOverview: loadingOverview ?? this.loadingOverview,
    scanning: scanning ?? this.scanning,
    cleaning: cleaning ?? this.cleaning,
    cleanProgress: cleanProgress ?? this.cleanProgress,
    cleanStatusLabel: cleanStatusLabel ?? this.cleanStatusLabel,
    lastCleanResult: lastCleanResult != null
        ? lastCleanResult()
        : this.lastCleanResult,
    selectedIds: selectedIds ?? this.selectedIds,
    mascotState: mascotState ?? this.mascotState,
    history: history ?? this.history,
    storageHistory: storageHistory ?? this.storageHistory,
    error: error != null ? error() : this.error,
  );
}

class CleanerController extends StateNotifier<CleanerState> {
  final CleanerPlatformService _platform;
  final LocalDatabase _db;
  StreamSubscription<CleanerScanProgress>? _scanSub;
  bool _initialized = false;

  CleanerController(this._platform, this._db) : super(const CleanerState());

  @override
  void dispose() {
    _scanSub?.cancel();
    super.dispose();
  }

  Future<void> init() async {
    if (_initialized) {
      await refreshOverviewAndPermissions();
      return;
    }
    _initialized = true;
    await refreshOverviewAndPermissions();
    await loadHistoryAndTrend();
  }

  Future<void> refreshOverviewAndPermissions() async {
    state = state.copyWith(loadingOverview: true, error: () => null);
    try {
      final overview = await _platform.getStorageOverview();
      final perms = await _platform.getPermissionStatus();
      await _db.recordStorageSnapshot(
        totalBytes: overview.totalBytes,
        usedBytes: overview.usedBytes,
        freeBytes: overview.freeBytes,
      );
      final trend = await _db.loadStorageHistory();
      if (!mounted) return;
      final mascot = state.scanning
          ? state.mascotState
          : (!perms.anyMediaGranted && overview.totalBytes > 0)
          ? MascotState.permission
          : (overview.usedRatio >= 0.88
                ? MascotState.warning
                : MascotState.idle);
      state = state.copyWith(
        overview: overview,
        permissions: perms,
        storageHistory: trend.map(StorageHistoryPoint.fromRow).toList(),
        loadingOverview: false,
        mascotState: mascot,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        loadingOverview: false,
        error: () => 'Could not inspect storage: $e',
      );
    }
  }

  Future<void> loadHistoryAndTrend() async {
    try {
      final histRows = await _db.loadCleanerHistory();
      final trendRows = await _db.loadStorageHistory();
      if (!mounted) return;
      state = state.copyWith(
        history: histRows.map(CleanerHistoryEntry.fromRow).toList(),
        storageHistory: trendRows.map(StorageHistoryPoint.fromRow).toList(),
      );
    } catch (_) {}
  }

  Future<void> clearHistory() async {
    await _db.clearCleanerHistory();
    await loadHistoryAndTrend();
  }

  void setMascotState(MascotState next) {
    state = state.copyWith(mascotState: next);
  }

  Future<CleanerPermissionStatus> requestMediaPermissions(
    List<String> types,
  ) async {
    state = state.copyWith(mascotState: MascotState.permission);
    final updated = await _platform.requestMediaPermissions(types);
    if (!mounted) return updated;
    state = state.copyWith(
      permissions: updated,
      mascotState: updated.anyMediaGranted
          ? MascotState.success
          : MascotState.warning,
    );
    await refreshOverviewAndPermissions();
    return updated;
  }

  Future<CleanerPermissionStatus> pickSafFolder() async {
    state = state.copyWith(mascotState: MascotState.permission);
    final updated = await _platform.pickSafFolder();
    if (!mounted) return updated;
    state = state.copyWith(
      permissions: updated,
      mascotState: updated.safFolders.isNotEmpty
          ? MascotState.welcome
          : MascotState.idle,
    );
    await refreshOverviewAndPermissions();
    return updated;
  }

  Future<CleanerPermissionStatus> revokeSafFolder(String uri) async {
    final updated = await _platform.revokeSafFolder(uri);
    if (!mounted) return updated;
    state = state.copyWith(permissions: updated);
    return updated;
  }

  Future<CleanerScanResult?> startQuickScan() async {
    if (state.scanning) return null;
    await _scanSub?.cancel();
    state = state.copyWith(
      scanning: true,
      error: () => null,
      mascotState: MascotState.scanning,
      scanProgress: const CleanerScanProgress(
        stepIndex: 0,
        totalSteps: 8,
        categoryKey: 'junk',
        label: 'Initializing deep scanner...',
        progress: 0.02,
      ),
    );

    _scanSub = _platform.scanProgressStream.listen((prog) {
      if (!mounted || !state.scanning) return;
      final mascot = prog.stepIndex == 1 || prog.stepIndex == 2
          ? MascotState.searching
          : (prog.stepIndex == 6 ? MascotState.thinking : MascotState.scanning);
      state = state.copyWith(scanProgress: prog, mascotState: mascot);
    });

    try {
      final result = await _platform.startFullScan();
      await _scanSub?.cancel();
      _scanSub = null;
      if (!mounted) return result;

      if (result == null) {
        // Scan cancelled cleanly
        state = state.copyWith(scanning: false, mascotState: MascotState.idle);
        return null;
      }

      // Pre-select ONLY KadakStore's own safe temp/cache junk. User
      // files (APKs, .bak backups, photos, duplicate copies, SAF and
      // MediaStore items) are never auto-selected; the user taps them
      // and still confirms before anything is deleted.
      final recommended = result.safeAutoSelectIds;

      await _db.insertCleanerHistory(
        id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
        actionType: 'scan',
        title: 'Quick Device Scan',
        itemsAffected:
            result.junkItems.length +
            result.exactDuplicatePhotoGroups.length +
            result.duplicateFileGroups.length +
            result.largeFiles.length,
        bytesFreed: 0,
        scannedCount: result.scannedTotalFiles,
      );
      await _db.recordStorageSnapshot(
        totalBytes: result.storageOverview.totalBytes,
        usedBytes: result.storageOverview.usedBytes,
        freeBytes: result.storageOverview.freeBytes,
      );
      await loadHistoryAndTrend();

      if (!mounted) return result;
      state = state.copyWith(
        scanning: false,
        scanResult: () => result,
        overview: result.storageOverview,
        selectedIds: recommended,
        scanProgress: CleanerScanProgress(
          stepIndex: 7,
          totalSteps: 8,
          categoryKey: 'done',
          label: 'Scan complete',
          progress: 1.0,
          scannedCount: result.scannedTotalFiles,
        ),
        mascotState: result.totalReclaimableBytes > 0
            ? MascotState.thinking
            : MascotState.success,
      );
      return result;
    } catch (e) {
      await _scanSub?.cancel();
      _scanSub = null;
      if (!mounted) return null;
      state = state.copyWith(
        scanning: false,
        mascotState: MascotState.warning,
        error: () => 'Scan interrupted: $e',
      );
      return null;
    }
  }

  Future<void> cancelScan() async {
    await _platform.cancelScan();
    await _scanSub?.cancel();
    _scanSub = null;
    if (!mounted) return;
    state = state.copyWith(scanning: false, mascotState: MascotState.idle);
  }

  void toggleSelection(String id) {
    final next = Set<String>.from(state.selectedIds);
    if (!next.remove(id)) {
      next.add(id);
    }
    state = state.copyWith(selectedIds: next);
  }

  void selectMany(Iterable<String> ids) {
    final next = Set<String>.from(state.selectedIds)..addAll(ids);
    state = state.copyWith(selectedIds: next);
  }

  void deselectMany(Iterable<String> ids) {
    final next = Set<String>.from(state.selectedIds)..removeAll(ids);
    state = state.copyWith(selectedIds: next);
  }

  void selectDuplicateCopiesOnly(List<DuplicateGroup> groups) {
    final next = Set<String>.from(state.selectedIds);
    for (final g in groups) {
      if (g.items.isEmpty) continue;
      next.remove(g.items.first.id); // Keep first (newest / best shot)
      next.addAll(g.items.skip(1).map((e) => e.id));
    }
    state = state.copyWith(selectedIds: next);
  }

  /// [toTrash] sends MediaStore items to the Android system trash
  /// (recoverable ~30 days, space not freed yet) instead of permanent
  /// deletion. Items that cannot be trashed are reported failed, never
  /// silently deleted instead.
  Future<CleanExecutionResult> executeCleanup({
    required List<CleanerFileItem> items,
    required String title,
    bool toTrash = false,
  }) async {
    if (items.isEmpty) return const CleanExecutionResult();
    final beforeUsed = state.overview.usedBytes;

    state = state.copyWith(
      cleaning: true,
      cleanProgress: 0.15,
      cleanStatusLabel: 'Preparing ${items.length} items safely...',
      mascotState: MascotState.cleaning,
      error: () => null,
    );

    try {
      state = state.copyWith(
        cleanProgress: 0.42,
        cleanStatusLabel: 'Requesting Android safe cleanup confirmation...',
      );

      final nativeRes = toTrash
          ? await _platform.trashItems(items)
          : await _platform.deleteItems(items);
      if (!mounted) return nativeRes;

      state = state.copyWith(
        cleanProgress: 0.85,
        cleanStatusLabel: 'Recalculating device storage...',
      );

      final afterOverview = await _platform.getStorageOverview();
      final deletedSet = nativeRes.deletedIds.toSet();
      final updatedScan = state.scanResult?.withoutDeletedIds(deletedSet);
      final remainingSelected = Set<String>.from(state.selectedIds)
        ..removeAll(deletedSet);

      final finalResult = CleanExecutionResult(
        deletedIds: nativeRes.deletedIds,
        failedIds: nativeRes.failedIds,
        // Trash does not free space until it empties: report 0.
        freedBytes: toTrash ? 0 : nativeRes.freedBytes,
        cancelled: nativeRes.cancelled,
        trashed: toTrash,
        beforeUsedBytes: beforeUsed,
        afterUsedBytes: afterOverview.usedBytes,
        afterFreeBytes: afterOverview.freeBytes,
        cleanedTitle: title,
      );

      if (nativeRes.deletedIds.isNotEmpty) {
        await _db.insertCleanerHistory(
          id: 'clean_${DateTime.now().millisecondsSinceEpoch}',
          actionType: 'clean',
          title: title,
          itemsAffected: nativeRes.deletedIds.length,
          bytesFreed: toTrash ? 0 : nativeRes.freedBytes,
          scannedCount: items.length,
        );
        await _db.insertCleanerSnapshotDirect(afterOverview);
      }

      await loadHistoryAndTrend();
      if (!mounted) return finalResult;

      state = state.copyWith(
        cleaning: false,
        cleanProgress: 1.0,
        cleanStatusLabel: nativeRes.cancelled
            ? 'Cancelled'
            : 'Cleanup finished',
        overview: afterOverview,
        scanResult: () => updatedScan,
        selectedIds: remainingSelected,
        lastCleanResult: () => finalResult,
        mascotState: nativeRes.deletedIds.isNotEmpty
            ? MascotState.success
            : (nativeRes.cancelled ? MascotState.idle : MascotState.warning),
      );
      return finalResult;
    } catch (e) {
      if (!mounted) return const CleanExecutionResult();
      state = state.copyWith(
        cleaning: false,
        cleanProgress: 0.0,
        mascotState: MascotState.warning,
        error: () => 'Cleanup failed: $e',
      );
      return const CleanExecutionResult();
    }
  }

  /// Exposed helper for widget/integration testing and local preview snapshots.
  void loadTestScanResult(CleanerScanResult result) {
    final recommended = result.safeAutoSelectIds;
    state = state.copyWith(
      overview: result.storageOverview,
      scanResult: () => result,
      selectedIds: recommended,
      mascotState: MascotState.thinking,
    );
  }
}

extension _DbCleanerSnapExt on LocalDatabase {
  Future<void> insertCleanerSnapshotDirect(StorageOverview ov) async {
    if (ov.totalBytes <= 0) return;
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.insert('storage_history', {
      'id': 'clean_snap_$now',
      'total_bytes': ov.totalBytes,
      'used_bytes': ov.usedBytes,
      'free_bytes': ov.freeBytes,
      'recorded_at': now,
    });
  }
}

final cleanerProvider = StateNotifierProvider<CleanerController, CleanerState>((
  ref,
) {
  return CleanerController(
    ref.read(cleanerPlatformProvider),
    ref.read(localDbProvider),
  );
});
