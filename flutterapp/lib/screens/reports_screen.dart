import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';
import '../widgets/pairing_widget.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _datePreset = 'today'; // 'today', 'yesterday', 'week', 'custom'
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  bool _isDownloading = false;
  bool _isSendingEmail = false;
  String? _statusMessage;
  bool _isSuccess = false;

  String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  (String?, String?) _getDateRangeParams() {
    final now = DateTime.now();
    if (_datePreset == 'today') {
      final s = _formatDate(now);
      return (s, s);
    } else if (_datePreset == 'yesterday') {
      final y = _formatDate(now.subtract(const Duration(days: 1)));
      return (y, y);
    } else if (_datePreset == 'week') {
      final start = _formatDate(now.subtract(const Duration(days: 7)));
      final end = _formatDate(now);
      return (start, end);
    } else if (_datePreset == 'custom' && _customStartDate != null) {
      final s = _formatDate(_customStartDate!);
      final e = _customEndDate != null ? _formatDate(_customEndDate!) : s;
      return (s, e);
    }
    final s = _formatDate(now);
    return (s, s);
  }

  String _getDateRangeLabel() {
    if (_datePreset == 'today') return 'Today (IST)';
    if (_datePreset == 'yesterday') return 'Yesterday (IST)';
    if (_datePreset == 'week') return 'Past 7 Days (IST)';
    if (_datePreset == 'custom' && _customStartDate != null) {
      return '${_formatDate(_customStartDate!)} → ${_formatDate(_customEndDate ?? _customStartDate!)}';
    }
    return 'Today (IST)';
  }

  // ── ACTION 1: Download CSV Now ──────────────────────────────────────────────
  Future<void> _handleDownloadNow(KitchenStore store) async {
    final (start, end) = _getDateRangeParams();
    final deviceId = store.activeDeviceId ?? 'appliance';

    setState(() {
      _isDownloading = true;
      _statusMessage = null;
    });

    try {
      final csvContent = await store.downloadReportCsv(
        startDate: start,
        endDate: end,
      );

      final dateTag = start == end ? (start ?? 'report') : '${start}_to_$end';
      final fileName = 'KitchenOS_Report_${deviceId}_$dateTag.csv';

      // Save to phone's public Downloads directory if available, or App Documents
      Directory? targetDir;
      if (Platform.isAndroid) {
        final standardDownloads = Directory('/storage/emulated/0/Download');
        if (await standardDownloads.exists()) {
          targetDir = standardDownloads;
        } else {
          targetDir = await getExternalStorageDirectory();
        }
      } else {
        targetDir = await getApplicationDocumentsDirectory();
      }

      final file = File('${targetDir!.path}/$fileName');
      await file.writeAsString(csvContent);

      final msg = 'CSV downloaded successfully!\nSaved to: ${file.path}';

      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isSuccess = true;
          _statusMessage = msg;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.download_done_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(msg)),
              ],
            ),
            backgroundColor: kFigmaSage,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isSuccess = false;
          _statusMessage = 'Failed to download report: $e';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // ── ACTION 2: Send CSV to User Email ───────────────────────────────────────
  Future<void> _handleSendEmailNow(KitchenStore store) async {
    final userEmail = store.userSettings.emailReportRecipient ?? store.auth.userInfo()['email'] ?? '';
    if (userEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No email address associated with this account.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final (start, end) = _getDateRangeParams();

    setState(() {
      _isSendingEmail = true;
      _statusMessage = null;
    });

    try {
      final res = await store.sendDeviceReportNow(
        recipientEmail: userEmail,
        startDate: start,
        endDate: end,
      );

      final fileName = res['fileName'] ?? 'KitchenOS_Report';
      final msg = 'Audit report ($fileName) sent to $userEmail via Amazon SES!';

      if (mounted) {
        setState(() {
          _isSendingEmail = false;
          _isSuccess = true;
          _statusMessage = msg;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(msg)),
              ],
            ),
            backgroundColor: kFigmaSage,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSendingEmail = false;
          _isSuccess = false;
          _statusMessage = 'Failed to email report: $e';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send report: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _handleToggleDailySchedule(KitchenStore store, bool enabled) async {
    await store.updateSettings(
      emailReportsEnabled: enabled,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Automated daily report enabled (dispatched at Midnight / 12:00 AM IST).'
                : 'Automated daily report paused.',
          ),
          backgroundColor: enabled ? kFigmaSage : kFigmaCharcoalSoft,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. Paired Appliance Verification: User can ONLY see/download reports for paired device
    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty || store.activeDeviceId == null) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Appliance Reports',
              style: GoogleFonts.fraunces(fontWeight: FontWeight.w700),
            ),
          ),
          body: const NotPairedWidget(),
        );
      }
    } else if (store.devicesAsync case AsyncError()) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Appliance Reports',
            style: GoogleFonts.fraunces(fontWeight: FontWeight.w700),
          ),
        ),
        body: const NotPairedWidget(),
      );
    }

    final activeDev = store.activeDevice;
    final deviceId = store.activeDeviceId ?? 'Unknown Device';
    final deviceName = activeDev?.name.isNotEmpty == true ? activeDev!.name : deviceId;
    final userEmail = store.userSettings.emailReportRecipient ?? store.auth.userInfo()['email'] ?? 'Your account email';

    // Email reports default to ON (true)
    final emailReportsEnabled = store.userSettings.emailReportsEnabled;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Appliance Reports',
          style: GoogleFonts.fraunces(
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Paired Appliance Context Card ──────────────────────────────
            FigmaCard(
              padding: EdgeInsets.all(16.r),
              color: isDark ? kFigmaDarkCard : Colors.white,
              child: Row(
                children: [
                  Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      color: kFigmaSage.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(Icons.kitchen_rounded, color: kFigmaSage, size: 24.sp),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Paired Appliance',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).textTheme.bodySmall?.color,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const Spacer(),
                            FigmaBadge(
                              label: activeDev?.isOnline == true ? 'Online' : 'Paired',
                              color: activeDev?.isOnline == true ? kFigmaSage : kFigmaTerracotta,
                              filled: false,
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          deviceName,
                          style: GoogleFonts.workSans(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).textTheme.titleLarge?.color,
                          ),
                        ),
                        Text(
                          'ID: $deviceId',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11.sp,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            // ── Select Date / Day Range ────────────────────────────────────
            Text(
              '1. SELECT DATE / DAY RANGE',
              style: GoogleFonts.workSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                FigmaFilterChip(
                  label: 'Today',
                  isActive: _datePreset == 'today',
                  onTap: () => setState(() => _datePreset = 'today'),
                ),
                FigmaFilterChip(
                  label: 'Yesterday',
                  isActive: _datePreset == 'yesterday',
                  onTap: () => setState(() => _datePreset = 'yesterday'),
                ),
                FigmaFilterChip(
                  label: 'Past 7 Days',
                  isActive: _datePreset == 'week',
                  onTap: () => setState(() => _datePreset = 'week'),
                ),
                FigmaFilterChip(
                  label: 'Custom Range',
                  isActive: _datePreset == 'custom',
                  onTap: () async {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2025),
                      lastDate: DateTime.now(),
                    );
                    if (range != null) {
                      setState(() {
                        _customStartDate = range.start;
                        _customEndDate = range.end;
                        _datePreset = 'custom';
                      });
                    }
                  },
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Row(
              children: [
                Icon(Icons.calendar_today_rounded, size: 12.sp, color: kFigmaSage),
                SizedBox(width: 6.w),
                Text(
                  'Range: ${_getDateRangeLabel()}',
                  style: TextStyle(fontSize: 12.sp, color: kFigmaSage, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // ── Action Buttons: Download Now & Email to Me ────────────────
            Text(
              '2. EXPORT & DOWNLOAD',
              style: GoogleFonts.workSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 10.h),

            // Button 1: Download CSV Directly (Download Now)
            FigmaPrimaryButton(
              text: 'Download CSV Directly',
              icon: Icons.download_rounded,
              isLoading: _isDownloading,
              onPressed: _isDownloading ? null : () => _handleDownloadNow(store),
            ),
            SizedBox(height: 10.h),

            // Button 2: Email Report to My Account (Delivers PDF + CSV)
            FigmaSecondaryButton(
              text: 'Email Report (PDF + CSV) to Me',
              icon: Icons.email_outlined,
              onPressed: _isSendingEmail ? null : () => _handleSendEmailNow(store),
            ),
            SizedBox(height: 16.h),

            // Status message card
            if (_statusMessage != null) ...[
              Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: _isSuccess
                      ? kFigmaSage.withValues(alpha: 0.12)
                      : Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: _isSuccess
                        ? kFigmaSage.withValues(alpha: 0.3)
                        : Colors.redAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _isSuccess ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
                      color: _isSuccess ? kFigmaSage : Colors.redAccent,
                      size: 18.sp,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: _isSuccess ? kFigmaSage : Colors.redAccent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
            ],

            // ── Automated Daily Email Switch (Default: ON) ────────────────
            Text(
              '3. AUTOMATED DAILY DISPATCH',
              style: GoogleFonts.workSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 8.h),
            FigmaCard(
              padding: EdgeInsets.all(16.r),
              color: isDark ? kFigmaDarkCard : Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38.r,
                        height: 38.r,
                        decoration: BoxDecoration(
                          color: kFigmaTerracotta.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(Icons.mark_email_read_rounded, color: kFigmaTerracotta, size: 20.sp),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Automated Daily Report',
                              style: GoogleFonts.fraunces(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).textTheme.titleLarge?.color,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'Emailed to $userEmail every night at Midnight (12:00 AM IST) covering the full 00:00 to 23:59 day.',
                              style: TextStyle(
                                fontSize: 12.sp,
                                height: 1.35,
                                color: Theme.of(context).textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      // The master switch (DEFAULT: ON)
                      FigmaToggle(
                        value: emailReportsEnabled,
                        onChanged: (val) {
                          _handleToggleDailySchedule(store, val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            Center(
              child: Text(
                'Spreadsheet formatted as RFC-4180 CSV with spice consumption, remaining stock, tare weights, and refills.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.sp, color: Theme.of(context).textTheme.bodySmall?.color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
