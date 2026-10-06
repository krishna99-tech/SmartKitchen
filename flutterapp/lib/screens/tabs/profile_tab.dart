import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../widgets/figma_components.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../wifi_provision_screen.dart';
import '../premium_subscription_screen.dart';
import '../personal_info_screen.dart';
import '../calibration_screen.dart';
import '../tare_sync_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../about_app_screen.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/pairing_widget.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final info  = store.auth.userInfo();
    final name  = store.userName.isEmpty ? (info['name'] ?? 'User') : store.userName;
    final email = store.userEmail.isEmpty ? (info['email'] ?? '') : store.userEmail;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initials = email.isNotEmpty
        ? email[0].toUpperCase()
        : name.isNotEmpty ? name[0].toUpperCase() : 'K';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton(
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
          size: 24.sp
        ),
      ).animate().fade(delay: 400.ms).slideY(begin: 0.2),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: isDark ? kFigmaDarkBg : kFigmaCream,
            elevation: 0,
            actions: [
              IconButton(
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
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
              IconButton(
                icon: Icon(
                  store.themeMode == ThemeMode.system
                      ? Icons.settings_brightness_outlined
                      : store.themeMode == ThemeMode.dark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
                onPressed: store.cycleTheme,
                tooltip: 'Cycle theme',
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: kFigmaDanger),
                onPressed: () => _confirmSignOut(context, store),
                tooltip: 'Sign Out',
              ),
            ],
            flexibleSpace: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final top = constraints.biggest.height;
                final isCollapsed = top <= (MediaQuery.of(context).padding.top + kToolbarHeight + 15);
                return FlexibleSpaceBar(
                  centerTitle: true,
                  titlePadding: EdgeInsets.only(bottom: 14.h),
                  title: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isCollapsed ? 1.0 : 0.0,
                    child: Text(
                      'Profile & Control Center',
                      style: GoogleFonts.fraunces(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          kFigmaTerracotta.withValues(alpha: 0.15),
                          isDark ? kFigmaDarkBg : kFigmaCream,
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                    // Avatar
                    GestureDetector(
                      onTap: () => _editUserName(context, store, name),
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: kFigmaTerracotta,
                          shape: BoxShape.circle,
                          border: Border.all(color: (isDark ? kFigmaWhite : kFigmaWhite).withValues(alpha: 0.15), width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: kFigmaTerracotta.withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: GoogleFonts.fraunces(
                              color: kFigmaWhite,
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 16),
                    // Name + edit
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          name,
                          style: GoogleFonts.fraunces(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _editUserName(context, store, name),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.edit_rounded,
                                size: 14, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                          ),
                        ),
                      ],
                    ).animate().fade(delay: 100.ms).slideY(begin: 0.2),
                    const SizedBox(height: 4),
                    Text(
                      email.isNotEmpty ? email : 'Member',
                      style: GoogleFonts.workSans(
                        fontSize: 15,
                        color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.8),
                      ),
                    ).animate().fade(delay: 150.ms).slideY(begin: 0.2),
                    const SizedBox(height: 12),
                    // Premium badge
                    if (store.auth.isAdmin)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: kFigmaTerracotta.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          'ADMIN',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kFigmaTerracotta,
                            letterSpacing: 1,
                          ),
                        ),
                      ).animate().fade(delay: 200.ms).scale()
                    else if (store.auth.isPremium)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFDB931)]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'PREMIUM',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kFigmaCharcoal,
                            letterSpacing: 1,
                          ),
                        ),
                      ).animate().fade(delay: 200.ms).scale(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // ── CARDLESS MINIMALIST HARDWARE ECOSYSTEM TELEMETRY ────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Hardware Ecosystem',
                        style: GoogleFonts.fraunces(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          letterSpacing: -0.5,
                        ),
                      ),
                      // Live Hardware Status Glowing Pill
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger)
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7.w,
                              height: 7.w,
                              decoration: BoxDecoration(
                                color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger)
                                        .withValues(alpha: 0.6),
                                    blurRadius: 6,
                                  ),
                                ],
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
                  ).animate().fade(delay: 200.ms, duration: 300.ms),

                  SizedBox(height: 12.h),

                  // Open-Air Cardless Floating Telemetry Chips
                  Row(
                    children: [
                      // Chip 1: Device Unit Count
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaDarkCard : kFigmaCream2,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8.w),
                                decoration: BoxDecoration(
                                  color: kFigmaTerracotta.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.developer_board_rounded,
                                    size: 16.sp, color: kFigmaTerracotta),
                              ),
                              SizedBox(width: 10.w),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${store.activeDevice != null ? 1 : 0} Unit',
                                    style: GoogleFonts.fraunces(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w800,
                                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                    ),
                                  ),
                                  Text(
                                    'Paired Scale',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? kFigmaCream2.withValues(alpha: 0.6)
                                          : kFigmaCharcoalSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),

                      // Chip 2: Load Cells Count
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaDarkCard : kFigmaCream2,
                            borderRadius: BorderRadius.circular(18.r),
                            border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(8.w),
                                decoration: BoxDecoration(
                                  color: kFigmaSage.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.sensors_rounded,
                                    size: 16.sp, color: kFigmaSage),
                              ),
                              SizedBox(width: 10.w),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${store.activeDevice?.sensorCount ?? 0} Slots',
                                    style: GoogleFonts.fraunces(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w800,
                                      color: kFigmaSage,
                                    ),
                                  ),
                                  Text(
                                    'Load Cells',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? kFigmaCream2.withValues(alpha: 0.6)
                                          : kFigmaCharcoalSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ).animate().fade(delay: 250.ms, duration: 400.ms).slideY(begin: 0.1),

                  SizedBox(height: 24.h),

                  // ── REDESIGNED CONNECTED DEVICE TELEMETRY HUB ──────────────────
                  if (store.activeDevice != null) ...[
                    const FigmaSectionHeader(title: 'Connected Device'),
                    Container(
                      padding: EdgeInsets.all(18.w),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaDarkCard : kFigmaCream2,
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44.w,
                                height: 44.w,
                                decoration: BoxDecoration(
                                  color: kFigmaTerracotta.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Icon(Icons.kitchen_rounded,
                                      size: 24.sp, color: kFigmaTerracotta),
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          store.activeDevice!.id,
                                          style: GoogleFonts.workSans(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                          ),
                                        ),
                                        SizedBox(width: 6.w),
                                        GestureDetector(
                                          onTap: () => _showDeviceSwitcher(context, store, isDark),
                                          child: Container(
                                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                                            decoration: BoxDecoration(
                                              color: kAppleBlue.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(6.r),
                                            ),
                                            child: Row(
                                              children: [
                                                Text(
                                                  'SWITCH',
                                                  style: GoogleFonts.workSans(
                                                    fontSize: 9.sp,
                                                    fontWeight: FontWeight.w800,
                                                    color: kAppleBlue,
                                                  ),
                                                ),
                                                SizedBox(width: 4.w),
                                                Icon(Icons.expand_more_rounded, size: 12.sp, color: kAppleBlue),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 3.h),
                                    // Connected Device Subtitle
                                    Text(
                                      '${store.activeDevice!.sensorCount} sensor(s) connected • NodeA Scale Module',
                                      style: GoogleFonts.workSans(
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? kFigmaCream2.withValues(alpha: 0.85)
                                            : kFigmaCharcoalSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16.h),
                          Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                          SizedBox(height: 14.h),

                          // Hardware Action Controls
                          Row(
                            children: [
                              // Tare Scale Action
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Taring active scale...')),
                                    );
                                    store.tareDevice(store.activeDevice!.id);
                                  },
                                  borderRadius: BorderRadius.circular(12.r),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(vertical: 10.h),
                                    decoration: BoxDecoration(
                                      color: kFigmaSage.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(color: kFigmaSage.withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.scale_rounded, size: 16.sp, color: kFigmaSage),
                                        SizedBox(width: 6.w),
                                        Text(
                                          'Tare Zero',
                                          style: GoogleFonts.workSans(
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w800,
                                            color: kFigmaSage,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),

                              // Calibrate Sync Action
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TareSyncScreen(device: store.activeDevice!),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(12.r),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(vertical: 10.h),
                                    decoration: BoxDecoration(
                                      color: kAppleBlue.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(color: kAppleBlue.withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.sync_rounded, size: 16.sp, color: kAppleBlue),
                                        SizedBox(width: 6.w),
                                        Text(
                                          'Slots Tare',
                                          style: GoogleFonts.workSans(
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w800,
                                            color: kAppleBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),

                              // Unpair Device Action
                              InkWell(
                                onTap: () => _confirmUnpair(context, store, store.activeDevice!.id),
                                borderRadius: BorderRadius.circular(12.r),
                                child: Container(
                                  padding: EdgeInsets.all(10.w),
                                  decoration: BoxDecoration(
                                    color: kFigmaDanger.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12.r),
                                    border: Border.all(color: kFigmaDanger.withValues(alpha: 0.3)),
                                  ),
                                  child: Icon(Icons.link_off_rounded, size: 16.sp, color: kFigmaDanger),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fade(delay: 300.ms, duration: 300.ms).slideY(begin: 0.1),
                    SizedBox(height: 24.h),
                  ],

                  // ── Account Settings ──────────────────────────────────────────
                  const FigmaSectionHeader(title: 'Account'),
                  FigmaCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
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
                                MaterialPageRoute(
                                  builder: (_) => const PersonalInfoScreen(),
                                ),
                              );
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const PremiumSubscriptionScreen(),
                                ),
                              );
                            }
                          },
                        ),
                        Divider(
                            height: 1,
                            color: isDark ? kFigmaDarkLine : kFigmaLine),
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
                                  fontSize: 16,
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
                        ),
                        Divider(
                            height: 1,
                            color: isDark ? kFigmaDarkLine : kFigmaLine),
                        FigmaSettingsRow(
                          icon: Icons.workspace_premium_rounded,
                          iconColor: kFigmaSage,
                          title: 'Subscription',
                          subtitle: 'KitchenOS Pro plan',
                          trailing: Icon(Icons.chevron_right_rounded,
                              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const PremiumSubscriptionScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ).animate().fade(delay: 350.ms, duration: 300.ms).slideY(begin: 0.1),
                  const SizedBox(height: 32),

                  // ── Preferences Grid ───────────────────────────────────────────
                  // ── Preferences Grid ───────────────────────────────────────────
                  const FigmaSectionHeader(title: 'System & Control Center'),

                  // 1. Hero Card: Wi-Fi Provisioning & Hardware Hub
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
                        MaterialPageRoute(
                          builder: (_) => const WifiProvisionScreen(),
                        ),
                      );
                    },
                  ).animate().fade(delay: 380.ms, duration: 300.ms).slideY(begin: 0.1),

                  const SizedBox(height: 16),

                  // 2. Compact Tiles Row 1: Theme & Notifications
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 135,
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
                      const SizedBox(width: 16),
                      Expanded(
                        child: SizedBox(
                          height: 135,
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
                  ).animate().fade(delay: 410.ms, duration: 300.ms).slideY(begin: 0.1),

                  if (store.activeDevice != null) ...[
                    const SizedBox(height: 16),
                    // 3. Scale Hardware Row (Tare & Calibrate)
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 135,
                            child: _buildCompactTile(
                              icon: Icons.scale_rounded,
                              iconColor: kFigmaSage,
                              title: 'Zero Scale',
                              subtitle: 'Tare scale weights',
                              statusBadge: 'Tare',
                              isDark: isDark,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TareSyncScreen(device: store.activeDevice!),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: SizedBox(
                            height: 135,
                            child: _buildCompactTile(
                              icon: Icons.tune_rounded,
                              iconColor: kFigmaTerracotta,
                              title: 'Calibration',
                              subtitle: 'Calibrate load cell',
                              statusBadge: 'Sensors',
                              isDark: isDark,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CalibrationScreen(device: store.activeDevice!),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ).animate().fade(delay: 430.ms, duration: 300.ms).slideY(begin: 0.1),
                  ],

                  const SizedBox(height: 16),

                  // 4. Compact Tiles Row 2: Language & Privacy
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 135,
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
                      const SizedBox(width: 16),
                      Expanded(
                        child: SizedBox(
                          height: 135,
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
                  ).animate().fade(delay: 450.ms, duration: 300.ms).slideY(begin: 0.1),

                  const SizedBox(height: 16),

                  // 5. Hero Card: Support & Diagnostics
                  _buildHeroControlCard(
                    icon: Icons.help_center_rounded,
                    iconColor: kAppleBlue,
                    title: 'Help & Diagnostics',
                    subtitle: 'Sensor FAQs, troubleshooting, & contact support',
                    badgeText: 'Support',
                    badgeColor: kAppleBlue,
                    isDark: isDark,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Help & Support is coming soon...')),
                      );
                    },
                  ).animate().fade(delay: 480.ms, duration: 300.ms).slideY(begin: 0.1),

                  const SizedBox(height: 32),

                  // 6. About Single Extra Large Hero Icon Trigger
                  Center(
                    child: Tooltip(
                      message: 'About KitchenOS & System Specs',
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AboutAppScreen(),
                            ),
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
                  ).animate().scale(delay: 500.ms, duration: 400.ms, curve: Curves.easeOutBack),

                  const SizedBox(height: 32),

                  // 7. Footer Powered-By Branding Banner
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AboutAppScreen(),
                        ),
                      );
                    },
                    child: Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: kFigmaTerracotta.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.2)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.kitchen_rounded, size: 14, color: kFigmaTerracotta),
                                const SizedBox(width: 6),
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
                          const SizedBox(height: 8),
                          Text(
                            'Powered by SmartKitchen Technologies',
                            style: GoogleFonts.workSans(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                            ),
                          ),
                          const SizedBox(height: 2),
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
                  ).animate().fade(delay: 520.ms, duration: 300.ms),

                  const SizedBox(height: 120), // Bottom padding for shell
                ],
              ),
            ),
          ),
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
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
          borderRadius: BorderRadius.circular(24),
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
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.3), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        badgeText.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 10,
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
            const SizedBox(height: 16),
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
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                trailing ??
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaCream2,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
          borderRadius: BorderRadius.circular(24),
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                if (statusBadge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusBadge,
                      style: GoogleFonts.workSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.workSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.workSans(
                    fontSize: 12,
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
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kFigmaGold.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.notifications_active_rounded, color: kFigmaGold, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Notification Hub',
                                style: GoogleFonts.fraunces(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Manage what alerts you receive',
                                style: GoogleFonts.workSans(
                                  fontSize: 14,
                                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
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
                    Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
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
                    Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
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
                    Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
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
                  const SizedBox(height: 32),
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
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sign Out',
              style: GoogleFonts.fraunces(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to sign out?',
              style: GoogleFonts.workSans(
                fontSize: 16,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.workSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      store.signOut();
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: kFigmaDanger,
                        borderRadius: BorderRadius.circular(16),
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
                            fontSize: 16,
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
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _confirmUnpair(
      BuildContext context, KitchenStore store, String deviceId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Unpair Device',
              style: GoogleFonts.fraunces(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Are you sure you want to unpair this KitchenOS device?',
              style: GoogleFonts.workSans(
                fontSize: 16,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.workSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      store.unpairDevice(deviceId);
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: kFigmaDanger,
                        borderRadius: BorderRadius.circular(16),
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
                            fontSize: 16,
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
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _editUserName(
      BuildContext context, KitchenStore store, String currentName) {
    final controller = TextEditingController(text: currentName);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          top: 24,
          left: 24,
          right: 24,
          bottom: 24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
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
                    fontSize: 24,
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
            const SizedBox(height: 24),
            TextField(
              controller: controller,
              style: GoogleFonts.workSans(
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Your display name',
                hintStyle: GoogleFonts.workSans(color: kFigmaCharcoalSoft),
                filled: true,
                fillColor: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaCream2,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
                ),
              ),
              autofocus: true,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 32),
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
                height: 56,
                decoration: BoxDecoration(
                  color: kFigmaTerracotta,
                  borderRadius: BorderRadius.circular(16),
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
                      fontSize: 16,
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
