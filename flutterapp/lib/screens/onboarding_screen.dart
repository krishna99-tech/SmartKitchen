import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';
import '../widgets/pairing_widget.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 4;

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    } else {
      Navigator.of(context).pushReplacementNamed('/');
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaCream,
      body: SafeArea(
        child: Column(
          children: [
            // ── Progress bar ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    GestureDetector(
                      onTap: _prevPage,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Icon(Icons.arrow_back_rounded,
                            size: 20,
                            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                      ),
                    ),
                  Expanded(
                    child: Row(
                      children: List.generate(_totalPages, (i) {
                        final isActive = i <= _currentPage;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 4,
                            margin: EdgeInsets.only(right: i < _totalPages - 1 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? kFigmaTerracotta
                                  : (isDark ? kFigmaDarkLine : kFigmaLine),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                      '${_currentPage + 1}/$_totalPages',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) {
                  setState(() => _currentPage = i);
                  if (i == 2) {
                    Future.delayed(const Duration(seconds: 3), () {
                      if (mounted && _currentPage == 2) {
                        _nextPage();
                      }
                    });
                  }
                },
                children: [
                  _buildWelcomeStep(),
                  _buildConnectStep(),
                  _buildWifiStep(),
                  _buildSuccessStep(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          // Hero icon
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: kFigmaTerracotta,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: kFigmaTerracotta.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.kitchen_rounded, color: kFigmaWhite, size: 36),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

          const SizedBox(height: 32),

          Text(
            'Welcome to',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
            ),
          ).animate().fade(delay: 100.ms, duration: 400.ms),

          Text(
            'KitchenOS',
            style: GoogleFonts.fraunces(
              fontSize: 42,
              fontWeight: FontWeight.w700,
              color: kFigmaTerracotta,
              letterSpacing: -1,
              height: 1.05,
            ),
          ).animate().fade(delay: 150.ms).slideY(begin: 0.1),

          const SizedBox(height: 20),

          Text(
            'Your smart kitchen awaits. Let\'s get your scale connected and pantry organised.',
            style: GoogleFonts.workSans(
              fontSize: 15,
              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              height: 1.55,
            ),
          ).animate().fade(delay: 200.ms, duration: 400.ms),

          const Spacer(),

          FigmaPrimaryButton(
            text: 'Get Started',
            onPressed: _nextPage,
            icon: Icons.arrow_forward_rounded,
          ).animate().fade(delay: 300.ms).slideY(begin: 0.15),

          const SizedBox(height: 12),

          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pushReplacementNamed('/'),
              child: Text(
                'Skip for now',
                style: GoogleFonts.workSans(
                  fontWeight: FontWeight.w600,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectStep() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final store = context.watch<KitchenStore>();
    final bool isConnected = store.activeDevice != null;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(isConnected ? 'Device Connected!' : 'Connect Appliances',
              style: GoogleFonts.fraunces(
                fontSize: 28, fontWeight: FontWeight.w600,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              )),
          const SizedBox(height: 8),
          Text(isConnected ? 'Your smart kitchen is expanding.' : 'Select the devices you want to set up.',
              style: GoogleFonts.workSans(
                fontSize: 15,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              )),
          const SizedBox(height: 28),

          // Device card
          FigmaCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: (isConnected ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(isConnected ? Icons.check_circle_rounded : Icons.scale_rounded,
                      color: isConnected ? kFigmaSage : kFigmaTerracotta, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isConnected ? store.activeDevice!.id : 'Smart Pantry Scale',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600, fontSize: 15,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          )),
                      const SizedBox(height: 2),
                      Text(isConnected ? 'Successfully paired' : 'Ready to connect',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: isConnected ? kFigmaSage : kFigmaCharcoalSoft,
                            fontWeight: FontWeight.w500,
                          )),
                    ],
                  ),
                ),
                if (!isConnected) FigmaToggle(value: true, onChanged: (_) {}),
              ],
            ),
          ),

          const Spacer(),

          if (isConnected)
            FigmaPrimaryButton(
              text: 'Continue Setup',
              onPressed: _nextPage,
              icon: Icons.arrow_forward_rounded,
            )
          else
            FigmaPrimaryButton(
              text: 'Scan QR Code',
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const QrPairingSheet(),
                );
              },
              icon: Icons.qr_code_scanner_rounded,
            ),

          const SizedBox(height: 12),
          if (!isConnected)
            Center(
              child: TextButton(
                onPressed: _nextPage,
                child: Text(
                  'Skip for now',
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w600,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWifiStep() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Wi-Fi Setup',
              style: GoogleFonts.fraunces(
                fontSize: 28, fontWeight: FontWeight.w600,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              )),
          const SizedBox(height: 8),
          Text('Connecting your scale to your network.',
              style: GoogleFonts.workSans(
                fontSize: 15, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              )),
          const Spacer(),
          Center(
            child: Column(
              children: [
                const CircularProgressIndicator(
                  color: kFigmaTerracotta,
                  strokeWidth: 3,
                ),
                const SizedBox(height: 20),
                Text(
                  'Searching for devices...',
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Center(
            child: TextButton(
              onPressed: _nextPage,
              child: Text(
                'Skip for now',
                style: GoogleFonts.workSans(
                  fontWeight: FontWeight.w600,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildSuccessStep() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 60),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: kFigmaSage.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: kFigmaSage.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.check_rounded, color: kFigmaSage, size: 44),
          )
              .animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut)
              .fade(duration: 300.ms),
          const SizedBox(height: 28),
          Text(
            'You\'re all set.',
            style: GoogleFonts.fraunces(
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.8,
            ),
          ).animate().fade(delay: 200.ms).slideY(begin: 0.1),
          const SizedBox(height: 12),
          Text(
            'Your kitchen is now connected. Time to start cooking smart.',
            style: GoogleFonts.workSans(
              fontSize: 15,
              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              height: 1.55,
            ),
          ).animate().fade(delay: 300.ms),
          const Spacer(),
          FigmaPrimaryButton(
            text: 'Go to Dashboard',
            onPressed: _nextPage,
            icon: Icons.home_rounded,
          ).animate().fade(delay: 400.ms).slideY(begin: 0.15),
        ],
      ),
    );
  }
}
