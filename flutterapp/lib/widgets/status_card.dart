// lib/widgets/status_card.dart
import 'package:flutter/material.dart';
import '../core/theme/colors.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/provision_state.dart';

class StatusCard extends StatelessWidget {
  final ProvisionState state;
  final String message;
  final String? deviceName;

  const StatusCard({
    super.key,
    required this.state,
    required this.message,
    this.deviceName,
  });

  @override
  Widget build(BuildContext context) {
    if (state == ProvisionState.idle) return const SizedBox.shrink();

    final (icon, color, label) = _content(state);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Text(
                label,
                style: GoogleFonts.workSans(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              message,
              style: GoogleFonts.workSans(
                color: Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
          if (deviceName != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.bluetooth_connected,
                    color: kFigmaTerracotta, size: 16),
                const SizedBox(width: 6),
                Text(
                  deviceName!,
                  style: GoogleFonts.workSans(
                    color: kFigmaTerracotta,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  (IconData, Color, String) _content(ProvisionState s) {
    return switch (s) {
      ProvisionState.scanning =>
        (Icons.radar, kFigmaTerracotta, 'SCANNING'),
      ProvisionState.deviceFound =>
        (Icons.bluetooth_searching, kFigmaTerracotta, 'DEVICE FOUND'),
      ProvisionState.connecting =>
        (Icons.link, kFigmaGold, 'CONNECTING'),
      ProvisionState.readyForCredentials =>
        (Icons.wifi_lock, kFigmaSage, 'READY'),
      ProvisionState.sending =>
        (Icons.upload, kFigmaTerracotta, 'SENDING'),
      ProvisionState.waitingForResult =>
        (Icons.hourglass_top, kFigmaGold, 'TESTING CREDENTIALS'),
      ProvisionState.success =>
        (Icons.check_circle, kFigmaSage, 'SUCCESS'),
      ProvisionState.failed =>
        (Icons.error_outline, kFigmaDanger, 'FAILED'),
      ProvisionState.idle =>
        (Icons.info_outline, kFigmaCharcoalSoft, ''),
    };
  }
}
