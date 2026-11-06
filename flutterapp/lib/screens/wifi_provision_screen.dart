// lib/screens/wifi_provision_screen.dart
// KitchenOS — BLE Wi-Fi Provisioning Screen (polished UI)
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/provision_state.dart';
import '../services/ble_provisioning_service.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/status_card.dart';

class WifiProvisionScreen extends StatefulWidget {
  const WifiProvisionScreen({super.key});

  @override
  State<WifiProvisionScreen> createState() => _WifiProvisionScreenState();
}

class _WifiProvisionScreenState extends State<WifiProvisionScreen>
    with SingleTickerProviderStateMixin {
  final _service = BleProvisioningService();
  final _ssidCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _ssidFocus = FocusNode();

  ProvisionState _state = ProvisionState.idle;
  String _message = '';
  String? _deviceName;
  bool _obscurePass = true;
  StreamSubscription<ProvisionEvent>? _eventSub;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _eventSub = _service.events.listen((event) {
      if (mounted) {
        setState(() {
          _state = event.state;
          _message = event.message;
          _deviceName = event.deviceName ?? _deviceName;
        });
        if (event.state == ProvisionState.readyForCredentials) {
          Future.delayed(
              const Duration(milliseconds: 300), _ssidFocus.requestFocus);
        }
        if (!event.state.isWorking) _pulseCtrl.stop();
        if (event.state.isWorking) _pulseCtrl.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    _service.dispose();
    _ssidCtrl.dispose();
    _passCtrl.dispose();
    _ssidFocus.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestPermissionsAndScan() async {
    // On Android 12+ (API 31+), only BLUETOOTH_SCAN and BLUETOOTH_CONNECT are
    // needed. Permission.bluetooth maps to the legacy BLUETOOTH permission which
    // is not declared for API 31+ (causes "missing in manifest" warning).
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final denied = statuses.values.any((s) =>
        s == PermissionStatus.denied ||
        s == PermissionStatus.permanentlyDenied);

    if (denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Bluetooth & location permissions are required.'),
            action: const SnackBarAction(
                label: 'Settings', onPressed: openAppSettings),
            backgroundColor: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkCard : kFigmaWhite),
          ),
        );
      }
      return;
    }

    // Check Bluetooth adapter state — prompt to turn on if off
    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      // Shows the Android system dialog "Turn on Bluetooth?"
      if (mounted) {
        final shouldEnable = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkCard : kFigmaWhite),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Bluetooth is off',
                style: GoogleFonts.workSans(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal))),
            content: Text(
                'Bluetooth is required to scan for your KitchenOS device. Turn it on?',
                style: GoogleFonts.workSans(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: GoogleFonts.workSans(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Turn On',
                    style: GoogleFonts.workSans(color: kFigmaTerracotta)),
              ),
            ],
          ),
        );

        if (shouldEnable == true) {
          await FlutterBluePlus.turnOn(); // triggers Android system dialog
          // Wait for adapter to come on (up to 8 s)
          await FlutterBluePlus.adapterState
              .where((s) => s == BluetoothAdapterState.on)
              .first
              .timeout(const Duration(seconds: 8),
                  onTimeout: () => BluetoothAdapterState.off);
        } else {
          return; // user cancelled
        }
      }

      // Re-check after the enable attempt
      final newState = await FlutterBluePlus.adapterState.first;
      if (newState != BluetoothAdapterState.on) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bluetooth is still off. Please enable it manually.'),
              backgroundColor: kFigmaDanger,
            ),
          );
        }
        return;
      }
    }

    await _service.startScan();
  }

  Future<void> _sendCredentials() async {
    final ssid = _ssidCtrl.text.trim();
    final pass = _passCtrl.text;
    if (ssid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wi-Fi network name (SSID) cannot be empty.'),
          backgroundColor: kFigmaDanger,
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await _service.sendCredentials(ssid, pass);
  }

  Future<void> _reset() async {
    _ssidCtrl.clear();
    _passCtrl.clear();
    setState(() {
      _deviceName = null;
    });
    await _service.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 28),
              _buildStepIndicator(),
              const SizedBox(height: 28),
              // Status card
              if (_state != ProvisionState.idle)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: StatusCard(
                    state: _state,
                    message: _message,
                    deviceName: _deviceName,
                  ),
                ),
              // Main action area
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.06),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _buildBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      leading: _state != ProvisionState.idle &&
              _state != ProvisionState.success &&
              !_state.isWorking
          ? IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Start over',
              onPressed: _reset,
            )
          : null,
      title: const Text('Wi-Fi Setup'),
      actions: [
        if (_state == ProvisionState.success)
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Done'),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kFigmaTerracotta, kFigmaTerraDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.router_rounded, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 16),
        Text(
          'Connect Your\nKitchenOS Device',
          style: GoogleFonts.fraunces(fontSize: 28, fontWeight: FontWeight.w600, color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal), letterSpacing: -0.5),
        ),
        const SizedBox(height: 8),
        Text(
          'Set up Wi-Fi credentials for your smart scale via Bluetooth.',
          style: GoogleFonts.workSans(fontSize: 15, color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft)),
        ),
      ],
    );
  }

  Widget _buildStepIndicator() {
    final steps = [
      ('Scan', ProvisionState.scanning),
      ('Connect', ProvisionState.connecting),
      ('Configure', ProvisionState.readyForCredentials),
      ('Done', ProvisionState.success),
    ];

    int activeIdx = 0;
    if (_state == ProvisionState.scanning ||
        _state == ProvisionState.deviceFound) {
      activeIdx = 0;
    } else if (_state == ProvisionState.connecting) {
      activeIdx = 1;
    } else if (_state == ProvisionState.readyForCredentials ||
        _state == ProvisionState.sending ||
        _state == ProvisionState.waitingForResult) {
      activeIdx = 2;
    } else if (_state == ProvisionState.success) {
      activeIdx = 3;
    }

    return Row(
      children: steps.asMap().entries.map((entry) {
        final idx = entry.key;
        final (label, _) = entry.value;
        final isDone = activeIdx > idx;
        final isCurrent = activeIdx == idx && _state != ProvisionState.idle;
        final color = isDone
            ? kFigmaSage
            : isCurrent
                ? kFigmaTerracotta
                : (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft);

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isCurrent || isDone
                            ? color.withValues(alpha: 0.15)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color,
                          width: isCurrent ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: isDone
                            ? Icon(Icons.check, color: color, size: 14)
                            : Text(
                                '${idx + 1}',
                                style: GoogleFonts.workSans(
                                  color: color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: GoogleFonts.workSans(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (idx < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 1,
                    margin: const EdgeInsets.only(bottom: 20),
                    color: isDone ? kFigmaSage : (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine),
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBody() {
    if (_state == ProvisionState.idle || _state == ProvisionState.failed) {
      return _buildIdlePanel();
    }
    if (_state.isWorking &&
        _state != ProvisionState.readyForCredentials &&
        _state != ProvisionState.sending &&
        _state != ProvisionState.waitingForResult) {
      return _buildWorkingPanel();
    }
    if (_state == ProvisionState.readyForCredentials) {
      return _buildCredentialsPanel();
    }
    if (_state == ProvisionState.sending ||
        _state == ProvisionState.waitingForResult) {
      return _buildWaitingPanel();
    }
    if (_state == ProvisionState.success) {
      return _buildSuccessPanel();
    }
    return const SizedBox.shrink();
  }

  Widget _buildIdlePanel() {
    return Column(
      key: const ValueKey('idle'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildInstructionCard(),
        const SizedBox(height: 24),
        FigmaPrimaryButton(text: 'Hold device button, then start', onPressed: _requestPermissionsAndScan, icon: Icons.bluetooth_searching),
        if (_state == ProvisionState.failed) ...[
          const SizedBox(height: 12),
          FigmaSecondaryButton(text: 'Clear & reset', onPressed: _reset),
        ],
      ],
    );
  }

  Widget _buildInstructionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkCard : kFigmaWhite),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Before you start',
            style: GoogleFonts.workSans(
              color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal),
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          _instruction(
            '1',
            'Power on your KitchenOS scale device.',
            Icons.power_settings_new_rounded,
          ),
          const SizedBox(height: 12),
          _instruction(
            '2',
            'Hold the button on the device for 3 seconds until the LED blinks.',
            Icons.touch_app_rounded,
          ),
          const SizedBox(height: 12),
          _instruction(
            '3',
            'Tap the button below immediately after.',
            Icons.phone_android_rounded,
          ),
        ],
      ),
    );
  }

  Widget _instruction(String num, String text, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: kFigmaTerracotta.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              num,
              style: const TextStyle(
                color: kFigmaTerracotta,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                text,
                style: GoogleFonts.workSans(
                  color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWorkingPanel() {
    return Column(
      key: const ValueKey('working'),
      children: [
        const SizedBox(height: 32),
        ScaleTransition(
          scale: _pulseAnim,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kFigmaTerracotta.withValues(alpha: 0.12),
              border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.3)),
            ),
            child: const Center(
              child: SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  color: kFigmaTerracotta,
                  strokeWidth: 2.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Connecting to device...',
          style: GoogleFonts.workSans(
            color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildCredentialsPanel() {
    return Column(
      key: const ValueKey('credentials'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ssidCtrl,
          focusNode: _ssidFocus,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          style: GoogleFonts.workSans(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal)),
          decoration: InputDecoration(
            labelText: 'Wi-Fi Network Name (SSID)',
            prefixIcon: Icon(Icons.wifi, color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft), size: 20),
            filled: true,
            fillColor: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkElevated : kFigmaWhite),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passCtrl,
          obscureText: _obscurePass,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sendCredentials(),
          style: GoogleFonts.workSans(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal)),
          decoration: InputDecoration(
            labelText: 'Wi-Fi Password',
            prefixIcon:
                Icon(Icons.lock_outline, color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft), size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePass ? Icons.visibility_off : Icons.visibility,
                color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft),
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePass = !_obscurePass),
            ),
            filled: true,
            fillColor: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkElevated : kFigmaWhite),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: (Theme.of(context).brightness == Brightness.dark ? kFigmaDarkLine : kFigmaLine)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 24),
        FigmaPrimaryButton(text: 'Connect to Wi-Fi', onPressed: _sendCredentials, icon: Icons.send_rounded),
        const SizedBox(height: 12),
        FigmaSecondaryButton(text: 'Cancel', onPressed: _reset),
      ],
    );
  }

  Widget _buildWaitingPanel() {
    return Column(
      key: const ValueKey('waiting'),
      children: [
        const SizedBox(height: 32),
        ScaleTransition(
          scale: _pulseAnim,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kFigmaGold.withValues(alpha: 0.12),
              border:
                  Border.all(color: kFigmaGold.withValues(alpha: 0.3)),
            ),
            child: const Center(
              child: SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  color: kFigmaGold,
                  strokeWidth: 2.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Up to 15 seconds…',
          style: GoogleFonts.workSans(
            color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSuccessPanel() {
    final ssid = _ssidCtrl.text.trim();
    return Column(
      key: const ValueKey('success'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kFigmaSage.withValues(alpha: 0.12),
              border: Border.all(
                  color: kFigmaSage.withValues(alpha: 0.4), width: 2),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: kFigmaSage,
              size: 48,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Wi-Fi Connected!',
          textAlign: TextAlign.center,
          style: GoogleFonts.workSans(
            color: (Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal),
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 12),
        if (ssid.isNotEmpty) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: kFigmaSage.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kFigmaSage.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_rounded, color: kFigmaSage, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    ssid,
                    style: GoogleFonts.workSans(
                      color: kFigmaSage,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          'The device has verified the connection to this network\nand is ready for pairing and setup.',
          textAlign: TextAlign.center,
          style: GoogleFonts.workSans(
            color: (Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft),
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 32),
        FigmaPrimaryButton(text: 'Done', onPressed: () => Navigator.of(context).pop(true)),
      ],
    );
  }
}
