import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';
import '../widgets/pairing_widget.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import 'wifi_provision_screen.dart';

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
      context.read<KitchenStore>().bypassOnboarding();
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
                },
                children: [
                  _buildWelcomeStep(),
                  _buildWifiStep(),
                  _buildConnectStep(),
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

          Expanded(
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Node (Phone)
                  _buildConnectionNode(
                    icon: Icons.smartphone_rounded,
                    color: isConnected ? kFigmaSage : kFigmaCharcoalSoft,
                    isPulsing: false,
                  ),
                  
                  // Connection Line 1
                  _buildConnectionLine(isConnected),

                  // Action Node (QR)
                  _buildConnectionNode(
                    icon: isConnected ? Icons.check_circle_outline_rounded : Icons.qr_code_scanner_rounded,
                    color: isConnected ? kFigmaSage : kFigmaTerracotta,
                    isPulsing: !isConnected,
                  ),
                  
                  // Connection Line 2
                  _buildConnectionLine(isConnected),

                  // Hardware Node (Kitchen/Scale)
                  _buildConnectionNode(
                    icon: Icons.kitchen_rounded,
                    color: isConnected ? kFigmaSage : kFigmaCharcoalSoft,
                    isPulsing: false,
                  ),
                ],
              ),
            ),
          ),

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
          Text('Connect your smart scale securely via Bluetooth.',
              style: GoogleFonts.workSans(
                fontSize: 15, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              )),
          Expanded(
            child: Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: kFigmaTerracotta.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: kFigmaTerracotta.withValues(alpha: 0.15),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.wifi_rounded,
                  size: 64,
                  color: kFigmaTerracotta,
                ),
              ).animate(onPlay: (controller) => controller.repeat(reverse: true))
               .scale(begin: const Offset(0.95, 0.95), end: const Offset(1.05, 1.05), duration: 1500.ms, curve: Curves.easeInOut)
               .fade(begin: 0.8, end: 1.0, duration: 1500.ms),
            ),
          ),
          FigmaPrimaryButton(
            text: 'Set up Wi-Fi via Bluetooth',
            onPressed: () async {
              final result = await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const WifiProvisionScreen(),
                ),
              );
              if (result == true) {
                _nextPage();
              }
            },
            icon: Icons.bluetooth_rounded,
          ),
          const SizedBox(height: 12),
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
          Expanded(
            child: Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: kFigmaSage.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: kFigmaSage.withValues(alpha: 0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: kFigmaSage.withValues(alpha: 0.15),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 64,
                  color: kFigmaSage,
                ),
              ).animate()
               .scale(begin: const Offset(0.5, 0.5), duration: 600.ms, curve: Curves.elasticOut)
               .fade(duration: 400.ms),
            ),
          ),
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
  Widget _buildConnectionNode({required IconData icon, required Color color, required bool isPulsing}) {
    final node = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: isPulsing
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.15),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: 28, color: color),
    );

    if (isPulsing) {
      return node
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .scale(
              begin: const Offset(0.95, 0.95),
              end: const Offset(1.05, 1.05),
              duration: 1200.ms,
              curve: Curves.easeInOut)
          .fade(begin: 0.8, end: 1.0, duration: 1200.ms);
    }
    return node;
  }

  Widget _buildConnectionLine(bool isConnected) {
    return Container(
      width: 32,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: (isConnected ? kFigmaSage : kFigmaLine).withValues(alpha: 0.6),
    );
  }
}
