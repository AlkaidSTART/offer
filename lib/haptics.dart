import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Unified haptic & mobile vibration service.
///
/// Combines Flutter's [HapticFeedback] with the native `vibration` plugin
/// (Android Vibrator / VibrationEffect & iOS CoreHaptics) so that key user
/// actions produce distinct, noticeable tactile feedback while remaining safe
/// on Web, desktop, simulators, and widget tests.
abstract final class Haptics {
  static bool enabled = true;

  static bool? _hasVibrator;
  static bool? _hasAmplitude;
  static bool? _hasCustom;

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<bool> _prepare() async {
    if (!enabled || !_isMobile) return false;
    if (_hasVibrator != null) return _hasVibrator!;
    try {
      _hasVibrator = await Vibration.hasVibrator();
      if (_hasVibrator == true) {
        _hasCustom = await Vibration.hasCustomVibrationsSupport();
        _hasAmplitude = await Vibration.hasAmplitudeControl();
      } else {
        _hasCustom = false;
        _hasAmplitude = false;
      }
    } catch (_) {
      _hasVibrator = false;
      _hasCustom = false;
      _hasAmplitude = false;
    }
    return _hasVibrator!;
  }

  static Future<void> _playPattern(
    List<int> pattern,
    List<int> intensities,
    Future<void> Function() fallback,
  ) async {
    if (!enabled) return;
    if (await _prepare() && _hasCustom == true) {
      try {
        await Vibration.vibrate(
          pattern: pattern,
          intensities: _hasAmplitude == true ? intensities : const [],
        );
        return;
      } catch (_) {}
    }
    try {
      await fallback();
    } catch (_) {}
  }

  /// Ultra-light crisp detent for scrubbing, expanding, row taps, and back navigation.
  static void tick() {
    if (!enabled) return;
    if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
      unawaited(_playAndroidPulse(12, 90, HapticFeedback.selectionClick));
      return;
    }
    unawaited(_safe(HapticFeedback.selectionClick));
  }

  /// Crisp tick for tabs, filter pills, toggles, bookmarks, and presses.
  static void tap() {
    if (!enabled) return;
    if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
      unawaited(_playAndroidPulse(18, 115, HapticFeedback.lightImpact));
      return;
    }
    unawaited(_safe(HapticFeedback.lightImpact));
  }

  /// Solid tactile thump for drag start, drop, reordering, or calendar export.
  static void impact() {
    if (!enabled) return;
    if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
      unawaited(_playAndroidPulse(30, 185, HapticFeedback.mediumImpact));
      return;
    }
    unawaited(_safe(HapticFeedback.mediumImpact));
  }

  /// Crisp double-pulse when saving, updating progress, importing, or restoring.
  static void success() {
    unawaited(
      _playPattern(
        const [0, 18, 45, 28],
        const [0, 130, 0, 210],
        HapticFeedback.mediumImpact,
      ),
    );
  }

  /// Celebratory triple-pulse crescendo when landing an Offer.
  static void celebrate() {
    unawaited(
      _playPattern(
        const [0, 30, 55, 45, 65, 85],
        const [0, 140, 0, 200, 0, 255],
        HapticFeedback.heavyImpact,
      ),
    );
  }

  /// Distinct warning pulse for archiving or moving an application to trash.
  static void warning() {
    unawaited(
      _playPattern(
        const [0, 35, 50, 18],
        const [0, 190, 0, 110],
        HapticFeedback.mediumImpact,
      ),
    );
  }

  /// Sharp error buzz for validation failures or operation errors.
  static void error() {
    unawaited(
      _playPattern(
        const [0, 35, 45, 35, 45, 45],
        const [0, 220, 0, 220, 0, 255],
        HapticFeedback.heavyImpact,
      ),
    );
  }

  static Future<void> _playAndroidPulse(
    int duration,
    int amplitude,
    Future<void> Function() fallback,
  ) async {
    if (await _prepare() && _hasCustom == true) {
      try {
        await Vibration.vibrate(
          duration: duration,
          amplitude: _hasAmplitude == true ? amplitude : -1,
        );
        return;
      } catch (_) {}
    }
    await _safe(fallback);
  }

  static Future<void> _safe(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (_) {}
  }
}
