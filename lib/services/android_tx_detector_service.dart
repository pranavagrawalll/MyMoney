import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/services/duplicate_detection_service.dart';
import 'package:mymoney/services/notification_transaction_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DetectorPermissionStatus {
  final bool isAndroid;
  final bool smsGranted;
  final bool notificationAccessGranted;
  final bool masterEnabled;

  const DetectorPermissionStatus({
    required this.isAndroid,
    required this.smsGranted,
    required this.notificationAccessGranted,
    required this.masterEnabled,
  });
}

class AndroidTxDetectorService {
  AndroidTxDetectorService._();

  static final AndroidTxDetectorService instance = AndroidTxDetectorService._();

  static const MethodChannel _channel = MethodChannel('mymoney/tx_detector');
  static const EventChannel _events = EventChannel(
    'mymoney/tx_detector_events',
  );

  static const List<String> supportedApps = [
    'GPay',
    'PhonePe',
    'Paytm',
    'BHIM',
    'Bank SMS',
  ];

  static const String _prefMasterKey = 'mymoney_tx_detect_master';
  static String _prefAppKey(String app) => 'mymoney_tx_detect_app_$app';

  final DetectedNotificationRepository _repository =
      DetectedNotificationRepository();
  final StreamController<DetectedTransactionCandidate> _candidateController =
      StreamController<DetectedTransactionCandidate>.broadcast();

  StreamSubscription<dynamic>? _nativeSub;
  bool _started = false;

  Stream<DetectedTransactionCandidate> get onCandidateDetected =>
      _candidateController.stream;

  @visibleForTesting
  bool? isWebOverride;

  bool get _isWeb => isWebOverride ?? kIsWeb;

  bool get isAndroidPlatform => !_isWeb && Platform.isAndroid;

  Future<bool> isMasterEnabled() async {
    if (_isWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefMasterKey) ?? true;
  }

  Future<void> setMasterEnabled(bool enabled) async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefMasterKey, enabled);
    if (isAndroidPlatform) {
      try {
        await _channel.invokeMethod('setDetectionEnabled', {
          'enabled': enabled && AppRemoteConfig.instance.smsAutodetectEnabled,
        });
      } catch (_) {}
    }
  }

  Future<Map<String, bool>> getAppPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final app in supportedApps)
        app: prefs.getBool(_prefAppKey(app)) ?? true,
    };
  }

  Future<void> setAppEnabled(String appName, bool enabled) async {
    if (_isWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefAppKey(appName), enabled);
  }

  Future<DetectorPermissionStatus> getPermissionStatus() async {
    if (_isWeb) {
      return const DetectorPermissionStatus(
        isAndroid: false,
        smsGranted: false,
        notificationAccessGranted: false,
        masterEnabled: false,
      );
    }
    final master = await isMasterEnabled();
    if (!isAndroidPlatform) {
      return DetectorPermissionStatus(
        isAndroid: false,
        smsGranted: false,
        notificationAccessGranted: false,
        masterEnabled: master,
      );
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getPermissionStatus',
      );
      return DetectorPermissionStatus(
        isAndroid: true,
        smsGranted: res?['smsGranted'] == true,
        notificationAccessGranted: res?['notificationAccessGranted'] == true,
        masterEnabled: master,
      );
    } catch (_) {
      return DetectorPermissionStatus(
        isAndroid: true,
        smsGranted: false,
        notificationAccessGranted: false,
        masterEnabled: master,
      );
    }
  }

  Future<bool> requestSmsPermission() async {
    if (!isAndroidPlatform) return false;
    try {
      final granted = await _channel.invokeMethod<bool>('requestSmsPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationListenerSettings() async {
    if (!isAndroidPlatform) return;
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {}
  }

  Future<void> startListening() async {
    if (_isWeb || !AppRemoteConfig.instance.smsAutodetectEnabled) return;
    if (_started) return;
    _started = true;

    if (isAndroidPlatform) {
      try {
        await _channel.invokeMethod('setDetectionEnabled', {
          'enabled': await isMasterEnabled(),
        });
      } catch (_) {}
      _nativeSub = _events.receiveBroadcastStream().listen((event) {
        if (event is Map) {
          _handleRawNativePayload(Map<String, dynamic>.from(event));
        }
      }, onError: (_) {});
      await pollPendingNativeDetections();
    }
  }

  Future<void> stopListening() async {
    await _nativeSub?.cancel();
    _nativeSub = null;
    _started = false;
    if (isAndroidPlatform) {
      try {
        await _channel.invokeMethod('setDetectionEnabled', {'enabled': false});
      } catch (_) {}
    }
  }

  Future<List<DetectedTransactionCandidate>>
  pollPendingNativeDetections() async {
    if (_isWeb) return const [];
    if (isAndroidPlatform) {
      try {
        final rawList = await _channel.invokeListMethod<dynamic>(
          'drainPendingEvents',
        );
        if (rawList != null) {
          for (final item in rawList) {
            if (item is Map) {
              await _handleRawNativePayload(Map<String, dynamic>.from(item));
            }
          }
        }
      } catch (_) {}
    }
    return _repository.getPending();
  }

  Future<DetectedTransactionCandidate?> ingestRawMessage({
    required String rawText,
    String sourcePackage = 'sms',
    DateTime? timestamp,
    bool emitToStream = true,
  }) async {
    if (_isWeb ||
        !AppRemoteConfig.instance.smsAutodetectEnabled ||
        !(await isMasterEnabled())) {
      return null;
    }
    final candidate = NotificationTransactionParser.parse(
      rawText: rawText,
      sourcePackage: sourcePackage,
      timestamp: timestamp,
    );
    if (candidate == null) return null;

    final appPrefs = await getAppPreferences();
    final appKey = appPrefs.containsKey(candidate.sourceApp)
        ? candidate.sourceApp
        : (sourcePackage == 'sms' ? 'Bank SMS' : null);
    if (appKey != null && appPrefs[appKey] == false) {
      return null;
    }

    final recent = await _repository.getHistory(limit: 40);
    final match = DuplicateDetectionService.evaluateIncomingCandidate(
      incoming: candidate,
      recentCandidates: recent,
    );
    if (match.kind == AlertMatchKind.autoMergeSamePayment &&
        match.existingCandidate != null &&
        match.mergedCandidate != null) {
      final merged = match.mergedCandidate!;
      await _repository.markStatus(match.existingCandidate!.id, 'merged');
      final insertedMerged = await _repository.recordIfNew(
        merged.copyWith(status: 'pending'),
        skipLedgerMatch: true,
      );
      if (!insertedMerged) return null;
      return merged;
    }

    final inserted = await _repository.recordIfNew(candidate);
    if (!inserted) return null;

    if (emitToStream) {
      _candidateController.add(candidate);
    }
    return candidate;
  }

  Future<void> _handleRawNativePayload(Map<String, dynamic> payload) async {
    final rawText = payload['text']?.toString() ?? '';
    final pkg = payload['sourcePackage']?.toString() ?? 'sms';
    final tsMillis = payload['timestampMillis'];
    final dt = tsMillis is num
        ? DateTime.fromMillisecondsSinceEpoch(tsMillis.toInt())
        : DateTime.now();
    await ingestRawMessage(rawText: rawText, sourcePackage: pkg, timestamp: dt);
  }

  void dispose() {
    _nativeSub?.cancel();
    _nativeSub = null;
    _started = false;
  }
}
