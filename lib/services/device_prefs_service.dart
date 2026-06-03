import 'package:shared_preferences/shared_preferences.dart';

/// Persists the paired BLE device ID and display name locally on the phone.
class DevicePrefsService {
  static const _deviceIdKey = 'paired_device_id';
  static const _deviceNameKey = 'paired_device_name';

  /// Saves the paired Bluetooth device identifiers.
  Future<void> savePairedDevice({
    required String deviceId,
    required String deviceName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_deviceIdKey, deviceId);
    await prefs.setString(_deviceNameKey, deviceName);
  }

  /// Returns the saved device ID, or null if none is paired.
  Future<String?> getPairedDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_deviceIdKey);
  }

  /// Returns the saved device display name, or null if none is paired.
  Future<String?> getPairedDeviceName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_deviceNameKey);
  }

  /// Clears the paired device (used when re-pairing or logging out).
  Future<void> clearPairedDevice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_deviceIdKey);
    await prefs.remove(_deviceNameKey);
  }

  /// Checks whether a device has been paired previously.
  Future<bool> hasPairedDevice() async {
    final id = await getPairedDeviceId();
    return id != null && id.isNotEmpty;
  }
}
