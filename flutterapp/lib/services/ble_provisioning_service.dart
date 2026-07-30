// lib/services/ble_provisioning_service.dart
// Extracted BLE logic — widget stays a thin view.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/ble_uuids.dart';
import '../models/provision_state.dart';

/// Emitted by [BleProvisioningService] whenever state changes.
class ProvisionEvent {
  final ProvisionState state;
  final String message;
  final String? deviceName;

  const ProvisionEvent({
    required this.state,
    required this.message,
    this.deviceName,
  });
}

class BleProvisioningService {
  final _controller = StreamController<ProvisionEvent>.broadcast();

  Stream<ProvisionEvent> get events => _controller.stream;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _ssidChar;
  BluetoothCharacteristic? _passChar;
  BluetoothCharacteristic? _statusChar;

  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<List<int>>? _statusSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<bool>? _isScanSub;

  ProvisionState _state = ProvisionState.idle;

  void _emit(ProvisionState state, String message, {String? deviceName}) {
    if (_controller.isClosed) return;
    _state = state;
    _controller.add(ProvisionEvent(
      state: state,
      message: message,
      deviceName: deviceName,
    ));
  }

  /// Start BLE scan for a KitchenOS device.
  Future<void> startScan() async {
    _emit(ProvisionState.scanning,
        'Hold the device button for 3 seconds, then wait…');

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 12),
    );

    _scanSub = FlutterBluePlus.scanResults.listen((results) async {
      for (final r in results) {
        final name = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : r.device.platformName;
        
        if (name.startsWith(BleUuids.devicePrefix)) {
          await FlutterBluePlus.stopScan();
          _device = r.device;
          _emit(ProvisionState.deviceFound, 'Found $name', deviceName: name);
          _connectToDevice();
          break;
        }
      }
    });

    _isScanSub = FlutterBluePlus.isScanning.listen((scanning) {
      if (!scanning && _state == ProvisionState.scanning) {
        _emit(ProvisionState.failed,
            'No device found. Make sure you held the button for 3 s.');
      }
    });
  }

  Future<void> _connectToDevice() async {
    if (_device == null) return;
    _emit(ProvisionState.connecting, 'Connecting…');

    try {
      // Clear any stale Android Bluetooth stack state before connecting
      // This specifically prevents the common Android Error 133 (GATT_ERROR)
      try {
        await _device!.disconnect();
      } catch (_) {}
      
      await _device!.connect(timeout: const Duration(seconds: 10));

      // Watch for unexpected disconnection
      _connSub = _device!.connectionState.listen((cs) {
        if (cs == BluetoothConnectionState.disconnected &&
            _state != ProvisionState.success) {
          _emit(ProvisionState.failed,
              'Device disconnected unexpectedly. Tap retry to reconnect.');
        }
      });

      final services = await _device!.discoverServices();
      final svc = services.firstWhere(
        (s) => s.uuid == BleUuids.service,
        orElse: () => throw Exception('Provisioning service not found'),
      );

      for (final c in svc.characteristics) {
        if (c.uuid == BleUuids.ssidChar) _ssidChar = c;
        if (c.uuid == BleUuids.passChar) _passChar = c;
        if (c.uuid == BleUuids.statusChar) _statusChar = c;
      }

      if (_ssidChar == null || _passChar == null || _statusChar == null) {
        throw Exception('Required characteristics missing — UUID mismatch?');
      }

      // Subscribe to status notifications BEFORE writing credentials
      await _statusChar!.setNotifyValue(true);
      _statusSub =
          _statusChar!.onValueReceived.listen(_onStatusNotification);

      _emit(ProvisionState.readyForCredentials,
          'Connected. Enter Wi-Fi details below.');
    } catch (e) {
      _emit(ProvisionState.failed, 'Connection failed: $e');
    }
  }

  void _onStatusNotification(List<int> value) {
    final msg = utf8.decode(value);
    if (msg == 'CONNECTING') {
      _emit(ProvisionState.waitingForResult,
          'Device is testing the new Wi-Fi credentials…');
    } else if (msg == 'SUCCESS') {
      _emit(ProvisionState.success,
          'Wi-Fi updated! Device is restarting and will reconnect shortly.');
    } else if (msg.startsWith('FAILED')) {
      _emit(ProvisionState.failed,
          'Could not connect with those credentials ($msg).\n'
          'Device reverted to its previous Wi-Fi. You can retry.');
    }
  }

  /// Send SSID first, then password (password write triggers connect on device).
  Future<void> sendCredentials(String ssid, String password) async {
    if (_ssidChar == null || _passChar == null) return;

    _emit(ProvisionState.sending, 'Sending credentials to device…');
    try {
      await _ssidChar!.write(utf8.encode(ssid), withoutResponse: false);
      await _passChar!.write(utf8.encode(password), withoutResponse: false);
    } catch (e) {
      _emit(ProvisionState.failed, 'Failed to send credentials: $e');
    }
  }

  /// Reset to idle so the user can scan again.
  Future<void> reset() async {
    await _cleanup();
    _emit(ProvisionState.idle, '');
  }

  Future<void> _cleanup() async {
    await FlutterBluePlus.stopScan();
    _scanSub?.cancel();
    _isScanSub?.cancel();
    _statusSub?.cancel();
    _connSub?.cancel();
    _scanSub = null;
    _isScanSub = null;
    _statusSub = null;
    _connSub = null;
    if (_device != null) {
      try {
        await _device!.disconnect();
      } catch (_) {}
      _device = null;
    }
    _ssidChar = null;
    _passChar = null;
    _statusChar = null;
  }

  Future<void> dispose() async {
    await _cleanup();
    await _controller.close();
  }
}
