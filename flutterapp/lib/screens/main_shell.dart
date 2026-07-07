import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import 'tabs/home_tab.dart';
import 'tabs/health_tab.dart';
import 'tabs/inventory_tab.dart';
import 'tabs/activity_tab.dart';
import 'tabs/profile_tab.dart';
import 'package:animations/animations.dart';

import 'onboarding_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  static const _tabs = [
    _TabItem(icon: Icons.home_outlined,         activeIcon: Icons.home_rounded,          label: 'Home'),
    _TabItem(icon: Icons.favorite_border,        activeIcon: Icons.favorite_rounded,      label: 'Health'),
    _TabItem(icon: Icons.inventory_2_outlined,   activeIcon: Icons.inventory_2_rounded,   label: 'Pantry'),
    _TabItem(icon: Icons.timeline_outlined,      activeIcon: Icons.timeline,              label: 'Activity'),
    _TabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded,        label: 'Profile'),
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
    final store = context.watch<KitchenStore>();
    final notifCount = store.unreadCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final navBg = isDark ? kFigmaDarkCard : kFigmaWhite;
    final navBorder = isDark ? kFigmaDarkLine : kFigmaLine;

    // Check if onboarding needs to be shown, hiding the bottom tab completely
    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty && !store.onboardingBypassed) {
        return const OnboardingScreen();
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: PageTransitionSwitcher(
          duration: const Duration(milliseconds: 280),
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
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(
            top: BorderSide(color: navBorder, width: 1),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: kFigmaCharcoal.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final item = _tabs[i];
                final isActive = _tab == i;
                final showBadge = i == 0 && notifCount > 0;

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => _tab = i);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Icon with optional badge
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Icon background pill when active
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? kFigmaTerracotta.withValues(alpha: 0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    isActive ? item.activeIcon : item.icon,
                                    key: ValueKey(isActive),
                                    color: isActive
                                        ? kFigmaTerracotta
                                        : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                                    size: 22,
                                  ),
                                ),
                              ),
                              if (showBadge)
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: const BoxDecoration(
                                      color: kFigmaDanger,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$notifCount',
                                        style: GoogleFonts.workSans(
                                          color: kFigmaWhite,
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
                            style: GoogleFonts.workSans(
                              fontSize: 10,
                              fontWeight: isActive
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isActive
                                  ? kFigmaTerracotta
                                  : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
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
  final String label;

  const _TabItem(
      {required this.icon, required this.activeIcon, required this.label});
}
