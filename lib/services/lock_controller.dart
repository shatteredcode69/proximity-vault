import 'package:flutter/foundation.dart';

import 'ble_manager.dart';
import 'logger_service.dart';

/// Controls lock state based purely on Bluetooth Proximity.
class LockController extends ChangeNotifier {
  LockController({required BleManager bleManager})
    : _bleManager = bleManager {
    _bleManager.addListener(_onBleStateChanged);
    updateLockState();
  }

  final BleManager _bleManager;

  bool _isLocked = true;
  DateTime? _lastOutOfRangeTime;

  bool get isLocked => _isLocked;
  bool get isUnlocked => !_isLocked;

  void _onBleStateChanged() {
    updateLockState();
  }

  void updateLockState() {
    final previousLocked = _isLocked;

    if (_bleManager.hasPairedDevice && _bleManager.isNearby) {
      _isLocked = false;
      _lastOutOfRangeTime = null;
    } else {
      _isLocked = true;
      
      if (_lastOutOfRangeTime == null) {
        _lastOutOfRangeTime = DateTime.now();
      }
    }

    if (_isLocked != previousLocked) {
      LoggerService.info(
        _isLocked ? '🔐 Transition: UNLOCKED → LOCKED' : '🔓 Transition: LOCKED → UNLOCKED',
      );
      notifyListeners();
    }
  }

  void resetDeviceDetectionTimeout() {
    _lastOutOfRangeTime = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _bleManager.removeListener(_onBleStateChanged);
    super.dispose();
  }
}