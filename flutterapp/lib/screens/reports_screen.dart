import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
  final TextEditingController _emailController = TextEditingController();
  String _datePreset = 'today'; // 'today', 'yesterday', 'week', 'custom'
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  bool _isSending = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<KitchenStore>();
    final initialEmail = store.userSettings.emailReportRecipient ?? store.auth.userInfo()['email'] ?? '';
    _emailController.text = initialEmail;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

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

  Future<void> _handleSendNow(KitchenStore store) async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid recipient email address.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final (start, end) = _getDateRangeParams();

    setState(() {
      _isSending = true;
      _statusMessage = null;
    });

    try {
      final res = await store.sendDeviceReportNow(
        recipientEmail: email,
        startDate: start,
        endDate: end,
      );

      final fileName = res['fileName'] ?? 'KitchenOS_Report.csv';
      final msg = 'CSV report ($fileName) sent successfully to $email via Amazon SES (us-east-1)!';

      if (mounted) {
        setState(() {
          _isSending = false;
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
          _isSending = false;
          _isSuccess = false;
          _statusMessage = 'Failed to send report: $e';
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

  Future<void> _handleSaveDailySchedule(KitchenStore store, bool enabled) async {
    final email = _emailController.text.trim();
    await store.updateSettings(
      emailReportsEnabled: enabled,
      emailReportRecipient: email.isNotEmpty ? email : null,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Automated daily report enabled for this appliance (10:00 PM IST).'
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

    // 1. Paired Appliance Verification: User can ONLY see/generate reports for paired device
    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty || store.activeDeviceId == null) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Automated Reports',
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
            'Automated Reports',
            style: GoogleFonts.fraunces(fontWeight: FontWeight.w700),
          ),
        ),
        body: const NotPairedWidget(),
      );
    }

    final activeDev = store.activeDevice;
    final deviceId = store.activeDeviceId ?? 'Unknown Device';
    final deviceName = activeDev?.name.isNotEmpty == true ? activeDev!.name : deviceId;

    // Email reports default to ON (true)
    final emailReportsEnabled = store.userSettings.emailReportsEnabled;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Automated Reports',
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

            // ── Automated Daily Email Switch (Default: ON) ────────────────
            FigmaCard(
              padding: EdgeInsets.all(18.r),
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
                              'Daily Email Reports',
                              style: GoogleFonts.fraunces(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).textTheme.titleLarge?.color,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'Automatically email a .csv spreadsheet with all consumption, refills, and tares every night at 10:00 PM IST.',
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
                      // The master button to enable email reports (DEFAULT: ON)
                      FigmaToggle(
                        value: emailReportsEnabled,
                        onChanged: (val) {
                          _handleSaveDailySchedule(store, val);
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cloud_done_rounded, size: 14.sp, color: kFigmaSage),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'Amazon SES Production Region: us-east-1 (Attached CSV)',
                            style: GoogleFonts.workSans(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),

            // ── Recipient Email Configuration ──────────────────────────────
            Text(
              'RECIPIENT EMAIL ADDRESS',
              style: GoogleFonts.workSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 8.h),
            FigmaCard(
              padding: EdgeInsets.all(14.r),
              color: isDark ? kFigmaDarkCard : Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: GoogleFonts.workSans(fontSize: 14.sp),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.email_outlined, size: 18.sp, color: kFigmaCharcoalSoft),
                      hintText: 'e.g. electrogadgedc@gmail.com',
                      hintStyle: TextStyle(fontSize: 13.sp, color: Colors.grey.shade400),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r),
                        borderSide: const BorderSide(color: kFigmaTerracotta, width: 1.5),
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          final userEmail = store.auth.userInfo()['email'];
                          if (userEmail != null && userEmail.isNotEmpty) {
                            _emailController.text = userEmail;
                          }
                        },
                        icon: Icon(Icons.person_outline_rounded, size: 14.sp, color: kFigmaTerracotta),
                        label: Text(
                          'Use Account Email',
                          style: TextStyle(fontSize: 11.sp, color: kFigmaTerracotta, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          _handleSaveDailySchedule(store, emailReportsEnabled);
                        },
                        icon: Icon(Icons.save_outlined, size: 14.sp, color: kFigmaSage),
                        label: Text(
                          'Save Address',
                          style: TextStyle(fontSize: 11.sp, color: kFigmaSage, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),

            // ── Date Range Presets ─────────────────────────────────────────
            Text(
              'REPORT DATE WINDOW',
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
            if (_datePreset == 'custom' && _customStartDate != null) ...[
              SizedBox(height: 8.h),
              Text(
                'Selected: ${_formatDate(_customStartDate!)} → ${_formatDate(_customEndDate ?? _customStartDate!)} (IST)',
                style: TextStyle(fontSize: 12.sp, color: kFigmaSage, fontWeight: FontWeight.w600),
              ),
            ],
            SizedBox(height: 24.h),

            // ── Send CSV Now Button ────────────────────────────────────────
            FigmaPrimaryButton(
              text: 'Send CSV Report Now',
              icon: Icons.send_rounded,
              isLoading: _isSending,
              onPressed: _isSending ? null : () => _handleSendNow(store),
            ),
            SizedBox(height: 12.h),

            // Status message feedback card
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
              SizedBox(height: 12.h),
            ],

            Center(
              child: Text(
                'Spreadsheet formatted as RFC-4180 CSV with spice consumption, tare weights, and container refills.',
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

