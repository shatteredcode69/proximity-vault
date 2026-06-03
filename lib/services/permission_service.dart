import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests runtime permissions required for BLE scanning on Android and iOS.
class PermissionService {
  /// Requests Bluetooth and location permissions needed for BLE.
  Future<bool> requestBlePermissions() async {
    late final List<Permission> permissions;

    if (Platform.isAndroid) {
      // Android 12+ uses BLUETOOTH_SCAN and BLUETOOTH_CONNECT
      // Android 11 and below uses BLUETOOTH, BLUETOOTH_ADMIN, and ACCESS_FINE_LOCATION
      permissions = <Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ];
    } else if (Platform.isIOS) {
      permissions = <Permission>[
        Permission.bluetooth,
        Permission.locationWhenInUse,
      ];
    } else {
      return true; // Other platforms don't need Bluetooth permissions
    }

    final statuses = await permissions.request();

    // Check if all requested permissions are granted
    final allGranted = statuses.values.every((status) => status.isGranted);

    if (!allGranted) {
      // Log which permissions were denied
      statuses.forEach((permission, status) {
        if (!status.isGranted) {
          debugPrint('Permission $permission was denied: $status');
        }
      });
    }

    return allGranted;
  }
}
