import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/ble_manager.dart';
import '../services/lock_controller.dart';
import 'locked_screen.dart';
import 'login_screen.dart';
import 'notes_list_screen.dart';
import 'pair_device_screen.dart';

/// Routes authenticated users to the correct screen based on auth and lock state.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _bleInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeBleIfNeeded();
  }

  Future<void> _initializeBleIfNeeded() async {
    final authService = context.read<AuthService>();
    if (authService.isLoggedIn && !_bleInitialized) {
      _bleInitialized = true;
      await context.read<BleManager>().initialize();
    } else if (!authService.isLoggedIn) {
      _bleInitialized = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final bleManager = context.watch<BleManager>();

    if (!authService.isLoggedIn) {
      return const LoginScreen();
    }

    if (!bleManager.initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return const _SecureNotesShell();
  }
}

/// Shell that switches between locked and unlocked note views.
class _SecureNotesShell extends StatelessWidget {
  const _SecureNotesShell();

  @override
  Widget build(BuildContext context) {
    final bleManager = context.watch<BleManager>();
    final lockController = context.watch<LockController>();

    // First-time users must pair a device before accessing notes.
    if (!bleManager.hasPairedDevice) {
      return const PairDeviceScreen();
    }

    // Auto-lock: show locked screen when device is out of range.
    if (lockController.isLocked) {
      return const LockedScreen();
    }

    return const NotesListScreen();
  }
}