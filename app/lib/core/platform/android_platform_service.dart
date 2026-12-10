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

class AndroidPlatformService {
  static const MethodChannel _channel = MethodChannel('com.techkadak.kadakstore/platform');
  static const EventChannel _installEvents = EventChannel('com.techkadak.kadakstore/install_events');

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
      final res = await _channel.invokeMapMethod<String, dynamic>('getDeviceInfo');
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
      return await _channel.invokeMethod<int>('getAvailableStorageBytes') ?? (2 * 1024 * 1024 * 1024);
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

  Future<ApkInspectionResult> inspectApk(String path, {String? expectedSha256}) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('inspectApk', {
        'path': path,
        'expectedSha256': expectedSha256,
      });
      if (res != null && res['exists'] == true) {
        return ApkInspectionResult(
          exists: true,
          sizeBytes: (res['sizeBytes'] as num?)?.toInt() ?? 0,
          actualSha256: res['actualSha256']?.toString() ?? '',
          expectedSha256: res['expectedSha256']?.toString(),
          checksumStatus: res['checksumStatus']?.toString() ?? 'no_upstream_checksum',
          packageName: res['packageName']?.toString(),
          versionName: res['versionName']?.toString(),
          versionCode: (res['versionCode'] as num?)?.toInt() ?? 0,
          minSdk: (res['minSdk'] as num?)?.toInt(),
          targetSdk: (res['targetSdk'] as num?)?.toInt(),
          permissions: (res['permissions'] as List?)?.map((e) => e.toString()).toList() ?? const [],
          signingCertSha256: res['signingCertSha256']?.toString(),
          signatureConflict: res['signatureConflict'] == true,
          bundledAbis: (res['bundledAbis'] as List?)?.map((e) => e.toString()).toList() ?? const [],
          detectedTrackers: (res['detectedTrackers'] as List?)?.map((e) => e.toString()).toList() ?? const [],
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
      final res = await _channel.invokeMapMethod<String, dynamic>('installApk', {'path': path});
      return res ?? {'started': false, 'reason': 'unknown'};
    } catch (e) {
      return {'started': false, 'reason': e.toString()};
    }
  }

  Future<Map<String, InstalledPackageInfo>> getInstalledPackages({List<String> hints = const []}) async {
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>('getInstalledPackages', {
        'packageHints': hints,
      });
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
      return await _channel.invokeMethod<bool>('launchApp', {'packageName': packageName}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getSelfInstallInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getSelfInstallInfo');
      return res ?? {'isPlayStoreInstall': false};
    } catch (_) {
      return {'isPlayStoreInstall': false};
    }
  }

  Future<PlayUpdateStatus> checkPlayUpdate() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('checkPlayUpdate');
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
      return await _channel.invokeMethod<bool>('startPlayUpdate', {'immediate': immediate}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasNotificationPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasNotificationPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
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
}
