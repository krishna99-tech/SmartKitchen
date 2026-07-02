import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import 'tabs/home_tab.dart';
import 'tabs/health_tab.dart';
import 'tabs/inventory_tab.dart';
import 'tabs/activity_tab.dart';
import 'tabs/profile_tab.dart';
import 'package:animations/animations.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  static const _tabs = [
    _TabItem(icon: Icons.home_outlined,        activeIcon: Icons.home_rounded,         label: 'Home'),
    _TabItem(icon: Icons.favorite_outline,      activeIcon: Icons.favorite_rounded,     label: 'Health'),
    _TabItem(icon: Icons.inventory_2_outlined,  activeIcon: Icons.inventory_2_rounded,  label: 'Inventory'),
    _TabItem(icon: Icons.timeline_outlined,     activeIcon: Icons.timeline,             label: 'Activity'),
    _TabItem(icon: Icons.person_outline_rounded,activeIcon: Icons.person_rounded,       label: 'Profile'),
  ];

  final List<Widget> _pages = const [
    HomeTab(),
    HealthTab(),
    InventoryTab(),
    ActivityTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final store    = context.watch<KitchenStore>();
    final notifCount = store.unreadCount;
    final isDark   = store.themeMode == ThemeMode.dark || 
        (store.themeMode == ThemeMode.system && 
         MediaQuery.of(context).platformBrightness == Brightness.dark);

    return Scaffold(
      backgroundColor: isDark ? kSurface00 : kLightBg,
      body: Container(
        decoration: BoxDecoration(
          color: isDark ? kSurface00 : kLightBg,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF0F1423), 
                    const Color(0xFF161F36), 
                    const Color(0xFF0F1423),
                  ]
                : [
                    const Color(0xFFF0F2FA), 
                    const Color(0xFFEFEFF6), 
                    const Color(0xFFF7F7FA),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Ambient glowing orb top right
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? kNeonViolet.withValues(alpha: 0.06) : kNeonViolet.withValues(alpha: 0.08),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? kNeonViolet.withValues(alpha: 0.06) : kNeonViolet.withValues(alpha: 0.08),
                      blurRadius: 100,
                      spreadRadius: 50,
                    ),
                  ],
                ),
              ),
            ),
            // Ambient glowing orb bottom left
            Positioned(
              bottom: 100,
              left: -150,
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? kNeonCyan.withValues(alpha: 0.04) : kNeonCyan.withValues(alpha: 0.06),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? kNeonCyan.withValues(alpha: 0.04) : kNeonCyan.withValues(alpha: 0.06),
                      blurRadius: 150,
                      spreadRadius: 100,
                    ),
                  ],
                ),
              ),
            ),
            PageTransitionSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation, secondaryAnimation) {
                return FadeThroughTransition(
                  animation: animation,
                  secondaryAnimation: secondaryAnimation,
                  fillColor: Colors.transparent,
                  child: child,
                );
              },
              child: KeyedSubtree(
                key: ValueKey<int>(_tab),
                child: _pages[_tab],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? kSurface01 : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF1E2840) : const Color(0xFFE8E4FF),
            ),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final item    = _tabs[i];
                final isActive = _tab == i;
                final showBadge = i == 4 && notifCount > 0;
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => _tab = i);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? kNeonViolet.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  isActive ? item.activeIcon : item.icon,
                                  key: ValueKey(isActive),
                                  color: isActive ? kNeonViolet : (isDark ? kTextSecDark : kTextSecLight),
                                  size: 22,
                                ),
                              ),
                              if (showBadge)
                                Positioned(
                                  top: -4, right: -4,
                                  child: Container(
                                    width: 16, height: 16,
                                    decoration: const BoxDecoration(
                                      color: kNeonRed,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$notifCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive ? kNeonViolet : (isDark ? kTextSecDark : kTextSecLight),
                            ),
                            child: Text(item.label),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String   label;
  const _TabItem({required this.icon, required this.activeIcon, required this.label});
}
