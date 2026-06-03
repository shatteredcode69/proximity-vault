import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ble_manager.dart';
import '../theme/app_theme.dart';
import 'pair_device_screen.dart';

class LockedScreen extends StatelessWidget {
  const LockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bleManager = context.watch<BleManager>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.lockedColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock,
                    size: 72,
                    color: AppTheme.lockedColor,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Notes Locked',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.lockedColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _statusMessage(bleManager),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: Colors.grey.shade700),
                ),
                if (bleManager.pairedDeviceName != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Waiting for: ${bleManager.pairedDeviceName}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 32),
                if (bleManager.isScanning)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Scanning for device...',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                if (bleManager.connectionHint.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF292F3D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            bleManager.connectionHint,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFF59E0B)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 18,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Signal strength',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            '${bleManager.signalStrengthLabel} (${bleManager.signalStrengthPercent}%)',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          minHeight: 8,
                          value: bleManager.signalStrengthPercent / 100.0,
                          backgroundColor: const Color(0xFF0F172A),
                          color: bleManager.signalStrengthPercent > 70
                              ? const Color(0xFF4ADE80)
                              : bleManager.signalStrengthPercent > 40
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFEF4444),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Estimated range',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            bleManager.distanceLabel,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PairDeviceScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.bluetooth_searching),
                  label: Text(
                    bleManager.hasPairedDevice
                        ? 'Change Bluetooth Device'
                        : 'Pair Bluetooth Device',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _statusMessage(BleManager bleManager) {
    if (!bleManager.hasPairedDevice) {
      return 'No Bluetooth device paired.\nPair a device to unlock your notes.';
    }
    if (!bleManager.bluetoothAvailable) {
      return 'Bluetooth is turned off.\nEnable Bluetooth to unlock your notes.';
    }
    return 'Your Bluetooth device is out of range.\nBring it closer to unlock your notes automatically.';
  }
}