import '../logic/phase6_logic.dart';
import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';

class ApkInspectionResult {
  final bool exists;
  final int sizeBytes;
  final String actualSha256;
  final String? expectedSha256;
  final String checksumStatus; // verified | mismatch | no_upstream_checksum
  final String? packageName;
  final String? versionName;
  final int versionCode;
  final int? minSdk;
  final int? targetSdk;
  final List<String> permissions;
  final String? signingCertSha256;
  final bool signatureConflict;
  final List<String> bundledAbis;
  final List<String> detectedTrackers;
  final bool isDebuggable;

  const ApkInspectionResult({
    required this.exists,
    this.sizeBytes = 0,
    this.actualSha256 = '',
    this.expectedSha256,
    this.checksumStatus = 'no_upstream_checksum',
    this.packageName,
    this.versionName,
    this.versionCode = 0,
    this.minSdk,
    this.targetSdk,
    this.permissions = const [],
    this.signingCertSha256,
    this.signatureConflict = false,
    this.bundledAbis = const [],
    this.detectedTrackers = const [],
    this.isDebuggable = false,
  });

  bool get isChecksumMismatch => checksumStatus == 'mismatch';
  bool get isVerified => checksumStatus == 'verified';
}

class PlayUpdateStatus {
  final bool supported;
  final bool updateAvailable;
  final int? availableVersionCode;
  final bool flexibleAllowed;
  final bool immediateAllowed;

  const PlayUpdateStatus({
    this.supported = false,
    this.updateAvailable = false,
    this.availableVersionCode,
    this.flexibleAllowed = false,
    this.immediateAllowed = false,
  });
}

/// Background download service se aane wala ek asal event.
/// event: progress | completed | failed | paused | cancelled |
/// waiting_wifi | started. Bytes/speed hamesha asal transfer se.
class BackgroundDownloadEvent {
  final String taskId;
  final String event;
  final int downloadedBytes;
  final int totalBytes;
  final double speedBytesPerSec;
  final bool supportsRange;
  final bool retryable;
  final String? error;

  const BackgroundDownloadEvent({
    required this.taskId,
    required this.event,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.speedBytesPerSec = 0,
    this.supportsRange = true,
    this.retryable = false,
    this.error,
  });

  factory BackgroundDownloadEvent.fromMap(Map<dynamic, dynamic> map) =>
      BackgroundDownloadEvent(
        taskId: map['taskId']?.toString() ?? '',
        event: map['event']?.toString() ?? '',
        downloadedBytes: (map['downloadedBytes'] as num?)?.toInt() ?? 0,
        totalBytes: (map['totalBytes'] as num?)?.toInt() ?? 0,
        speedBytesPerSec: (map['speedBytesPerSec'] as num?)?.toDouble() ?? 0,
        supportsRange: map['supportsRange'] != false,
        retryable: map['retryable'] == true,
        error: map['error']?.toString(),
      );
}

class AndroidPlatformService {
  static const MethodChannel _channel = MethodChannel(
    'com.techkadak.kadakstore/platform',
  );
  static const EventChannel _installEvents = EventChannel(
    'com.techkadak.kadakstore/install_events',
  );
  static const EventChannel _downloadEvents = EventChannel(
    'com.techkadak.kadakstore/download_events',
  );

  Stream<BackgroundDownloadEvent> get downloadEventsStream => _downloadEvents
      .receiveBroadcastStream()
      .where((e) => e is Map)
      .map((e) => BackgroundDownloadEvent.fromMap(e as Map));

  Stream<Map<String, String>> get installEventsStream =>
      _installEvents.receiveBroadcastStream().map((event) {
        if (event is Map) {
          return {
            'packageName': event['packageName']?.toString() ?? '',
            'event': event['event']?.toString() ?? '',
          };
        }
        return <String, String>{};
      });

  Future<int> getDeviceSdk() async {
    try {
      return await _channel.invokeMethod<int>('getDeviceSdk') ?? 34;
    } catch (_) {
      return 34;
    }
  }

  Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getDeviceInfo',
      );
      if (res != null) return res;
    } catch (_) {}
    return {
      'sdkInt': 34,
      'supportedAbis': <String>['arm64-v8a'],
      'manufacturer': 'Android',
      'model': 'Device',
    };
  }

  Future<int> getAvailableStorageBytes() async {
    try {
      return await _channel.invokeMethod<int>('getAvailableStorageBytes') ??
          (2 * 1024 * 1024 * 1024);
    } catch (_) {
      return 2 * 1024 * 1024 * 1024;
    }
  }

  Future<bool> isShizukuInstalled() async {
    try {
      return await _channel.invokeMethod<bool>('isShizukuInstalled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canInstallPackages() async {
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod('openInstallPermissionSettings');
    } catch (_) {}
  }

  Future<ApkInspectionResult> inspectApk(
    String path, {
    String? expectedSha256,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'inspectApk',
        {'path': path, 'expectedSha256': expectedSha256},
      );
      if (res != null && res['exists'] == true) {
        return ApkInspectionResult(
          exists: true,
          sizeBytes: (res['sizeBytes'] as num?)?.toInt() ?? 0,
          actualSha256: res['actualSha256']?.toString() ?? '',
          expectedSha256: res['expectedSha256']?.toString(),
          checksumStatus:
              res['checksumStatus']?.toString() ?? 'no_upstream_checksum',
          packageName: res['packageName']?.toString(),
          versionName: res['versionName']?.toString(),
          versionCode: (res['versionCode'] as num?)?.toInt() ?? 0,
          minSdk: (res['minSdk'] as num?)?.toInt(),
          targetSdk: (res['targetSdk'] as num?)?.toInt(),
          permissions:
              (res['permissions'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
          signingCertSha256: res['signingCertSha256']?.toString(),
          signatureConflict: res['signatureConflict'] == true,
          bundledAbis:
              (res['bundledAbis'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
          detectedTrackers:
              (res['detectedTrackers'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const [],
          isDebuggable: res['isDebuggable'] == true,
        );
      }
    } catch (_) {
      // Pure Dart SHA-256 fallback in unit test or non-Android contexts
    }
    final file = File(path);
    if (!await file.exists()) {
      return const ApkInspectionResult(exists: false);
    }
    final digest = await sha256.bind(file.openRead()).first;
    final actual = digest.toString().toLowerCase();
    final normExpected = expectedSha256?.trim().toLowerCase();
    final status = (normExpected != null && normExpected.length == 64)
        ? (normExpected == actual ? 'verified' : 'mismatch')
        : 'no_upstream_checksum';
    return ApkInspectionResult(
      exists: true,
      sizeBytes: await file.length(),
      actualSha256: actual,
      expectedSha256: normExpected,
      checksumStatus: status,
    );
  }

  Future<Map<String, dynamic>> installApk(String path) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'installApk',
        {'path': path},
      );
      return res ?? {'started': false, 'reason': 'unknown'};
    } catch (e) {
      return {'started': false, 'reason': e.toString()};
    }
  }

  Future<Map<String, InstalledPackageInfo>> getInstalledPackages({
    List<String> hints = const [],
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'getInstalledPackages',
        {'packageHints': hints},
      );
      if (raw == null) return {};
      final result = <String, InstalledPackageInfo>{};
      raw.forEach((key, val) {
        if (val is Map) {
          final pkg = key.toString();
          result[pkg] = InstalledPackageInfo(
            packageName: pkg,
            versionName: val['versionName']?.toString() ?? '',
            versionCode: (val['versionCode'] as num?)?.toInt() ?? 0,
            signingCertSha256: val['signingCertSha256']?.toString(),
          );
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<bool> launchApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('launchApp', {
            'packageName': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getSelfInstallInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getSelfInstallInfo',
      );
      return res ?? {'isPlayStoreInstall': false};
    } catch (_) {
      return {'isPlayStoreInstall': false};
    }
  }

  Future<PlayUpdateStatus> checkPlayUpdate() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'checkPlayUpdate',
      );
      if (res == null) return const PlayUpdateStatus();
      return PlayUpdateStatus(
        supported: res['supported'] == true,
        updateAvailable: res['updateAvailable'] == true,
        availableVersionCode: (res['availableVersionCode'] as num?)?.toInt(),
        flexibleAllowed: res['flexibleAllowed'] == true,
        immediateAllowed: res['immediateAllowed'] == true,
      );
    } catch (_) {
      return const PlayUpdateStatus();
    }
  }

  Future<bool> startPlayUpdate({bool immediate = false}) async {
    try {
      return await _channel.invokeMethod<bool>('startPlayUpdate', {
            'immediate': immediate,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasNotificationPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasNotificationPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Phase 6: permission setup — asal haalat + asal result
  // ---------------------------------------------------------------------

  /// Teeno setup permission ki asal haalat. Native na mile
  /// (test/desktop) toh unknown — nakli granted kabhi nahi.
  Future<SetupPermissionStatus> getPermissionSetupStatus({
    bool askedNotifications = false,
    bool askedMedia = false,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'permissionSetupStatus',
      );
      if (res != null) {
        return SetupPermissionStatus.fromNativeMap(
          res,
          askedNotifications: askedNotifications,
          askedMedia: askedMedia,
        );
      }
    } catch (_) {}
    return const SetupPermissionStatus();
  }

  /// Runtime permission maango; Android prompt ke asal faisle ke
  /// baad nayi haalat wapas milti hai.
  Future<SetupPermissionStatus> requestSetupPermission(
    KadakSetupPermission kind, {
    bool askedNotifications = false,
    bool askedMedia = false,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'permissionSetupRequest',
        {'kind': kind.name},
      );
      if (res != null) {
        return SetupPermissionStatus.fromNativeMap(
          res,
          askedNotifications: askedNotifications,
          askedMedia: askedMedia,
        );
      }
    } catch (_) {}
    return getPermissionSetupStatus(
      askedNotifications: askedNotifications,
      askedMedia: askedMedia,
    );
  }

  /// Permanent deny ke baad: app ki Android Settings screen.
  Future<bool> openAppSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> showDownloadNotification({
    required int id,
    required String title,
    required String subtitle,
    required int progress,
    required bool ongoing,
  }) async {
    try {
      await _channel.invokeMethod('showDownloadNotification', {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'progress': progress,
        'ongoing': ongoing,
      });
    } catch (_) {}
  }

  Future<void> cancelDownloadNotification(int id) async {
    try {
      await _channel.invokeMethod('cancelDownloadNotification', {'id': id});
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Phase 3: background download (Android foreground service)
  // ---------------------------------------------------------------------

  /// Foreground service mein asal download shuru/resume karo.
  /// Return: {started: bool, waitingForWifi: bool, reason: String?}.
  /// Channel hi na ho (test/desktop) toh started=false,
  /// reason='channel_unavailable' — caller Dio fallback use karega.
  Future<Map<String, dynamic>> startBackgroundDownload({
    required String taskId,
    required String appName,
    required String url,
    required String destPath,
    required int totalBytes,
    required bool wifiOnly,
    required bool notifyEnabled,
  }) async {
    try {
      final res = await _channel
          .invokeMapMethod<String, dynamic>('startBackgroundDownload', {
            'taskId': taskId,
            'appName': appName,
            'url': url,
            'destPath': destPath,
            'totalBytes': totalBytes,
            'wifiOnly': wifiOnly,
            'notifyEnabled': notifyEnabled,
          });
      return res ?? {'started': false, 'reason': 'unknown'};
    } on MissingPluginException {
      return {'started': false, 'reason': 'channel_unavailable'};
    } catch (e) {
      return {'started': false, 'reason': e.toString()};
    }
  }

  Future<void> pauseBackgroundDownload(String taskId) async {
    try {
      await _channel.invokeMethod('pauseBackgroundDownload', {
        'taskId': taskId,
      });
    } catch (_) {}
  }

  Future<void> cancelBackgroundDownload(String taskId) async {
    try {
      await _channel.invokeMethod('cancelBackgroundDownload', {
        'taskId': taskId,
      });
    } catch (_) {}
  }

  /// Service ki registry (app band hone par bhi bachi rehti hai) —
  /// relaunch par task reconcile karne ke liye. Har entry:
  /// {taskId, status, downloadedBytes, totalBytes, error?} jahan
  /// status: downloading | waiting_wifi | paused | completed |
  /// failed | cancelled.
  Future<List<Map<String, dynamic>>> getBackgroundDownloadState() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>(
        'getBackgroundDownloadState',
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Finished task Dart ne sambhal liya — native registry se hatao,
  /// taaki relaunch par wahi completed dobara reconcile na ho.
  Future<void> ackBackgroundDownload(String taskId) async {
    try {
      await _channel.invokeMethod('ackBackgroundDownload', {'taskId': taskId});
    } catch (_) {}
  }

  /// Asal network haalat: {type: wifi|ethernet|cellular|other|none,
  /// metered: bool}. Jawab na mile toh type='unknown'.
  Future<Map<String, dynamic>> getNetworkInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getNetworkInfo',
      );
      return res ?? {'type': 'unknown', 'metered': false};
    } catch (_) {
      return {'type': 'unknown', 'metered': false};
    }
  }

  /// Phone storage ke asal number (StatFs): {totalBytes, freeBytes}.
  /// Na mile toh dono 0 — UI percent nahi dikhayegi.
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getStorageInfo',
      );
      return res ?? {'totalBytes': 0, 'freeBytes': 0};
    } catch (_) {
      return {'totalBytes': 0, 'freeBytes': 0};
    }
  }

  // ---------------------------------------------------------------------
  // Shizuku — sirf status/permission (unattended install nahi hota)
  // ---------------------------------------------------------------------

  /// {installed, running, authorized, preV11, uid, version}
  Future<Map<String, dynamic>> shizukuStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'shizukuStatus',
      );
      return res ?? {'installed': false, 'running': false, 'authorized': false};
    } catch (_) {
      return {'installed': false, 'running': false, 'authorized': false};
    }
  }

  Future<bool> shizukuRequestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('shizukuRequestPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> shizukuOpenApp() async {
    try {
      return await _channel.invokeMethod<bool>('shizukuOpenApp') ?? false;
    } catch (_) {
      return false;
    }
  }
}
