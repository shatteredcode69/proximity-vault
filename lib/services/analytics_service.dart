import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'logger_service.dart';

/// Firebase Analytics and Crashlytics integration service.
class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  static final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  /// Initialize crash reporting
  static Future<void> initializeCrashReporting() async {
    try {
      // Pass all uncaught "fatal" exceptions to Crashlytics
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };
      LoggerService.info('✓ Crashlytics initialized');
    } catch (e) {
      LoggerService.error('Failed to initialize Crashlytics', e);
    }
  }

  /// Log user registration event
  static Future<void> logRegistration(String email) async {
    try {
      await _analytics.logSignUp(signUpMethod: 'email');
      LoggerService.debug('Analytics: User registration logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log registration', e);
    }
  }

  /// Log user login event
  static Future<void> logLogin(String email) async {
    try {
      await _analytics.logLogin(loginMethod: 'email');
      LoggerService.debug('Analytics: User login logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log login', e);
    }
  }

  /// Log device pairing
  static Future<void> logDevicePaired(String deviceName) async {
    try {
      await _analytics.logEvent(
        name: 'device_paired',
        parameters: {
          'device_name': deviceName,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      LoggerService.debug('Analytics: Device pairing logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log device pairing', e);
    }
  }

  /// Log note creation
  static Future<void> logNoteCreated() async {
    try {
      await _analytics.logEvent(
        name: 'note_created',
        parameters: {'timestamp': DateTime.now().toIso8601String()},
      );
      LoggerService.debug('Analytics: Note creation logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log note creation', e);
    }
  }

  /// Log note deletion
  static Future<void> logNoteDeleted() async {
    try {
      await _analytics.logEvent(
        name: 'note_deleted',
        parameters: {'timestamp': DateTime.now().toIso8601String()},
      );
      LoggerService.debug('Analytics: Note deletion logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log note deletion', e);
    }
  }

  /// Log auto-lock event
  static Future<void> logAutoLock() async {
    try {
      await _analytics.logEvent(
        name: 'auto_lock_triggered',
        parameters: {'timestamp': DateTime.now().toIso8601String()},
      );
      LoggerService.debug('Analytics: Auto-lock logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log auto-lock', e);
    }
  }

  /// Log BLE scan failure
  static Future<void> logBLEScanFailure(String reason) async {
    try {
      await _analytics.logEvent(
        name: 'ble_scan_failure',
        parameters: {
          'reason': reason,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      LoggerService.debug('Analytics: BLE scan failure logged');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to log BLE scan failure', e);
    }
  }

  /// Record exception to Crashlytics
  static Future<void> recordException(
    dynamic exception,
    StackTrace stackTrace,
  ) async {
    try {
      await _crashlytics.recordError(exception, stackTrace);
      LoggerService.error('Exception recorded to Crashlytics', exception);
    } catch (e) {
      LoggerService.warning('Failed to record exception to Crashlytics', e);
    }
  }

  /// Set user ID for analytics tracking
  static Future<void> setUserId(String userId) async {
    try {
      await _analytics.setUserId(id: userId);
      LoggerService.debug('Analytics: User ID set');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to set user ID', e);
    }
  }

  /// Clear user ID on logout
  static Future<void> clearUserId() async {
    try {
      await _analytics.setUserId(id: null);
      LoggerService.debug('Analytics: User ID cleared');
    } catch (e) {
      LoggerService.warning('Analytics: Failed to clear user ID', e);
    }
  }
}
