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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Profile',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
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
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          // ── Premium Profile Card ──────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? kFigmaCharcoal : kFigmaWhite, 
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? kFigmaCharcoal : kFigmaCharcoalSoft).withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar circle with border
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: kFigmaTerracotta,
                        shape: BoxShape.circle,
                        border: Border.all(color: (isDark ? kFigmaWhite : kFigmaWhite).withValues(alpha: 0.15), width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaTerracotta.withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: GoogleFonts.fraunces(
                            color: kFigmaWhite,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    // Name + email + edit
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: GoogleFonts.fraunces(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (store.auth.isAdmin)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: kFigmaTerracotta.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.5)),
                                        ),
                                        child: Text(
                                          'ADMIN',
                                          style: GoogleFonts.inter(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: kFigmaTerracotta,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                      )
                                    else if (store.auth.isPremium)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFDB931)]),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'PREMIUM',
                                          style: GoogleFonts.inter(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: kFigmaCharcoal,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _editUserName(context, store, name),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.edit_rounded,
                                      size: 16, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email.isNotEmpty ? email : 'Member',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.7),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          // Premium badge
                          if (store.auth.isPremium)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: kFigmaGold.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: kFigmaGold.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                'KITCHEN OS PRO',
                                style: GoogleFonts.workSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: kFigmaGold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),

                // Stats row
                Container(
                  padding: const EdgeInsets.symmetric(
                      vertical: 16, horizontal: 16),
                  decoration: BoxDecoration(
                    color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStat(
                        '${store.activeDevice != null ? 1 : 0}',
                        'Devices',
                        isDark ? kFigmaWhite : kFigmaCharcoal,
                        isDark,
                      ),
                      Container(
                          width: 1, height: 36,
                          color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
                      _buildStat(
                        'Active',
                        'Status',
                        kFigmaSage,
                        isDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fade(duration: 400.ms).slideY(begin: 0.05),

          const SizedBox(height: 24),

          // ── Connected Device ──────────────────────────────────────────
          if (store.activeDevice != null) ...[
            const FigmaSectionHeader(title: 'Connected Device'),
            FigmaCard(
              padding: EdgeInsets.zero,
              child: FigmaSettingsRow(
                icon: Icons.kitchen_outlined,
                iconColor: kFigmaTerracotta,
                title: store.activeDevice!.id,
                subtitle: '${store.activeDevice!.sensorCount} sensor(s) connected',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Taring scale...')),
                        );
                        store.tareDevice(store.activeDevice!.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kFigmaSage.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.scale_rounded,
                            size: 18, color: kFigmaSage),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _confirmUnpair(
                          context, store, store.activeDevice!.id),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kFigmaDanger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.link_off_rounded,
                            size: 18, color: kFigmaDanger),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fade(delay: 80.ms, duration: 300.ms),
            const SizedBox(height: 24),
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
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Subscription management is coming soon...')));
                  },
                ),
              ],
            ),
          ).animate().fade(delay: 100.ms, duration: 300.ms),
          const SizedBox(height: 24),

          // ── Preferences ───────────────────────────────────────────────
          const FigmaSectionHeader(title: 'Preferences'),
          FigmaCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                FigmaSettingsRow(
                  icon: Icons.wifi_rounded,
                  iconColor: kAppleBlue,
                  title: 'Wi-Fi Configuration',
                  subtitle: 'Update smart scale network',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WifiProvisionScreen(),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
                if (store.activeDevice != null) ...[
                  FigmaSettingsRow(
                    icon: Icons.scale_rounded,
                    iconColor: kFigmaSage,
                    title: 'Tare Scales',
                    subtitle: 'Zero out the load cells',
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TareSyncScreen(device: store.activeDevice!),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
                  FigmaSettingsRow(
                    icon: Icons.tune_rounded,
                    iconColor: kFigmaTerracotta,
                    title: 'Scale Calibration',
                    subtitle: 'Calibrate load cell sensors',
                    trailing: Icon(Icons.chevron_right_rounded,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CalibrationScreen(device: store.activeDevice!),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
                ],
                FigmaSettingsRow(
                  icon: Icons.notifications_none_rounded,
                  iconColor: kFigmaGold,
                  title: 'Push Notifications',
                  subtitle: 'Master switch for all alerts',
                  trailing: FigmaToggle(
                    value: store.userSettings.pushEnabled,
                    onChanged: (v) => store.updateSettings(pushEnabled: v),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.fastLinearToSlowEaseIn,
                  child: !store.userSettings.pushEnabled
                      ? const SizedBox.shrink()
                      : Container(
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaWhite.withValues(alpha: 0.03) : kFigmaCharcoal.withValues(alpha: 0.02),
                          ),
                          child: Column(
                            children: [
                              Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine),
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: FigmaSettingsRow(
                                  icon: Icons.shopping_cart_checkout_rounded,
                                  iconColor: kFigmaTerracotta,
                                  title: 'Low Stock Auto-Cart',
                                  subtitle: 'Simulate adding to grocery cart',
                                  trailing: FigmaToggle(
                                    value: store.userSettings.notificationPreferences['lowStock'] ?? true,
                                    onChanged: (v) {
                                      final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                                      prefs['lowStock'] = v;
                                      store.updateSettings(notificationPreferences: prefs);
                                    },
                                  ),
                                ),
                              ),
                              Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine, indent: 16),
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: FigmaSettingsRow(
                                  icon: Icons.eco_rounded,
                                  iconColor: kFigmaSage,
                                  title: 'Freshness Alerts',
                                  subtitle: 'Warn when items sit for 30 days',
                                  trailing: FigmaToggle(
                                    value: store.userSettings.notificationPreferences['freshness'] ?? true,
                                    onChanged: (v) {
                                      final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                                      prefs['freshness'] = v;
                                      store.updateSettings(notificationPreferences: prefs);
                                    },
                                  ),
                                ),
                              ),
                              Divider(height: 1, color: isDark ? kFigmaDarkLine : kFigmaLine, indent: 16),
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: FigmaSettingsRow(
                                  icon: Icons.analytics_rounded,
                                  iconColor: kAppleBlue,
                                  title: 'Weekly Reviews',
                                  subtitle: 'Health and consumption digest',
                                  trailing: FigmaToggle(
                                    value: store.userSettings.notificationPreferences['weeklyReport'] ?? true,
                                    onChanged: (v) {
                                      final prefs = Map<String, dynamic>.from(store.userSettings.notificationPreferences);
                                      prefs['weeklyReport'] = v;
                                      store.updateSettings(notificationPreferences: prefs);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                Divider(
                    height: 1,
                    color: isDark ? kFigmaDarkLine : kFigmaLine),
                FigmaSettingsRow(
                  icon: Icons.language_rounded,
                  iconColor: kFigmaSage,
                  title: 'Language',
                  subtitle: 'English (US)',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Language settings are coming soon...')));
                  },
                ),

                Divider(
                    height: 1,
                    color: isDark ? kFigmaDarkLine : kFigmaLine),
                FigmaSettingsRow(
                  icon: Icons.color_lens_outlined,
                  iconColor: kFigmaTerracotta,
                  title: 'Theme',
                  subtitle: store.themeMode == ThemeMode.system
                      ? 'System'
                      : store.themeMode == ThemeMode.dark
                          ? 'Dark'
                          : 'Light',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onTap: store.cycleTheme,
                ),
                Divider(
                    height: 1,
                    color: isDark ? kFigmaDarkLine : kFigmaLine),
                FigmaSettingsRow(
                  icon: Icons.security_rounded,
                  iconColor: kFigmaDanger,
                  title: 'Privacy & Data',
                  subtitle: 'Manage your data permissions',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy & Data settings are coming soon...')));
                  },
                ),
                Divider(
                    height: 1,
                    color: isDark ? kFigmaDarkLine : kFigmaLine),
                FigmaSettingsRow(
                  icon: Icons.help_outline_rounded,
                  iconColor: kAppleBlue,
                  title: 'Help & Support',
                  subtitle: 'FAQ and contact us',
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Help & Support is coming soon...')));
                  },
                ),
              ],
            ),
          ).animate().fade(delay: 120.ms, duration: 300.ms),



          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildStat(
      String value, String label, Color color, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.fraunces(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 24,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
            letterSpacing: 0.4,
          ),
        ),
      ],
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

}
