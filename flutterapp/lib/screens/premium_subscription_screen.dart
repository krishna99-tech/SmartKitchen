import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme/colors.dart';
import 'dart:ui';

class PremiumSubscriptionScreen extends StatefulWidget {
  const PremiumSubscriptionScreen({super.key});

  @override
  State<PremiumSubscriptionScreen> createState() => _PremiumSubscriptionScreenState();
}

class _PremiumSubscriptionScreenState extends State<PremiumSubscriptionScreen> {
  int _selectedPlanIndex = 1; // 0 for monthly, 1 for yearly

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaCream,
      body: Stack(
        children: [
          // Background Gradient Orbs
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    kFigmaGold.withValues(alpha: 0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scale(duration: 4.seconds, begin: const Offset(1, 1), end: const Offset(1.2, 1.2)),
          ),
          Positioned(
            bottom: -50,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    kFigmaTerracotta.withValues(alpha: 0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scale(duration: 5.seconds, begin: const Offset(1, 1), end: const Offset(1.3, 1.3)),
          ),
          
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top App Bar area
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaCharcoal : kFigmaWhite,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (isDark ? kFigmaCharcoal : kFigmaCharcoalSoft).withValues(alpha: 0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(Icons.arrow_back_rounded, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                        ),
                      ),
                    ],
                  ),
                ),
                
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Crown Icon
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFFFD700), Color(0xFFFDB931)],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.workspace_premium_rounded, size: 48, color: Colors.white),
                        ).animate().scale(delay: 200.ms, duration: 500.ms, curve: Curves.easeOutBack),
                        
                        const SizedBox(height: 32),
                        
                        Text(
                          'Upgrade to Premium',
                          style: GoogleFonts.fraunces(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: -0.5,
                          ),
                          textAlign: TextAlign.center,
                        ).animate().fade(delay: 300.ms).slideY(begin: 0.2),
                        
                        const SizedBox(height: 12),
                        
                        Text(
                          'Unlock advanced features to take full control of your kitchen experience.',
                          style: GoogleFonts.workSans(
                            fontSize: 16,
                            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ).animate().fade(delay: 400.ms).slideY(begin: 0.2),
                        
                        const SizedBox(height: 48),
                        
                        // Glassmorphic Feature Cards
                        _buildFeatureRow(
                          icon: Icons.person_rounded,
                          title: 'Personalized Profiles',
                          subtitle: 'Full access to edit personal info and tracking.',
                          isDark: isDark,
                        ).animate().fade(delay: 500.ms).slideX(begin: 0.1),
                        
                        const SizedBox(height: 24),
                        
                        _buildFeatureRow(
                          icon: Icons.analytics_rounded,
                          title: 'Advanced Analytics',
                          subtitle: 'Deep insights into your consumption habits.',
                          isDark: isDark,
                        ).animate().fade(delay: 600.ms).slideX(begin: 0.1),
                        
                        const SizedBox(height: 24),
                        
                        _buildFeatureRow(
                          icon: Icons.notifications_active_rounded,
                          title: 'Priority Alerts',
                          subtitle: 'Instant notifications for expiring items and low stock.',
                          isDark: isDark,
                        ).animate().fade(delay: 700.ms).slideX(begin: 0.1),
                        
                        const SizedBox(height: 48),

                        // Subscription Plans
                        Row(
                          children: [
                            Expanded(
                              child: _buildPlanCard(
                                index: 0,
                                title: 'Monthly',
                                price: '\$4.99',
                                duration: '/mo',
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPlanCard(
                                index: 1,
                                title: 'Yearly',
                                price: '\$39.99',
                                duration: '/yr',
                                badgeText: 'SAVE 33%',
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ).animate().fade(delay: 800.ms).slideY(begin: 0.1),
                        
                        const SizedBox(height: 32),
                        
                        // Subscribe Button
                        GestureDetector(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment flow coming soon...')));
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFD700), Color(0xFFFDB931)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'START PRO PLAN',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: kFigmaCharcoal,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ).animate().fade(delay: 900.ms).scale(begin: const Offset(0.9, 0.9)),
                        
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard({
    required int index,
    required String title,
    required String price,
    required String duration,
    String? badgeText,
    required bool isDark,
  }) {
    final isSelected = _selectedPlanIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPlanIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected 
              ? kFigmaGold.withValues(alpha: 0.1) 
              : (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected 
                ? kFigmaGold 
                : (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: kFigmaGold.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ] : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle_rounded, color: kFigmaGold, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: GoogleFonts.fraunces(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, left: 2),
                  child: Text(
                    duration,
                    style: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                    ),
                  ),
                ),
              ],
            ),
            if (badgeText != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: kFigmaTerracotta.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: kFigmaTerracotta,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow({required IconData icon, required String title, required String subtitle, required bool isDark}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kFigmaGold.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: kFigmaGold, size: 24),
              ),
              const SizedBox(width: 16),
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
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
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
      ),
    );
  }
}
