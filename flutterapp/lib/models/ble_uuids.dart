// lib/models/ble_uuids.dart
// UUIDs MUST match ble_wifi_provisioning.ino exactly.
// Source of truth: esp32codes/KitchenOS_main/ble_wifi_provisioning.ino
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleUuids {
  static final service    = Guid('0901e7ea-9330-487e-aa7e-bbc3b407d1c2');
  static final ssidChar   = Guid('4528b976-7bac-4923-88a9-9ba4da86a6bf');
  static final passChar   = Guid('f48e84c7-5bd1-4b65-af0d-db2c037917bc');
  static final statusChar = Guid('89a3cb5f-2fb1-41b6-aa44-f0b7cad3bdb0');

  /// BLE advertisement name prefix used by firmware
  static const String devicePrefix = 'KitchenOS-';
}
