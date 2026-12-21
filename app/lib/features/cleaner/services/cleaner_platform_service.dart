import 'dart:async';
import 'dart:collection';
import 'package:flutter/services.dart';
import '../models/cleaner_models.dart';

class CleanerPlatformService {
  static const MethodChannel _channel = MethodChannel(
    'com.techkadak.kadakstore/platform',
  );
  static const EventChannel _cleanerEvents = EventChannel(
    'com.techkadak.kadakstore/cleaner_events',
  );

  final LinkedHashMap<String, Uint8List> _thumbCache =
      LinkedHashMap<String, Uint8List>();
  static const int _maxThumbEntries = 140;

  Stream<CleanerScanProgress> get scanProgressStream =>
      _cleanerEvents.receiveBroadcastStream().map((event) {
        if (event is Map) {
          return CleanerScanProgress.fromMap(Map<String, dynamic>.from(event));
        }
        return const CleanerScanProgress();
      });

  Future<StorageOverview> getStorageOverview() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerStorageOverview',
      );
      if (res != null) return StorageOverview.fromMap(res);
    } catch (_) {}
    return const StorageOverview();
  }

  Future<CleanerPermissionStatus> getPermissionStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerPermissionStatus',
      );
      if (res != null) return CleanerPermissionStatus.fromMap(res);
    } catch (_) {}
    return const CleanerPermissionStatus();
  }

  Future<CleanerPermissionStatus> requestMediaPermissions(
    List<String> types,
  ) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerRequestMediaPermissions',
        {'types': types},
      );
      if (res != null) return CleanerPermissionStatus.fromMap(res);
    } catch (_) {}
    return getPermissionStatus();
  }

  Future<CleanerPermissionStatus> pickSafFolder() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerPickSafFolder',
      );
      if (res != null) return CleanerPermissionStatus.fromMap(res);
    } catch (_) {}
    return getPermissionStatus();
  }

  Future<CleanerPermissionStatus> revokeSafFolder(String uri) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerRevokeSafFolder',
        {'uri': uri},
      );
      if (res != null) return CleanerPermissionStatus.fromMap(res);
    } catch (_) {}
    return getPermissionStatus();
  }

  Future<void> openAppStorageSettings() async {
    try {
      await _channel.invokeMethod('cleanerOpenAppSettings');
    } catch (_) {}
  }

  Future<bool> openSystemStorageScreen() async {
    try {
      return await _channel.invokeMethod<bool>('cleanerOpenSystemStorage') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openSystemDownloads() async {
    try {
      return await _channel.invokeMethod<bool>('cleanerOpenSystemDownloads') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openFileInSystem(String uri, {String? mimeType}) async {
    try {
      return await _channel.invokeMethod<bool>('cleanerOpenFile', {
            'uri': uri,
            'mimeType': mimeType,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<CleanerScanResult?> startFullScan() async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'cleanerStartScan',
    );
    if (res == null) return null;
    if (res['cancelled'] == true) return null;
    return CleanerScanResult.fromMap(res);
  }

  Future<void> cancelScan() async {
    try {
      await _channel.invokeMethod('cleanerCancelScan');
    } catch (_) {}
  }

  Future<Uint8List?> getThumbnail(String uri, {int maxPx = 192}) async {
    if (uri.isEmpty) return null;
    final key = '$maxPx:$uri';
    final cached = _thumbCache.remove(key);
    if (cached != null) {
      _thumbCache[key] = cached;
      return cached;
    }
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'cleanerGetThumbnail',
        {'uri': uri, 'maxPx': maxPx},
      );
      if (bytes != null && bytes.isNotEmpty) {
        if (_thumbCache.length >= _maxThumbEntries) {
          _thumbCache.remove(_thumbCache.keys.first);
        }
        _thumbCache[key] = bytes;
        return bytes;
      }
    } catch (_) {}
    return null;
  }

  Future<CleanExecutionResult> deleteItems(List<CleanerFileItem> items) async {
    if (items.isEmpty) return const CleanExecutionResult();
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'cleanerDeleteItems',
      {'items': items.map((e) => e.toDeletePayload()).toList()},
    );
    if (res == null) {
      return CleanExecutionResult(failedIds: items.map((e) => e.id).toList());
    }
    final deleted =
        (res['deletedIds'] as List?)?.map((e) => e.toString()).toList() ??
        const [];
    final failed =
        (res['failedIds'] as List?)?.map((e) => e.toString()).toList() ??
        const [];
    final freed = (res['freedBytes'] as num?)?.toInt() ?? 0;
    final cancelled = res['cancelled'] == true;
    return CleanExecutionResult(
      deletedIds: deleted,
      failedIds: failed,
      freedBytes: freed,
      cancelled: cancelled,
    );
  }

  /// Moves MediaStore items to the Android system trash (API 30+).
  /// Trashed ids come back in [CleanExecutionResult.deletedIds] (they
  /// leave the scan lists) with freedBytes 0 — trash frees space only
  /// when it empties. Non-MediaStore items fail, never delete instead.
  Future<CleanExecutionResult> trashItems(List<CleanerFileItem> items) async {
    if (items.isEmpty) return const CleanExecutionResult(trashed: true);
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'cleanerTrashItems',
        {'items': items.map((e) => e.toDeletePayload()).toList()},
      );
      if (res == null) {
        return CleanExecutionResult(
          failedIds: items.map((e) => e.id).toList(),
          trashed: true,
        );
      }
      return CleanExecutionResult(
        deletedIds:
            (res['trashedIds'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        failedIds:
            (res['failedIds'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        freedBytes: 0,
        cancelled: res['cancelled'] == true,
        trashed: true,
      );
    } catch (_) {
      return CleanExecutionResult(
        failedIds: items.map((e) => e.id).toList(),
        trashed: true,
      );
    }
  }
}
