import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../widgets/kitchen_widgets.dart';
import '../../widgets/figma_components.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../wifi_provision_screen.dart';
import '../premium_subscription_screen.dart';
import '../personal_info_screen.dart';
import '../calibration_screen.dart';
import '../device_setup_screen.dart';
import '../tare_sync_screen.dart';
import '../reports_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../about_app_screen.dart';
import '../feature_under_development_screen.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/pairing_widget.dart';

enum _ProfileSection { profile, hardware, account, preferences, support }

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  _ProfileSection _selectedSection = _ProfileSection.profile;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedSection.index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onSectionTapped(_ProfileSection section) {
    if (_selectedSection == section) return;
    setState(() => _selectedSection = section);
    _pageController.animateToPage(
      section.index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: _selectedSection == _ProfileSection.hardware
          ? FloatingActionButton(
              onPressed: () {
                if (store.activeDevice != null) {
                  _showDeviceSwitcher(context, store, isDark);
                } else {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const QrPairingSheet(),
                  );
                }
              },
              backgroundColor: kFigmaTerracotta,
              foregroundColor: kFigmaWhite,
              child: Icon(
                store.activeDevice != null ? Icons.kitchen_rounded : Icons.add_rounded,
                size: 24.sp,
              ),
            ).animate().fade(delay: 200.ms).slideY(begin: 0.2)
          : null,
      body: SafeArea(
        child: Column(
          children: [
            // Top persistent action bar (Logo/Title & Info/Sign Out)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Profile & System',
                    style: GoogleFonts.fraunces(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Theme Cycle icon button
                      IconButton(
                        icon: Icon(
                          store.themeMode == ThemeMode.system
                              ? Icons.settings_brightness_outlined
                              : store.themeMode == ThemeMode.dark
                                  ? Icons.dark_mode_outlined
                                  : Icons.light_mode_outlined,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          size: 22.sp,
                        ),
                        onPressed: store.cycleTheme,
                        tooltip: 'Cycle theme',
                      ),
                      SizedBox(width: 4.w),
                      // About / Info icon button
                      IconButton(
                        icon: Icon(
                          Icons.info_outline_rounded,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          size: 22.sp,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AboutAppScreen(),
                            ),
                          );
                        },
                        tooltip: 'About App',
                      ),
                      SizedBox(width: 4.w),
                      // Sign Out icon button
                      IconButton(
                        icon: Icon(
                          Icons.logout_rounded,
                          color: kFigmaDanger,
                          size: 22.sp,
                        ),
                        onPressed: () => _confirmSignOut(context, store),
                        tooltip: 'Sign Out',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // -- Compact Page Dot Bar --------------------------------
            Padding(
              padding: EdgeInsets.only(top: 4.h, bottom: 8.h),
              child: _buildPageDots(isDark),
            ),

            // Main swipeable content view
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (index) {
                  setState(() => _selectedSection = _ProfileSection.values[index]);
                },
                children: [
                  _buildProfileSection(store, isDark),
                  _buildHardwareSection(store, isDark),
                  _buildAccountSection(store, isDark),
                  _buildPreferencesSection(store, isDark),
                  _buildSupportSection(store, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildMicroTelemetryChip({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? kFigmaCream2 : kFigmaCharcoal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageDots(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_ProfileSection.values.length, (index) {
        final isSelected = _selectedSection.index == index;
        return GestureDetector(
          onTap: () => _onSectionTapped(_ProfileSection.values[index]),
          child: AnimatedContainer(
            duration: 250.ms,
            curve: Curves.easeOutCubic,
            margin: EdgeInsets.symmetric(horizontal: 3.5.w),
            width: isSelected ? 18.w : 6.w,
            height: 6.w,
            decoration: BoxDecoration(
              color: isSelected
                  ? kFigmaTerracotta
                  : (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(3.r),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProfileSection(KitchenStore store, bool isDark) {
    final name = store.displayName;
    final email = store.displayEmail;
    final initials = store.userInitials;

    return SingleChildScrollView(
      key: const ValueKey(_ProfileSection.profile),
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: 32.h),
          // -- Avatar with Camera Edit Overlay ------------------------
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: () => _editUserName(context, store, name),
                  child: Container(
                    width: 110.w,
                    height: 110.w,
                    decoration: const BoxDecoration(
                      color: kFigmaTerracotta,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: GoogleFonts.fraunces(
                          color: kFigmaWhite,
                          fontSize: 40.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                // Camera Badge / Action Overlay
                Positioned(
                  bottom: 2.h,
                  right: 2.w,
                  child: GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Avatar image upload is coming soon!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.all(7.w),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaDarkElevated : kFigmaWhite,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 15.sp,
                        color: kFigmaTerracotta,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),

          SizedBox(height: 20.h),

          // -- Name + Verified Icon + Edit ----------------------------
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                style: GoogleFonts.fraunces(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(width: 6.w),
              Icon(
                Icons.verified_rounded,
                size: 18.sp,
                color: kAppleBlue,
              ),
              SizedBox(width: 8.w),
              GestureDetector(
                onTap: () => _editUserName(context, store, name),
                child: Container(
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                    color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 13.sp,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  ),
                ),
              ),
            ],
          ).animate().fade(delay: 100.ms).slideY(begin: 0.2),

          SizedBox(height: 6.h),

          Text(
            email.isNotEmpty ? email : 'Member',
            style: GoogleFonts.workSans(
              fontSize: 14.sp,
              color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.8),
            ),
          ).animate().fade(delay: 150.ms).slideY(begin: 0.2),

          SizedBox(height: 12.h),

          // -- Tier Badges Row ----------------------------------------
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (store.auth.isAdmin)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: kFigmaTerracotta.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shield_rounded, size: 12.sp, color: kFigmaTerracotta),
                      SizedBox(width: 5.w),
                      Text(
                        'ADMIN',
                        style: GoogleFonts.inter(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: kFigmaTerracotta,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ).animate().fade(delay: 200.ms).scale()
              else if (store.auth.isPremium)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFDB931)]),
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.workspace_premium_rounded, size: 13.sp, color: kFigmaCharcoal),
                      SizedBox(width: 4.w),
                      Text(
                        'PRO MEMBER',
                        style: GoogleFonts.inter(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: kFigmaCharcoal,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ).animate().fade(delay: 200.ms).scale()
              else
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_rounded, size: 12.sp, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                      SizedBox(width: 5.w),
                      Text(
                        'STANDARD',
                        style: GoogleFonts.inter(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ).animate().fade(delay: 200.ms).scale(),

              SizedBox(width: 8.w),

              // Member Since Chip
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: kFigmaSage.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: kFigmaSage.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 11.sp, color: kFigmaSage),
                    SizedBox(width: 5.w),
                    Text(
                      store.memberSinceFormatted,
                      style: GoogleFonts.workSans(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: kFigmaSage,
                      ),
                    ),
                  ],
                ),
              ).animate().fade(delay: 220.ms).scale(),
            ],
          ),

          SizedBox(height: 28.h),

          // -- Quick-Stats Trio Card ----------------------------------
          Container(
            padding: EdgeInsets.symmetric(vertical: 18.h, horizontal: 14.w),
            decoration: BoxDecoration(
              color: isDark ? kFigmaDarkCard : kFigmaCream2,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
            ),
            child: Row(
              children: [
                // 1. Household size
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: kFigmaGold.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.family_restroom_rounded, size: 18.sp, color: kFigmaGold),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        '${store.userSettings.householdSize}',
                        style: GoogleFonts.fraunces(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Household',
                        style: GoogleFonts.workSans(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  height: 38.h,
                  width: 1.w,
                  color: isDark ? kFigmaDarkLine : kFigmaLine,
                ),

                // 2. Scale Hardware Status
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.kitchen_rounded,
                          size: 18.sp,
                          color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        store.activeDevice != null
                            ? (store.isHardwareOnline ? 'Online' : 'Offline')
                            : 'None',
                        style: GoogleFonts.fraunces(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: store.isHardwareOnline ? kFigmaSage : (store.activeDevice != null ? kFigmaDanger : (isDark ? kFigmaWhite : kFigmaCharcoal)),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Scale Link',
                        style: GoogleFonts.workSans(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  height: 38.h,
                  width: 1.w,
                  color: isDark ? kFigmaDarkLine : kFigmaLine,
                ),

                // 3. Security Status
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: kAppleBlue.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.shield_outlined, size: 18.sp, color: kAppleBlue),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Active',
                        style: GoogleFonts.fraunces(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: kAppleBlue,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        'Security',
                        style: GoogleFonts.workSans(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fade(delay: 260.ms).slideY(begin: 0.1),

          SizedBox(height: 40.h),
        ],
      ),
    );
  }

  Widget _buildHardwareSection(KitchenStore store, bool isDark) {
    return SingleChildScrollView(
      key: const ValueKey(_ProfileSection.hardware),
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hardware Ecosystem',
                style: GoogleFonts.fraunces(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      store.isHardwareOnline ? 'ONLINE' : 'OFFLINE',
                      style: GoogleFonts.workSans(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ).animate().fade(duration: 300.ms),
          SizedBox(height: 24.h),

          // -- Option A: Live Mesh Hub (Minimalist IoT Device Pod) ---
          InkWell(
            onTap: () {
              if (store.activeDevice != null) {
                _showDeviceSwitcher(context, store, isDark);
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const QrPairingSheet(),
                );
              }
            },
            borderRadius: BorderRadius.circular(18.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Left: Flat scale glyph in soft tinted pill with integrated pulse dot
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 48.w,
                            height: 48.w,
                            decoration: BoxDecoration(
                              color: kFigmaTerracotta.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.scale_rounded,
                                size: 24.sp,
                                color: kFigmaTerracotta,
                              ),
                            ),
                          ),
                          // Live status pulse dot
                          Positioned(
                            top: -2.h,
                            right: -2.w,
                            child: Container(
                              width: 10.w,
                              height: 10.w,
                              decoration: BoxDecoration(
                                color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? kFigmaDarkBg : kFigmaCream,
                                  width: 2.w,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: 14.w),
                      // Center: Bold Fraunces device name & Live subtitle
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.activeDevice != null
                                  ? store.activeDevice!.name
                                  : 'No Scale Connected',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.fraunces(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w700,
                                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              store.activeDevice != null
                                  ? '${store.isHardwareOnline ? "Connected" : "Offline"} ? ${store.activeDevice!.sensorCount}-Slot Mesh ? BLE 5.0'
                                  : 'Tap to pair a new Bluetooth scale module',
                              style: GoogleFonts.workSans(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                color: isDark ? kFigmaCream2.withValues(alpha: 0.75) : kFigmaCharcoalSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      // Right: Neat "Switch" chip in kAppleBlue with down arrow
                      if (store.activeDevice != null)
                        GestureDetector(
                          onTap: () => _showDeviceSwitcher(context, store, isDark),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                            decoration: BoxDecoration(
                              color: kAppleBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Switch',
                                  style: GoogleFonts.workSans(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: kAppleBlue,
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Icon(Icons.keyboard_arrow_down_rounded, size: 16.sp, color: kAppleBlue),
                              ],
                            ),
                          ),
                        )
                      else
                        Icon(Icons.chevron_right_rounded, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                    ],
                  ),
                  if (store.activeDevice != null) ...[
                    SizedBox(height: 12.h),
                    // Micro-Telemetry inline chips (clean & flat)
                    Row(
                      children: [
                        _buildMicroTelemetryChip(
                          icon: Icons.grid_view_rounded,
                          label: '${store.activeDevice!.sensorCount} Slots Active',
                          color: kFigmaGold,
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ).animate().fade(delay: 100.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
          // -- 2b. Configure Scales & Materials Row --------------------
          FigmaSettingsRow(
            icon: Icons.add_box_outlined,
            iconColor: kFigmaTerracotta,
            title: 'Configure Scales & Materials',
            subtitle: 'Add or edit active scale slots, capacities & limits',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: store.activeDevice != null
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DeviceSetupScreen(device: store.activeDevice!),
                      ),
                    );
                  }
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please pair a device first.')),
                    );
                  },
          ).animate().fade(delay: 150.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
          // -- 3. Slots Tare Sync Row ----------------------------------
          FigmaSettingsRow(
            icon: Icons.sync_rounded,
            iconColor: kAppleBlue,
            title: 'Multi-Slot Tare Sync',
            subtitle: 'Balance container slots & zero load cell offsets',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: store.activeDevice != null
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TareSyncScreen(device: store.activeDevice!),
                      ),
                    );
                  }
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please pair a device first.')),
                    );
                  },
          ).animate().fade(delay: 200.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 4. Calibration Wizard Row -------------------------------
          FigmaSettingsRow(
            icon: Icons.tune_rounded,
            iconColor: kFigmaGold,
            title: 'Sensor Calibration Wizard',
            subtitle: 'Calibrate load cell gain using test reference weight',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: store.activeDevice != null
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CalibrationScreen(device: store.activeDevice!),
                      ),
                    );
                  }
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please pair a device first.')),
                    );
                  },
          ).animate().fade(delay: 250.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 5. Pair New Module Row ----------------------------------
          FigmaSettingsRow(
            icon: Icons.qr_code_scanner_rounded,
            iconColor: kFigmaTerracotta,
            title: 'Pair New Scale Module',
            subtitle: 'Scan QR code or BLE discovery to link hardware',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const QrPairingSheet(),
              );
            },
          ).animate().fade(delay: 300.ms).slideY(begin: 0.1),

          if (store.activeDevice != null) ...[
            Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

            // -- 6. Unpair Device Row ----------------------------------
            FigmaSettingsRow(
              icon: Icons.link_off_rounded,
              iconColor: kFigmaDanger,
              title: 'Unpair Active Scale',
              subtitle: 'Disconnect ${store.activeDevice!.name} from this kitchen',
              trailing: const Icon(Icons.chevron_right_rounded, color: kFigmaDanger),
              onTap: () => _confirmUnpair(context, store, store.activeDevice!.id),
            ).animate().fade(delay: 350.ms).slideY(begin: 0.1),
          ],

          SizedBox(height: 48.h),
        ],
      ),
    );
  }

  Widget _buildAccountSection(KitchenStore store, bool isDark) {
    return SingleChildScrollView(
      key: const ValueKey(_ProfileSection.account),
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account Settings',
            style: GoogleFonts.fraunces(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.5,
            ),
          ).animate().fade(duration: 300.ms),
          SizedBox(height: 24.h),
          FigmaSettingsRow(
            icon: Icons.person_outline_rounded,
            iconColor: kFigmaTerracotta,
            title: 'Personal Information',
            subtitle: 'Name, email, and security',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              if (store.auth.isPremium || store.auth.isAdmin) {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PersonalInfoScreen()),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PremiumSubscriptionScreen()),
                );
              }
            },
          ).animate().fade(delay: 100.ms).slideY(begin: 0.1),
          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
          FigmaSettingsRow(
            icon: Icons.family_restroom_rounded,
            iconColor: kFigmaGold,
            title: 'Household Size',
            subtitle: '${store.userSettings.householdSize} person(s)',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onPressed: store.userSettings.householdSize > 1
                      ? () => store.updateSettings(householdSize: store.userSettings.householdSize - 1)
                      : null,
                ),
                Text(
                  '${store.userSettings.householdSize}',
                  style: GoogleFonts.workSans(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onPressed: store.userSettings.householdSize < 10
                      ? () => store.updateSettings(householdSize: store.userSettings.householdSize + 1)
                      : null,
                ),
              ],
            ),
          ).animate().fade(delay: 150.ms).slideY(begin: 0.1),
          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
          FigmaSettingsRow(
            icon: Icons.workspace_premium_rounded,
            iconColor: kFigmaSage,
            title: 'Subscription',
            subtitle: 'KitchenOS Pro plan',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PremiumSubscriptionScreen()),
              );
            },
          ).animate().fade(delay: 200.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 1. Biometric Sign-In & Passkeys -------------------------
          FigmaSettingsRow(
            icon: Icons.fingerprint_rounded,
            iconColor: kAppleBlue,
            title: 'Biometrics & Passkeys',
            subtitle: 'Fingerprint / Face ID unlock • In Development',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FeatureUnderDevelopmentScreen(
                    title: 'Biometrics & Passkeys',
                    subtitle: 'Secure Hardware Authentication',
                    featureDescription:
                        'Seamlessly authenticate and manage kitchen access using on-device biometric security like Face ID, Fingerprint, and FIDO2 Passkeys.',
                    icon: Icons.fingerprint_rounded,
                    accentColor: kAppleBlue,
                    expectedVersion: 'v2.5.0',
                  ),
                ),
              );
            },
          ).animate().fade(delay: 250.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 2. Active Devices & Sessions ---------------------------
          FigmaSettingsRow(
            icon: Icons.devices_rounded,
            iconColor: kFigmaSage,
            title: 'Active Devices & Sessions',
            subtitle: 'Manage signed-in hardware & phones • In Development',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FeatureUnderDevelopmentScreen(
                    title: 'Active Sessions & Devices',
                    subtitle: 'Multi-Device Management',
                    featureDescription:
                        'View all phones, tablets, and KitchenOS scale displays logged into your kitchen hub. Instantly audit and revoke access with one tap.',
                    icon: Icons.devices_rounded,
                    accentColor: kFigmaSage,
                    expectedVersion: 'v2.5.0',
                  ),
                ),
              );
            },
          ).animate().fade(delay: 300.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 3. Cloud Backup & Sync ---------------------------------
          FigmaSettingsRow(
            icon: Icons.cloud_sync_rounded,
            iconColor: kFigmaGold,
            title: 'Cloud Backup & Vault',
            subtitle: 'AWS automatic scale calibration backup • In Development',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FeatureUnderDevelopmentScreen(
                    title: 'Cloud Backup & Vault',
                    subtitle: 'Pantry Catalog & Calibration Sync',
                    featureDescription:
                        'Encrypted continuous backup of scale container calibrations, tare profiles, and historical grocery consumption to your secure AWS account.',
                    icon: Icons.cloud_sync_rounded,
                    accentColor: kFigmaGold,
                    expectedVersion: 'v2.5.0',
                  ),
                ),
              );
            },
          ).animate().fade(delay: 350.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // -- 4. Danger Zone: Reset & Erase ---------------------------
          FigmaSettingsRow(
            icon: Icons.delete_forever_rounded,
            iconColor: kFigmaDanger,
            title: 'Account Reset & Danger Zone',
            subtitle: 'Wipe kitchen catalog & scale calibration • In Development',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FeatureUnderDevelopmentScreen(
                    title: 'Account Reset & Wipe',
                    subtitle: 'Irreversible Data Cleanup',
                    featureDescription:
                        'Manage full reset options including zeroing historical pantry consumption, purging BLE hardware pairings, or permanently deleting your KitchenOS account.',
                    icon: Icons.delete_forever_rounded,
                    accentColor: kFigmaDanger,
                    expectedVersion: 'v2.5.0',
                  ),
                ),
              );
            },
          ).animate().fade(delay: 400.ms).slideY(begin: 0.1),

          SizedBox(height: 32.h),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection(KitchenStore store, bool isDark) {
    return SingleChildScrollView(
      key: const ValueKey(_ProfileSection.preferences),
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System & Control Center',
            style: GoogleFonts.fraunces(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.5,
            ),
          ).animate().fade(duration: 300.ms),
          SizedBox(height: 24.h),
          _buildHeroControlCard(
            icon: Icons.wifi_rounded,
            iconColor: kAppleBlue,
            title: 'Wi-Fi & Hardware Hub',
            subtitle: store.activeDevice != null
                ? '${store.activeDevice!.name} • Connected'
                : 'Pair device or update Wi-Fi credentials',
            badgeText: store.activeDevice != null ? 'Online' : 'Configure',
            badgeColor: store.activeDevice != null ? kFigmaSage : kFigmaGold,
            isDark: isDark,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WifiProvisionScreen()),
              );
            },
          ).animate().fade(delay: 100.ms).slideY(begin: 0.1),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 135.h,
                  child: _buildCompactTile(
                    icon: store.themeMode == ThemeMode.dark
                        ? Icons.dark_mode_rounded
                        : store.themeMode == ThemeMode.light
                            ? Icons.light_mode_rounded
                            : Icons.brightness_auto_rounded,
                    iconColor: kFigmaTerracotta,
                    title: 'App Theme',
                    subtitle: store.themeMode == ThemeMode.system
                        ? 'System Default'
                        : store.themeMode == ThemeMode.dark
                            ? 'Dark Mode'
                            : 'Light Mode',
                    statusBadge: store.themeMode == ThemeMode.system
                        ? 'Auto'
                        : store.themeMode == ThemeMode.dark
                            ? 'Dark'
                            : 'Light',
                    isDark: isDark,
                    onTap: store.cycleTheme,
                  ),
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: SizedBox(
                  height: 135.h,
                  child: _buildCompactTile(
                    icon: store.userSettings.pushEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                    iconColor: store.userSettings.pushEnabled ? kFigmaGold : kFigmaCharcoalSoft,
                    title: 'Notifications',
                    subtitle: store.userSettings.pushEnabled ? 'Alerts & reviews' : 'All alerts muted',
                    statusBadge: store.userSettings.pushEnabled ? 'Active' : 'Muted',
                    isDark: isDark,
                    onTap: () => _showNotificationsSheet(context, store, isDark),
                  ),
                ),
              ),
            ],
          ).animate().fade(delay: 150.ms).slideY(begin: 0.1),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 135.h,
                  child: _buildCompactTile(
                    icon: Icons.language_rounded,
                    iconColor: kFigmaSage,
                    title: 'Language',
                    subtitle: 'English (US)',
                    isDark: isDark,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Language settings are coming soon...')),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: SizedBox(
                  height: 135.h,
                  child: _buildCompactTile(
                    icon: Icons.security_rounded,
                    iconColor: kFigmaDanger,
                    title: 'Privacy',
                    subtitle: 'Data & Security',
                    isDark: isDark,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Privacy & Data settings are coming soon...')),
                      );
                    },
                  ),
                ),
              ),
            ],
          ).animate().fade(delay: 200.ms).slideY(begin: 0.1),
          SizedBox(height: 16.h),
          SizedBox(
            height: 135.h,
            child: _buildCompactTile(
              icon: Icons.mark_email_read_rounded,
              iconColor: store.userSettings.emailReportsEnabled ? kFigmaSage : kFigmaCharcoalSoft,
              title: 'Automated Daily Reports',
              subtitle: store.userSettings.emailReportsEnabled
                  ? 'Daily CSV email at 10 PM IST (Active)'
                  : 'Automated daily email reports paused',
              statusBadge: store.userSettings.emailReportsEnabled ? 'Active (ON)' : 'Paused',
              isDark: isDark,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportsScreen()),
                );
              },
            ),
          ).animate().fade(delay: 250.ms).slideY(begin: 0.1),
        ],
      ),
    );
  }

  Widget _buildSupportSection(KitchenStore store, bool isDark) {
    return SingleChildScrollView(
      key: const ValueKey(_ProfileSection.support),
      padding: EdgeInsets.all(24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Support & Diagnostics',
            style: GoogleFonts.fraunces(
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.5,
            ),
          ).animate().fade(duration: 300.ms),
          SizedBox(height: 24.h),

          // 1. FAQs & Troubleshooting Row
          FigmaSettingsRow(
            icon: Icons.help_outline_rounded,
            iconColor: kAppleBlue,
            title: 'Help & FAQs',
            subtitle: 'Sensor FAQs, troubleshooting, & scale guides',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sensor FAQs & Guides are coming soon...')),
              );
            },
          ).animate().fade(delay: 100.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // 2. Hardware Diagnostics Row
          FigmaSettingsRow(
            icon: Icons.monitor_heart_outlined,
            iconColor: kFigmaSage,
            title: 'Sensor Diagnostics',
            subtitle: store.isHardwareOnline
                ? 'Scale online • Load cells active'
                : 'Scale offline • No telemetry',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    store.isHardwareOnline
                        ? 'All hardware nodes report healthy status.'
                        : 'Hardware offline. Verify Wi-Fi and power link.',
                  ),
                ),
              );
            },
          ).animate().fade(delay: 150.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // 3. Contact Support Row
          FigmaSettingsRow(
            icon: Icons.support_agent_rounded,
            iconColor: kFigmaTerracotta,
            title: 'Contact Support',
            subtitle: 'Get in touch with KitchenOS specialists',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Support chat is coming soon...')),
              );
            },
          ).animate().fade(delay: 200.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
          
          // 4. Test Error Page Row
          FigmaSettingsRow(
            icon: Icons.bug_report_rounded,
            iconColor: kFigmaDanger,
            title: 'Test Error Page',
            subtitle: 'Simulate a cloud sync error or exception',
            trailing: Icon(Icons.chevron_right_rounded, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => OopsSomethingWentWrongWidget(
                  message: 'This is a simulated network or unhandled UI error for testing purposes.',
                  onRetry: () => Navigator.of(context).pop(),
                ),
              ));
            },
          ).animate().fade(delay: 250.ms).slideY(begin: 0.1),

          Divider(height: 24.h, color: isDark ? kFigmaDarkLine : kFigmaLine),

          // 4. About App & System Specs Row
          FigmaSettingsRow(
            icon: Icons.info_outline_rounded,
            iconColor: kFigmaGold,
            title: 'About KitchenOS',
            subtitle: 'Version 2.4.0 • Licenses & Specs',
            trailing: Icon(Icons.chevron_right_rounded,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutAppScreen()),
              );
            },
          ).animate().fade(delay: 250.ms).slideY(begin: 0.1),

          SizedBox(height: 36.h),
          Center(
            child: Tooltip(
              message: 'About KitchenOS & System Specs',
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutAppScreen()),
                  );
                },
                child: AnimatedContainer(
                  duration: 300.ms,
                  width: 90.w,
                  height: 90.w,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kFigmaTerracotta.withValues(alpha: isDark ? 0.35 : 0.18),
                        (isDark ? kFigmaDarkCard : kFigmaCream2),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: kFigmaTerracotta.withValues(alpha: 0.6),
                      width: 2.5.w,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kFigmaTerracotta.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.kitchen_rounded,
                      size: 46.sp,
                      color: kFigmaTerracotta,
                    ),
                  ),
                ),
              ),
            ),
          ).animate().scale(delay: 200.ms, duration: 400.ms, curve: Curves.easeOutBack),
          SizedBox(height: 32.h),
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutAppScreen()),
              );
            },
            child: Center(
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: kFigmaTerracotta.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.kitchen_rounded, size: 14.sp, color: kFigmaTerracotta),
                        SizedBox(width: 6.w),
                        Text(
                          'KitchenOS Ecosystem v2.4.0',
                          style: GoogleFonts.workSans(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: kFigmaTerracotta,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Powered by SmartKitchen Technologies',
                    style: GoogleFonts.workSans(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '© 2026 SmartKitchen Inc. All rights reserved.',
                    style: GoogleFonts.workSans(
                      fontSize: 10.sp,
                      color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fade(delay: 250.ms, duration: 300.ms),
        ],
      ),
    );
  }

  Widget _buildHeroControlCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required VoidCallback onTap,
    required bool isDark,
    Widget? trailing,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine,
          ),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: kFigmaCharcoal.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Icon(icon, color: iconColor, size: 24.sp),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.3), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6.w,
                        height: 6.w,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        badgeText.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.fraunces(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        subtitle,
                        style: GoogleFonts.workSans(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12.w),
                trailing ??
                    Container(
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaCream2,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18.sp,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
    String? statusBadge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine,
          ),
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: kFigmaCharcoal.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(icon, color: iconColor, size: 22.sp),
                ),
                if (statusBadge != null)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      statusBadge,
                      style: GoogleFonts.workSans(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18.sp,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
              ],
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.workSans(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  style: GoogleFonts.workSans(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationsSheet(BuildContext context, KitchenStore store, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewPadding.bottom),
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkBg : kFigmaWhite,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 12.h),
                  Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: kFigmaGold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.notifications_active_rounded, color: kFigmaGold, size: 28.sp),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Notification Hub',
                                style: GoogleFonts.fraunces(
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Manage what alerts you receive',
                                style: GoogleFonts.workSans(
                                  fontSize: 14.sp,
                                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  FigmaSettingsRow(
                    icon: Icons.notifications_none_rounded,
                    iconColor: kFigmaGold,
                    title: 'Master Switch',
                    subtitle: 'Enable all push notifications',
                    trailing: FigmaToggle(
                      value: store.userSettings.pushEnabled,
                      onChanged: (v) {
                        store.updateSettings(pushEnabled: v);
                        setSheetState(() {});
                      },
                    ),
                  ),
                  if (store.userSettings.pushEnabled) ...[
                    Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                    FigmaSettingsRow(
                      icon: Icons.shopping_cart_checkout_rounded,
                      iconColor: kFigmaTerracotta,
                      title: 'Low Stock Auto-Cart',
                      subtitle: 'Alerts before groceries run out',
                      trailing: FigmaToggle(
                        value: store.userSettings.notificationPreferences['lowStock'] ?? true,
                        onChanged: (v) {
                          final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                          prefs['lowStock'] = v;
                          store.updateSettings(notificationPreferences: prefs);
                          setSheetState(() {});
                        },
                      ),
                    ),
                    Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                    FigmaSettingsRow(
                      icon: Icons.eco_rounded,
                      iconColor: kFigmaSage,
                      title: 'Freshness Alerts',
                      subtitle: 'Warnings for items near expiry',
                      trailing: FigmaToggle(
                        value: store.userSettings.notificationPreferences['freshness'] ?? true,
                        onChanged: (v) {
                          final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                          prefs['freshness'] = v;
                          store.updateSettings(notificationPreferences: prefs);
                          setSheetState(() {});
                        },
                      ),
                    ),
                    Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                    FigmaSettingsRow(
                      icon: Icons.analytics_rounded,
                      iconColor: kAppleBlue,
                      title: 'Weekly Reviews',
                      subtitle: 'Health & consumption digest',
                      trailing: FigmaToggle(
                        value: store.userSettings.notificationPreferences['weeklyReport'] ?? true,
                        onChanged: (v) {
                          final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                          prefs['weeklyReport'] = v;
                          store.updateSettings(notificationPreferences: prefs);
                          setSheetState(() {});
                        },
                      ),
                    ),
                  ],
                  SizedBox(height: 32.h),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmSignOut(BuildContext context, KitchenStore store) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sign Out',
              style: GoogleFonts.fraunces(
                fontSize: 24.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Are you sure you want to sign out?',
              style: GoogleFonts.workSans(
                fontSize: 16.sp,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            SizedBox(height: 32.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      height: 56.h,
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.workSans(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      store.signOut();
                    },
                    child: Container(
                      height: 56.h,
                      decoration: BoxDecoration(
                        color: kFigmaDanger,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaDanger.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'SIGN OUT',
                          style: GoogleFonts.workSans(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: kFigmaWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  void _confirmUnpair(BuildContext context, KitchenStore store, String deviceId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unpair Device',
              style: GoogleFonts.fraunces(
                fontSize: 24.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Are you sure you want to unpair this KitchenOS device?',
              style: GoogleFonts.workSans(
                fontSize: 16.sp,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            SizedBox(height: 32.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      height: 56.h,
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.workSans(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      store.unpairDevice(deviceId);
                    },
                    child: Container(
                      height: 56.h,
                      decoration: BoxDecoration(
                        color: kFigmaDanger,
                        borderRadius: BorderRadius.circular(16.r),
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaDanger.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'UNPAIR',
                          style: GoogleFonts.workSans(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: kFigmaWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  void _editUserName(BuildContext context, KitchenStore store, String currentName) {
    final controller = TextEditingController(text: currentName);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          top: 24.h,
          left: 24.w,
          right: 24.w,
          bottom: 24.h + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Edit Name',
                  style: GoogleFonts.fraunces(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: -0.5,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            SizedBox(height: 24.h),
            TextField(
              controller: controller,
              style: GoogleFonts.workSans(
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Your display name',
                hintStyle: GoogleFonts.workSans(color: kFigmaCharcoalSoft),
                filled: true,
                fillColor: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaCream2,
                contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: BorderSide(color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: BorderSide(color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
                ),
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.words,
            ),
            SizedBox(height: 32.h),
            GestureDetector(
              onTap: () async {
                final newName = controller.text.trim();
                if (newName.isNotEmpty && newName != currentName) {
                  Navigator.pop(ctx);
                  await store.auth.updateName(newName);
                } else {
                  Navigator.pop(ctx);
                }
              },
              child: Container(
                height: 56.h,
                decoration: BoxDecoration(
                  color: kFigmaTerracotta,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: kFigmaTerracotta.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'SAVE NAME',
                    style: GoogleFonts.workSans(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: kFigmaWhite,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeviceSwitcher(BuildContext context, KitchenStore store, bool isDark) {
    if (store.devicesAsync is! AsyncData) return;
    final devices = (store.devicesAsync as AsyncData<List<KDevice>>).value;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Switch Device',
              style: GoogleFonts.fraunces(
                fontSize: 24.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Select a KitchenOS device to manage',
              style: GoogleFonts.workSans(
                fontSize: 14.sp,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            SizedBox(height: 24.h),
            ...devices.map((d) {
              final isActive = d.id == store.activeDeviceId;
              return Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!isActive) store.switchDevice(d.id);
                  },
                  borderRadius: BorderRadius.circular(16.r),
                  child: Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: isActive
                          ? kFigmaTerracotta.withValues(alpha: 0.1)
                          : (isDark ? kFigmaDarkCard : kFigmaCream2),
                      border: Border.all(
                        color: isActive
                            ? kFigmaTerracotta
                            : (isDark ? kFigmaDarkLine : kFigmaLine),
                      ),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.kitchen_rounded,
                          color: isActive ? kFigmaTerracotta : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.id,
                                style: GoogleFonts.workSans(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                ),
                              ),
                              if (isActive)
                                Text(
                                  'Currently Active',
                                  style: GoogleFonts.workSans(
                                    fontSize: 12.sp,
                                    color: kFigmaTerracotta,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (isActive)
                          const Icon(Icons.check_circle_rounded, color: kFigmaTerracotta),
                      ],
                    ),
                  ),
                ),
              );
            }),
            SizedBox(height: 16.h),
            InkWell(
              onTap: () {
                Navigator.pop(ctx);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const QrPairingSheet(),
                );
              },
              borderRadius: BorderRadius.circular(16.r),
              child: Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(
                    color: isDark ? kFigmaDarkLine : kFigmaLine,
                  ),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: kFigmaTerracotta.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add_rounded, color: kFigmaTerracotta, size: 20.sp),
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Text(
                        'Pair New Device',
                        style: GoogleFonts.workSans(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: kFigmaTerracotta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }



}

