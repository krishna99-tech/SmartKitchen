import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../widgets/kit.dart';
import 'package:glassmorphism/glassmorphism.dart';


import 'package:flutter_screenutil/flutter_screenutil.dart';

/// PROFILE TAB — settings, notifications, account, theme toggle
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _obscureUserId = true;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final info  = store.auth.userInfo();
    final name  = store.userName.isEmpty ? (info['name'] ?? 'User') : store.userName;
    final email = store.userEmail.isEmpty ? (info['email'] ?? '') : store.userEmail;
    final userId = info['userId'] ?? 'Unknown-ID';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Profile',
                style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                icon: Icon(
                  store.themeMode == ThemeMode.system
                      ? Icons.settings_brightness
                      : (store.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode)
                ),
                onPressed: store.cycleTheme,
                tooltip: 'Cycle theme',
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: kNeonRed),
                onPressed: () => _confirmSignOut(context, store),
                tooltip: 'Sign out',
              ),
            ],
          ),

          SliverPadding(
            padding: EdgeInsets.all(16.w),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Profile card ───────────────────────────────────────────
                GlassCard(
                  child: Row(
                    children: [
                      Container(
                        width: 60.w, height: 60.w,
                        decoration: BoxDecoration(
                          gradient: kVioletGradient,
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Center(
                          child: Text(
                            email.isNotEmpty ? email[0].toUpperCase() : (name.isNotEmpty ? name[0].toUpperCase() : 'K'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(name,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700, fontSize: 17.sp),
                                      overflow: TextOverflow.ellipsis),
                                ),
                                GestureDetector(
                                  onTap: () => _editUserName(context, store, name),
                                  child: Padding(
                                    padding: EdgeInsets.only(left: 8.0.w),
                                    child: Icon(Icons.edit_rounded, size: 16.sp, color: Theme.of(context).colorScheme.primary),
                                  ),
                                ),
                              ],
                            ),
                            if (email.isNotEmpty)
                              Text(email,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  overflow: TextOverflow.ellipsis),
                            SizedBox(height: 4.h),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _obscureUserId ? 'ID: ••••••••-••••-••••-••••' : 'ID: $userId',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _obscureUserId = !_obscureUserId;
                                    });
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.only(left: 8.0.w),
                                    child: Icon(
                                      _obscureUserId ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                      size: 16.sp,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 20.h),



                // ── Device info ────────────────────────────────────────────
                Builder(
                  builder: (context) {
                    final activeDevice = store.activeDevice;
                    if (activeDevice == null) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionLabel('Connected Device'),
                        SizedBox(height: 8.h),
                        GlassCard(
                          child: Row(
                            children: [
                              Icon(Icons.device_hub_rounded, color: kNeonCyan, size: 28.sp),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeDevice.id,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700, fontSize: 14.sp),
                                    ),
                                    Text(
                                      '${activeDevice.sensorCount} sensor(s)',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              NeonBadge(
                                label: activeDevice.isConfigured ? 'READY' : 'SETUP',
                                color: activeDevice.isConfigured ? kHealthGood : kHealthWarn,
                              ),
                              SizedBox(width: 8.w),
                              IconButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Taring scale...')),
                                  );
                                  store.tareDevice(activeDevice.id);
                                },
                                icon: Icon(Icons.scale_rounded, size: 20.sp),
                                tooltip: 'Tare Scale',
                                style: IconButton.styleFrom(
                                  backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.black12,
                                  padding: EdgeInsets.all(8.w),
                                  minimumSize: Size(36.w, 36.w),
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                onSelected: (value) {
                                  if (value == 'unpair') {
                                    _confirmUnpair(context, store, activeDevice.id);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'unpair',
                                    child: Text('Unpair Device', style: TextStyle(color: kNeonRed)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                ),
                SizedBox(height: 20.h),

                // ── Settings ───────────────────────────────────────────────
                const _SectionLabel('Settings'),
                SizedBox(height: 8.h),
                GlassmorphicContainer(
                  width: double.infinity,
                  height: 380.h,
                  borderRadius: 20.r,
                  blur: 20,
                  alignment: Alignment.center,
                  border: 1,
                  linearGradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      isDark ? Colors.white.withAlpha(40) : Colors.black.withAlpha(15),
                      isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
                    ],
                    stops: const [0.1, 1],
                  ),
                  borderGradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      isDark ? Colors.white.withAlpha(100) : Colors.black.withAlpha(30),
                      isDark ? Colors.white.withAlpha(20) : Colors.black.withAlpha(5),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _SettingsTile(
                        icon: store.themeMode == ThemeMode.system
                            ? Icons.settings_brightness
                            : (store.themeMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
                        label: 'Theme',
                        trailing: Text(
                          store.themeMode == ThemeMode.system 
                              ? 'System' 
                              : (store.themeMode == ThemeMode.dark ? 'Dark' : 'Light'),
                          style: const TextStyle(color: kNeonViolet, fontWeight: FontWeight.w600),
                        ),
                        onTap: store.cycleTheme,
                      ),
                      Divider(height: 0, color: Theme.of(context).dividerColor),
                      _SettingsTile(
                        icon: Icons.notifications_outlined,
                        label: 'Push Notifications',
                        trailing: SizedBox(
                          width: 54.w,
                          height: 30.h,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15.r),
                              gradient: store.userSettings.pushEnabled
                                  ? const LinearGradient(colors: [kNeonViolet, kNeonCyan])
                                  : LinearGradient(colors: [Colors.grey.withAlpha(50), Colors.grey.withAlpha(50)]),
                              boxShadow: store.userSettings.pushEnabled
                                  ? [
                                      BoxShadow(
                                        color: kNeonViolet.withAlpha(100),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      )
                                    ]
                                  : null,
                            ),
                            child: AnimatedAlign(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOutBack,
                              alignment: store.userSettings.pushEnabled ? Alignment.centerRight : Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.all(4.0.w),
                                child: Container(
                                  width: 22.w,
                                  height: 22.w,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        onTap: () {
                          store.updateSettings(pushEnabled: !store.userSettings.pushEnabled);
                        },
                      ),

                      Divider(height: 0, color: Theme.of(context).dividerColor),
                      _SettingsTile(
                        icon: Icons.lock_outline_rounded,
                        label: 'Account Security',
                        onTap: () {},
                      ),
                      Divider(height: 0, color: Theme.of(context).dividerColor),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        label: 'Privacy & Data',
                        onTap: () {},
                      ),
                      Divider(height: 0, color: Theme.of(context).dividerColor),
                      _SettingsTile(
                        icon: Icons.help_outline_rounded,
                        label: 'Help & Support',
                        onTap: () {},
                      ),
                      Divider(height: 0, color: Theme.of(context).dividerColor),
                      _SettingsTile(
                        icon: Icons.wifi,
                        label: 'Update WiFi Creditionals',
                        onTap: () {},
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 20.h),

                Center(
                  child: Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.5) ?? Colors.grey,
                      fontSize: 12.sp,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

                SizedBox(height: 32.h),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, KitchenStore store) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              store.signOut();
            },
            style: FilledButton.styleFrom(backgroundColor: kNeonRed),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _confirmUnpair(BuildContext context, KitchenStore store, String deviceId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Unpair Device'),
        content: const Text('Are you sure you want to unpair this KitchenOS device? You will lose real-time monitoring until you pair it again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              store.unpairDevice(deviceId);
            },
            style: FilledButton.styleFrom(backgroundColor: kNeonRed),
            child: const Text('Unpair'),
          ),
        ],
      ),
    );
  }

  void _editUserName(BuildContext context, KitchenStore store, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile Name'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Enter your new name',
            filled: true,
            fillColor: Colors.grey.withValues(alpha: 0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != currentName) {
                Navigator.pop(ctx);
                await store.auth.updateName(newName);
              } else {
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
      );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Icon(icon, color: kNeonViolet, size: 22.sp),
          title: Text(label),
          trailing: trailing ?? Icon(Icons.chevron_right, size: 18.sp),
          onTap: onTap,
          dense: true,
        ),
      );
}


