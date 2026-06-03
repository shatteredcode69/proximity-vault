import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'device_prefs_service.dart';
import 'logger_service.dart';

class BleManager extends ChangeNotifier {
  BleManager() {
    _devicePrefsService = DevicePrefsService();
  }

  // --- DETERMINISTIC 5-METER PROXIMITY THRESHOLDS ---
  static const int rssiTargetLimit = -74; 
  static const int rssiMaxDropLimit = -85; 
  
  static const int maxRetries = 3;
  static const Duration scanTimeout = Duration(seconds: 3);
  static const Duration scanInterval = Duration(seconds: 5);

  late final DevicePrefsService _devicePrefsService;

  bool _initialized = false;
  bool _isScanning = false;
  bool _isNearby = false;
  
  String? _pairedDeviceId;
  String? _pairedDeviceName;
  
  int? _lastRawRssi;
  final List<int> _rssiWindowQueue = [];
  static const int _maxQueueSize = 4;

  DateTime? _lastDeviceDetectionTime;
  int _consecutiveScanFailures = 0;
  String? _errorMessage;
  Timer? _scanLoopTimer;

  bool get initialized => _initialized;
  bool get isScanning => _isScanning;
  bool get hasPairedDevice => _pairedDeviceId != null && _pairedDeviceId!.isNotEmpty;
  String? get pairedDeviceName => _pairedDeviceName;
  String? get pairedDeviceId => _pairedDeviceId;
  String? get errorMessage => _errorMessage;
  bool get isNearby => _isNearby;

  bool get bluetoothAvailable {
    try {
      return FlutterBluePlus.adapterStateNow == BluetoothAdapterState.on;
    } catch (e) {
      return false;
    }
  }

  int get signalStrengthPercent {
    if (!_isNearby || _lastRawRssi == null) return 0;
    return ((_lastRawRssi! + 100) * 100 ~/ 40).clamp(0, 100);
  }

  String get signalStrengthLabel {
    if (!_isNearby || _lastRawRssi == null) return 'Disconnected';
    if (_lastRawRssi! >= -60) return 'Strong';
    if (_lastRawRssi! >= -74) return 'Moderate';
    return 'Weak';
  }

  String get distanceLabel {
    if (!_isNearby || _lastRawRssi == null) return 'Not Detected';
    if (_lastRawRssi! >= -60) return 'Within 2 Meters';
    if (_lastRawRssi! >= -74) return 'Within 5 Meters';
    return 'Outside Perimeter';
  }

  String get proximityLabel => distanceLabel;

  String get connectionHint {
    if (!hasPairedDevice) return 'No device paired';
    if (_isNearby) return 'Key detected — Proximity: In Range';
    return 'Key not detected — Proximity: Out of Range';
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _loadPairedDevice();
      _setupBluetoothStateListener();
      
      if (hasPairedDevice) {
        _startScanLoop();
      }
      
      _initialized = true;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to initialize Bluetooth';
      _initialized = true;
      notifyListeners();
    }
  }

  void stopMonitoring() {
    _scanLoopTimer?.cancel();
    _scanLoopTimer = null;
    _isScanning = false;
    notifyListeners();
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }

  Future<List<ScanResult>> scanForDevices() async {
    try {
      if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        _errorMessage = 'Bluetooth is disabled';
        return [];
      }

      final Map<String, ScanResult> uniqueDevices = {};
      int retryCount = 0;
      const pairTimeout = Duration(seconds: 4);

      while (retryCount < maxRetries && uniqueDevices.isEmpty) {
        retryCount++;
        StreamSubscription? subscription;
        try {
          subscription = FlutterBluePlus.scanResults.listen((results) {
            for (final result in results) {
              if (result.rssi >= -95) {
                uniqueDevices[result.device.remoteId.str] = result;
              }
            }
          });
          
          await FlutterBluePlus.startScan(timeout: pairTimeout);
          await Future.delayed(pairTimeout);
          await FlutterBluePlus.stopScan();
          
          if (uniqueDevices.isNotEmpty) {
            _consecutiveScanFailures = 0;
            _errorMessage = null;
            break;
          }
        } catch (e) {
          if (retryCount < maxRetries) {
            await Future.delayed(const Duration(milliseconds: 500));
          }
        } finally {
          await subscription?.cancel();
        }
      }

      if (uniqueDevices.isEmpty) {
        _consecutiveScanFailures++;
        if (_consecutiveScanFailures > 2) {
          _errorMessage = 'No hardware discovered.';
        }
      }
      return uniqueDevices.values.toList();
    } catch (e) {
      _errorMessage = 'Scan error';
      return [];
    }
  }

  Future<void> pairDevice({
    required String deviceId,
    required String deviceName,
  }) async {
    try {
      await _devicePrefsService.savePairedDevice(
        deviceId: deviceId,
        deviceName: deviceName,
      );
      _pairedDeviceId = deviceId;
      _pairedDeviceName = deviceName;
      _errorMessage = null;
      _rssiWindowQueue.clear();
      _isNearby = false;
      notifyListeners();
      
      _startScanLoop();
    } catch (e) {
      _errorMessage = 'Failed to link key';
      notifyListeners();
    }
  }

  Future<void> unpairDevice() async {
    try {
      await _devicePrefsService.clearPairedDevice();
      _pairedDeviceId = null;
      _pairedDeviceName = null;
      _lastRawRssi = null;
      _rssiWindowQueue.clear();
      _lastDeviceDetectionTime = null;
      _isNearby = false;
      notifyListeners();
      stopMonitoring();
    } catch (e) {
      _errorMessage = 'Failed to purge key configuration';
      notifyListeners();
    }
  }

  Future<void> _loadPairedDevice() async {
    try {
      _pairedDeviceId = await _devicePrefsService.getPairedDeviceId();
      _pairedDeviceName = await _devicePrefsService.getPairedDeviceName();
    } catch (e) {
      LoggerService.error('Failed to load paired device', e);
    }
  }

  void _setupBluetoothStateListener() {
    try {
      FlutterBluePlus.adapterState.listen((state) {
        if (state == BluetoothAdapterState.off) {
          _isNearby = false;
          notifyListeners();
        }
      });
    } catch (e) {
      LoggerService.warning('Failed to setup BT state listener', e);
    }
  }

  void _startScanLoop() {
    if (!hasPairedDevice) return;
    _scanLoopTimer?.cancel();
    _performScan();
    _scanLoopTimer = Timer.periodic(scanInterval, (_) {
      _performScan();
    });
  }

  Future<void> _performScan() async {
    if (!hasPairedDevice || _isScanning) return;

    try {
      if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        _isNearby = false;
        notifyListeners();
        return;
      }

      _isScanning = true;
      notifyListeners();

      bool foundInScanFrame = false;
      int maximumRssiFound = -100;

      StreamSubscription? subscription;
      try {
        subscription = FlutterBluePlus.scanResults.listen((results) {
          for (final scanResult in results) {
            if (scanResult.device.remoteId.str == _pairedDeviceId) {
              foundInScanFrame = true;
              if (scanResult.rssi > maximumRssiFound) {
                maximumRssiFound = scanResult.rssi;
              }
            }
          }
        });

        await FlutterBluePlus.startScan(
          timeout: scanTimeout,
          continuousUpdates: true,
        );

        await Future.delayed(scanTimeout);
        await FlutterBluePlus.stopScan();

        if (foundInScanFrame) {
          _lastRawRssi = maximumRssiFound;
          _lastDeviceDetectionTime = DateTime.now();

          _rssiWindowQueue.add(maximumRssiFound);
          if (_rssiWindowQueue.length > _maxQueueSize) {
            _rssiWindowQueue.removeAt(0);
          }
        } else {
          if (_rssiWindowQueue.isNotEmpty) {
            _rssiWindowQueue.add(-100);
            if (_rssiWindowQueue.length > _maxQueueSize) {
              _rssiWindowQueue.removeAt(0);
            }
          }
        }

        double windowSum = 0;
        for (var value in _rssiWindowQueue) {
          windowSum += value;
        }
        double averageCalculatedRssi = _rssiWindowQueue.isNotEmpty
            ? windowSum / _rssiWindowQueue.length
            : -100.0;

        final currentThreshold = _isNearby ? rssiMaxDropLimit : rssiTargetLimit;
        final int secondsSinceSeen = _lastDeviceDetectionTime != null
            ? DateTime.now().difference(_lastDeviceDetectionTime!).inSeconds
            : 999;

        if (foundInScanFrame &&
            averageCalculatedRssi >= currentThreshold &&
            secondsSinceSeen <= 10) {
          _isNearby = true;
        } else {
          _isNearby = false;
        }

        _isScanning = false;
        notifyListeners();
      } finally {
        await subscription?.cancel();
      }
    } catch (e) {
      _isScanning = false;
      notifyListeners();
    }
  }
}