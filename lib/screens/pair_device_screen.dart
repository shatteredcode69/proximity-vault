import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/ble_manager.dart';

class PairDeviceScreen extends StatefulWidget {
  const PairDeviceScreen({super.key});

  @override
  State<PairDeviceScreen> createState() => _PairDeviceScreenState();
}

class _PairDeviceScreenState extends State<PairDeviceScreen> {
  bool _isScanning = false;
  List<ScanResult> _scanResults = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _scanResults = [];
      _errorMessage = null;
    });

    final bleManager = context.read<BleManager>();

    try {
      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        setState(() {
          _errorMessage = 'Please turn on Bluetooth to scan for nearby devices.';
          _isScanning = false;
        });
        return;
      }

      final results = await bleManager.scanForDevices();
      
      if (mounted) {
        setState(() {
          // THE FIX: We are no longer filtering out devices. 
          // We will show everything the antenna picks up to ensure it's working.
          _scanResults = results;
          _isScanning = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Scan failed: $e';
          _isScanning = false;
        });
      }
    }
  }

  Future<void> _selectDevice(ScanResult result) async {
    final device = result.device;
    
    // THE FIX: Modern Android hides the name in advName during scans.
    String name = device.platformName;
    if (name.isEmpty) {
      name = result.advertisementData.advName;
    }
    if (name.isEmpty) {
      name = 'Unnamed Device'; // Fallback so you can still click it
    }
    
    final bleManager = context.read<BleManager>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pair Device'),
        content: Text(
          'Use "$name" (${device.remoteId.str}) as your proximity key?\n\n'
          'Notes will unlock only when this device is nearby.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Pair'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
      await Future.delayed(const Duration(milliseconds: 400));
      
      if (mounted) {
        await bleManager.pairDevice(
          deviceId: device.remoteId.str,
          deviceName: name,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bleManager = context.watch<BleManager>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pair Bluetooth Device'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              bleManager.stopMonitoring();
              await context.read<AuthService>().logout();
            },
          ),
          if (bleManager.hasPairedDevice)
            IconButton(
              icon: const Icon(Icons.link_off),
              tooltip: 'Unpair Device',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Unpair Device'),
                    content: const Text(
                      'Remove the paired device? Notes will stay locked until you pair again.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Unpair'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && mounted) {
                  await bleManager.unpairDevice();
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          if (bleManager.hasPairedDevice)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                border: Border.all(color: const Color(0xFF2D3748)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.bluetooth_connected,
                    color: Color(0xFF60A5FA),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Currently paired: ${bleManager.pairedDeviceName}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Select a Bluetooth device (earbuds, watch, or tag) to use as your proximity key.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          if (_isScanning)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Scanning for nearby devices...',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFEF4444)),
              ),
            ),
          Expanded(
            child: _scanResults.isEmpty && !_isScanning
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bluetooth_disabled,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No devices found. Ensure GPS Location is ON.',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _startScan,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Scan Again'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _scanResults.length,
                    itemBuilder: (context, index) {
                      final result = _scanResults[index];
                      final device = result.device;
                      
                      // Safely extract the name
                      String name = device.platformName;
                      if (name.isEmpty) name = result.advertisementData.advName;
                      if (name.isEmpty) name = 'Unnamed Device';

                      final scanRssi = result.rssi;
                      final distance = _estimateDistance(scanRssi);
                      final quality = _signalLabel(scanRssi);

                      return ListTile(
                        leading: const Icon(
                          Icons.bluetooth,
                          color: Colors.white70,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '${device.remoteId.str}\nRSSI: $scanRssi dBm • $quality • ${distance.toStringAsFixed(1)} m',
                          maxLines: 2,
                          style: const TextStyle(color: Colors.white60),
                        ),
                        trailing: Text(
                          quality,
                          style: TextStyle(
                            color: quality == 'Strong'
                                ? const Color(0xFF4ADE80)
                                : quality == 'Moderate'
                                ? const Color(0xFFFACC15)
                                : const Color(0xFFEF4444),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => _selectDevice(result),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isScanning ? null : _startScan,
        tooltip: 'Scan Again',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  double _estimateDistance(int rssi) {
    const txPower = -59;
    const pathLoss = 2.0;
    return pow(10, (txPower - rssi) / (10 * pathLoss)).toDouble();
  }

  String _signalLabel(int rssi) {
    if (rssi > -60) return 'Strong';
    if (rssi > -75) return 'Moderate';
    if (rssi > -90) return 'Weak';
    return 'Out of range';
  }
}