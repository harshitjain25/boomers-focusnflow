import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Initialized only by the real app entry point, not emulator demos.
class AppInsights {
  static bool _enabled = false;
  static final plannerTips = ValueNotifier<bool>(true);
  static const _tipsKey = 'planner_tips_enabled';
  static const _testCrash = bool.fromEnvironment('FOCUSNFLOW_TEST_CRASH');

  static bool get allowTestCrash => _enabled && kDebugMode && _testCrash;

  static void initialize() {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    _enabled = true;
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
      return true;
    };
    unawaited(_configureRemote());
  }

  static Future<void> _configureRemote() async {
    try {
      final config = FirebaseRemoteConfig.instance;
      await config.setDefaults(const {_tipsKey: true});
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 1)
              : const Duration(hours: 12),
        ),
      );
      plannerTips.value = config.getBool(_tipsKey);
      // App-lifetime listener; real-time updates bypass the fetch interval.
      config.onConfigUpdated.listen((_) async {
        try {
          await config.activate();
          plannerTips.value = config.getBool(_tipsKey);
        } catch (_) {
          // Retain the previously activated value.
        }
      }, onError: (Object _) {});
      await config.fetchAndActivate();
      plannerTips.value = config.getBool(_tipsKey);
    } catch (_) {
      // The default works without a network connection.
    }
  }

  static Future<void> event(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!_enabled) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (_) {
      // Analytics must never block planner operations.
    }
  }

  static void crashForDemo() {
    if (allowTestCrash) FirebaseCrashlytics.instance.crash();
  }
}
