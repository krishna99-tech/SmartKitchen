import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';
import 'package:flutter_animate/flutter_animate.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedCategory = 'All';

  final List<({String label, IconData icon})> _categories = const [
    (label: 'All',        icon: Icons.apps_rounded),
    (label: 'Energy',     icon: Icons.bolt_rounded),
    (label: 'Appliances', icon: Icons.kitchen_rounded),
    (label: 'Groceries',  icon: Icons.shopping_basket_outlined),
    (label: 'Recipes',    icon: Icons.restaurant_outlined),
  ];

  // Maps category to icon + colour for notification tiles
  IconData _notifIcon(String category) {
    return switch (category) {
      'Energy'     => Icons.bolt_rounded,
      'Appliances' => Icons.kitchen_rounded,
      'Groceries'  => Icons.shopping_basket_outlined,
      'Recipes'    => Icons.restaurant_outlined,
      _            => Icons.info_outline_rounded,
    };
  }

  Color _notifColor(String category) {
    return switch (category) {
      'Energy'     => kFigmaGold,
      'Appliances' => kFigmaTerracotta,
      'Groceries'  => kFigmaDanger,
      'Recipes'    => kFigmaSage,
      _            => kFigmaCharcoalSoft,
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final notifs = store.notifications;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded,
              color: isDark ? kFigmaWhite : kFigmaCharcoal),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifications',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (notifs.isNotEmpty)
            TextButton(
              onPressed: store.clearNotifications,
              child: Text(
                'Clear all',
                style: GoogleFonts.workSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: kFigmaDanger,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Filter Chips ───────────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: _categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FigmaFilterChip(
                    label: cat.label,
                    icon: cat.icon,
                    isActive: _selectedCategory == cat.label,
                    onTap: () =>
                        setState(() => _selectedCategory = cat.label),
                  ),
                );
              }).toList(),
            ),
          ),

          // ── List ────────────────────────────────────────────────────────
          Expanded(
            child: notifs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaDarkElevated : kFigmaCream2,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: isDark ? kFigmaDarkLine : kFigmaLine),
                          ),
                          child: Icon(Icons.notifications_off_outlined,
                              size: 36,
                              color: isDark ? kFigmaCream2 : kFigmaLine),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'You\'re all caught up!',
                          style: GoogleFonts.fraunces(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'No notifications yet.',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: notifs.length,
                    itemBuilder: (context, i) {
                      final n = notifs[i];
                      final isUnread = i < 2;
                      // Use hash of ID for stable mock category so it doesn't change on delete
                      final hash = n.id.hashCode.abs();
                      final mockCat = _categories[(hash % (_categories.length - 1)) + 1]; // +1 to skip 'All'
                      final color = _notifColor(mockCat.label);
                      final icon = _notifIcon(mockCat.label);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Dismissible(
                          key: Key(n.id),
                          onDismissed: (_) => store.removeNotification(n.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 24),
                            decoration: BoxDecoration(
                              color: kFigmaDanger,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.delete_outline_rounded,
                                color: kFigmaWhite),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? kFigmaDarkCard : kFigmaWhite,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isUnread
                                    ? kFigmaTerracotta.withValues(alpha: 0.3)
                                    : (isDark ? kFigmaDarkLine : kFigmaLine),
                              ),
                              boxShadow: isDark
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: kFigmaCharcoal
                                            .withValues(alpha: 0.04),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: color.withValues(alpha: 0.25)),
                                  ),
                                  child: Icon(icon, color: color, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              n.title.isNotEmpty
                                                  ? n.title
                                                  : mockCat.label,
                                              style: GoogleFonts.workSans(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: isDark
                                                    ? kFigmaWhite
                                                    : kFigmaCharcoal,
                                              ),
                                            ),
                                          ),
                                          if (isUnread)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                color: kFigmaTerracotta,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        n.body.isNotEmpty
                                            ? n.body
                                            : 'Tap to view details',
                                        style: GoogleFonts.workSans(
                                          fontSize: 13,
                                          color: isDark
                                              ? kFigmaCream2
                                              : kFigmaCharcoalSoft,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color:
                                                  isDark ? kFigmaDarkElevated : kFigmaCream2,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              mockCat.label,
                                              style: GoogleFonts.workSans(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: color,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Just now',
                                            style: GoogleFonts.workSans(
                                              fontSize: 11,
                                              color: isDark
                                                  ? kFigmaCream2
                                                  : kFigmaCharcoalSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fade(delay: (i * 40).ms).slideY(begin: 0.06),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
