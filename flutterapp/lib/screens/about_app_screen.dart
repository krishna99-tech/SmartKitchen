import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../core/theme/colors.dart';

/// DEDICATED ABOUT & APPLICATION INFO SCREEN
/// Centralized location to edit or update company details, release notes, hardware specs, and support channels.
class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({super.key});

  // ── 1. EDITABLE BRAND & APP CONSTANTS ─────────────────────────────────────
  static const String appName = 'KitchenOS';
  static const String appVersion = 'v2.4.0 (Build 108)';
  static const String appTagline = 'Intelligent Smart-Pantry & Hardware Scale Ecosystem';
  static const String companyName = 'PadmiSmartVentures.Pvt.Ltd';
  static const String companyTagline = 'Pioneering Intelligent Hardware & IoT Pantry Systems';
  static const String companyWebsite = 'https://padmismart.com';
  static const String supportEmail = 'support@padmismart.com';
  static const String supportPhone = '+91 (040) 8899-7700';
  static const String companyAddress = 'Padmi Innovation Park, Tech Hub Zone, Hyderabad, TS, India';
  static const String copyrightNotice = '© 2026 PadmiSmartVentures.Pvt.Ltd. All rights reserved.';

  static const String appDescription = 
      'KitchenOS seamlessly pairs with your Smart Kitchen scale hardware modules to deliver '
      'real-time weight tracking, automatic weekly intake limits, smart restock warnings, '
      'and precision Bluetooth scale calibration.';

  static const String companyMission = 
      'PadmiSmartVentures is dedicated to transforming everyday kitchens with IoT innovation, '
      'promoting balanced family nutrition, reducing ingredient wastage, and automating smart pantry management.';

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  int? _expandedFaqIndex;
  bool _showChangelog = false;

  // ── EDITABLE RELEASE NOTES ────────────────────────────────────────────────
  final List<Map<String, String>> _releaseNotes = [
    {
      'version': 'v2.4.0 (Current)',
      'date': 'Sept 2026',
      'highlight': 'Multi-scale load cell mesh sync over BLE 5.0, WHO intake target alerts, and glassmorphic UI overhaul.'
    },
    {
      'version': 'v2.3.1',
      'date': 'Aug 2026',
      'highlight': 'Added container tare calibration wizard and automated restock threshold notifications.'
    },
    {
      'version': 'v2.2.0',
      'date': 'July 2026',
      'highlight': 'Health Tab integration for daily sugar, salt, and oil intake analysis.'
    },
  ];

  // ── EDITABLE CERTIFICATIONS ───────────────────────────────────────────────
  final List<Map<String, dynamic>> _certifications = [
    {'title': 'FSSAI Grade', 'sub': 'Food Contact Safe', 'icon': Icons.verified_user_rounded, 'color': kFigmaSage},
    {'title': 'ISO 9001:2025', 'sub': 'Certified Quality', 'icon': Icons.workspace_premium_rounded, 'color': kFigmaGold},
    {'title': 'BLE 5.0 Mesh', 'sub': 'FCC Approved IoT', 'icon': Icons.bluetooth_connected_rounded, 'color': kAppleBlue},
    {'title': 'E2E Encryption', 'sub': 'AES-256 Secured', 'icon': Icons.lock_rounded, 'color': kFigmaTerracotta},
  ];

  // ── EDITABLE FAQS ─────────────────────────────────────────────────────────
  final List<Map<String, String>> _faqs = [
    {
      'q': 'How does real-time weight tracking work?',
      'a': 'Smart Kitchen containers rest on high-precision load-cell strain gauges that continuously log weight changes and sync data over BLE/Wi-Fi to KitchenOS.'
    },
    {
      'q': 'How are weekly health limits calculated?',
      'a': 'Weekly intake limits are set based on household size and WHO health standards (such as recommended daily sugar, salt, and caffeine limits).'
    },
    {
      'q': 'How do I tare or calibrate a container scale?',
      'a': 'Navigate to Profile > System & Control Center > Tare / Calibration to zero out container weights or run load-cell calibration steps.'
    },
    {
      'q': 'Is my pantry data private and secure?',
      'a': 'Yes. All hardware readings are encrypted end-to-end between your KitchenOS NodeA module and your local app.'
    },
    {
      'q': 'Can multiple family members connect to the scale?',
      'a': 'Yes, KitchenOS supports household multi-user sync through cloud account binding.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: UnconstrainedBox(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkCard : kFigmaCream2,
                shape: BoxShape.circle,
                border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
              ),
              child: Icon(Icons.arrow_back_rounded, size: 20.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
            ),
          ),
        ),
        title: Text(
          'About ${AboutAppScreen.appName}',
          style: GoogleFonts.fraunces(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 40.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: 10.h),

            // 1. Hero Brand Header
            Container(
              width: 84.w,
              height: 84.w,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kFigmaTerracotta, Color(0xFFE26D5C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: kFigmaTerracotta.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: Icon(Icons.kitchen_rounded, size: 42.sp, color: kFigmaWhite),
              ),
            ),
            SizedBox(height: 16.h),

            Text(
              AboutAppScreen.appName,
              style: GoogleFonts.fraunces(
                fontSize: 30.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.8,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              AboutAppScreen.appTagline,
              textAlign: TextAlign.center,
              style: GoogleFonts.workSans(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
              ),
            ),
            SizedBox(height: 12.h),

            // Version Pill & Changelog Toggle
            GestureDetector(
              onTap: () => setState(() => _showChangelog = !_showChangelog),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: kFigmaTerracotta.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AboutAppScreen.appVersion,
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        color: kFigmaTerracotta,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Icon(
                      _showChangelog ? Icons.unfold_less_rounded : Icons.unfold_more_rounded,
                      size: 14.sp,
                      color: kFigmaTerracotta,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // Optional Release Notes Accordion
            if (_showChangelog) ...[
              _buildSectionCard(
                isDark: isDark,
                title: 'Release Notes & What\'s New',
                icon: Icons.history_edu_rounded,
                iconColor: kFigmaTerracotta,
                child: Column(
                  children: _releaseNotes.map((note) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: kFigmaTerracotta.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              note['version']!,
                              style: GoogleFonts.workSans(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w800,
                                color: kFigmaTerracotta,
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              note['highlight']!,
                              style: GoogleFonts.workSans(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w500,
                                color: isDark ? kFigmaWhite.withValues(alpha: 0.8) : kFigmaCharcoal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 20.h),
            ],

            // 2. Application Overview Card
            _buildSectionCard(
              isDark: isDark,
              title: 'Application Overview',
              icon: Icons.auto_awesome_rounded,
              iconColor: kFigmaTerracotta,
              child: Text(
                AboutAppScreen.appDescription,
                style: GoogleFonts.workSans(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? kFigmaWhite.withValues(alpha: 0.85) : kFigmaCharcoal,
                  height: 1.5,
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // 3. Core Features Grid (4 Micro Tiles)
            Row(
              children: [
                Expanded(
                  child: _buildFeatureTile(
                    icon: Icons.scale_rounded,
                    color: kFigmaTerracotta,
                    title: 'Precision Scales',
                    subtitle: 'Load-cell weight tracking',
                    isDark: isDark,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildFeatureTile(
                    icon: Icons.health_and_safety_rounded,
                    color: kFigmaSage,
                    title: 'Health Targets',
                    subtitle: 'WHO intake guidelines',
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: _buildFeatureTile(
                    icon: Icons.bluetooth_searching_rounded,
                    color: kAppleBlue,
                    title: 'BLE & Cloud Sync',
                    subtitle: 'Zero-touch wireless link',
                    isDark: isDark,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildFeatureTile(
                    icon: Icons.notifications_active_rounded,
                    color: kFigmaGold,
                    title: 'Restock Warnings',
                    subtitle: 'Proactive 20% alert trigger',
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // 4. Company Mission & Vision
            _buildSectionCard(
              isDark: isDark,
              title: 'Company Mission & Vision',
              icon: Icons.business_center_rounded,
              iconColor: kFigmaSage,
              child: Text(
                AboutAppScreen.companyMission,
                style: GoogleFonts.workSans(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? kFigmaWhite.withValues(alpha: 0.85) : kFigmaCharcoal,
                  height: 1.5,
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // 5. Hardware & Company Specifications
            _buildSectionCard(
              isDark: isDark,
              title: 'Company & Technical Specifications',
              icon: Icons.settings_input_component_rounded,
              iconColor: kAppleBlue,
              child: Column(
                children: [
                  _buildSpecRow('Developer / Owner', AboutAppScreen.companyName, Icons.bolt_rounded, kFigmaSage, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Official Website', AboutAppScreen.companyWebsite, Icons.language_rounded, kAppleBlue, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Support Email', AboutAppScreen.supportEmail, Icons.email_outlined, kFigmaGold, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Support Hotline', AboutAppScreen.supportPhone, Icons.phone_in_talk_rounded, kFigmaTerracotta, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Headquarters', AboutAppScreen.companyAddress, Icons.location_on_rounded, kFigmaSage, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Hardware Module', 'KitchenOS NodeA Load-Cell Scale (BLE 5.0)', Icons.sensors_rounded, kFigmaTerracotta, isDark),
                  SizedBox(height: 12.h),
                  _buildSpecRow('Cloud Backend', 'AWS IoT Core & Serverless Lambda Engine', Icons.cloud_done_rounded, kAppleBlue, isDark),
                ],
              ),
            ),
            SizedBox(height: 20.h),

            // 6. Certifications & Compliance Grid
            _buildSectionCard(
              isDark: isDark,
              title: 'Certifications & Quality Standards',
              icon: Icons.verified_rounded,
              iconColor: kFigmaGold,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _certifications.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.3,
                  crossAxisSpacing: 10.w,
                  mainAxisSpacing: 10.h,
                ),
                itemBuilder: (context, idx) {
                  final cert = _certifications[idx];
                  return Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaDarkBg : kFigmaWhite,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    ),
                    child: Row(
                      children: [
                        Icon(cert['icon'] as IconData, size: 20.sp, color: cert['color'] as Color),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                cert['title'] as String,
                                style: GoogleFonts.workSans(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                ),
                              ),
                              Text(
                                cert['sub'] as String,
                                style: GoogleFonts.workSans(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 20.h),

            // 7. Interactive FAQ Accordion
            _buildSectionCard(
              isDark: isDark,
              title: 'Frequently Asked Questions',
              icon: Icons.quiz_rounded,
              iconColor: kFigmaTerracotta,
              child: Column(
                children: List.generate(_faqs.length, (index) {
                  final isExpanded = _expandedFaqIndex == index;
                  final faq = _faqs[index];
                  return Column(
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _expandedFaqIndex = isExpanded ? null : index;
                          });
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  faq['q']!,
                                  style: GoogleFonts.workSans(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                  ),
                                ),
                              ),
                              Icon(
                                isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                size: 20.sp,
                                color: kFigmaTerracotta,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isExpanded)
                        Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: Text(
                            faq['a']!,
                            style: GoogleFonts.workSans(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                              color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                              height: 1.4,
                            ),
                          ),
                        ),
                      if (index < _faqs.length - 1)
                        Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                    ],
                  );
                }),
              ),
            ),
            SizedBox(height: 20.h),

            // 8. Support & Interactive Actions Hub
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Checking for KitchenOS software updates...')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kFigmaTerracotta,
                      foregroundColor: kFigmaWhite,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      elevation: 0,
                    ),
                    icon: Icon(Icons.system_update_rounded, size: 16.sp),
                    label: Text(
                      'Check Updates',
                      style: GoogleFonts.workSans(fontSize: 12.sp, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Contacting Support Desk...')),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: isDark ? kFigmaDarkLine : kFigmaLine),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    icon: Icon(Icons.support_agent_rounded, size: 16.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                    label: Text(
                      'Support Desk',
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 28.h),

            // 10. Powered By Footer Badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: kFigmaTerracotta.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.kitchen_rounded, size: 15.sp, color: kFigmaTerracotta),
                  SizedBox(width: 8.w),
                  Text(
                    'Powered by ${AboutAppScreen.companyName}',
                    style: GoogleFonts.workSans(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: kFigmaTerracotta,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              AboutAppScreen.copyrightNotice,
              style: GoogleFonts.workSans(
                fontSize: 10.sp,
                fontWeight: FontWeight.w500,
                color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required bool isDark,
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaCream2,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18.sp, color: iconColor),
              SizedBox(width: 8.w),
              Text(
                title,
                style: GoogleFonts.workSans(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          child,
        ],
      ),
    );
  }

  Widget _buildFeatureTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaCream2,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18.sp, color: color),
          ),
          SizedBox(height: 10.h),
          Text(
            title,
            style: GoogleFonts.workSans(
              fontSize: 12.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            subtitle,
            style: GoogleFonts.workSans(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecRow(String label, String value, IconData icon, Color color, bool isDark) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 16.sp, color: color),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.workSans(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.workSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
