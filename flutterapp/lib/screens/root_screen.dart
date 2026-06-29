import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import 'main_shell.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen>
    with TickerProviderStateMixin {
  late AnimationController _introCtrl;
  late Animation<double>   _introScale;
  late Animation<double>   _introOpacity;

  late AnimationController _breathCtrl;
  late Animation<double>   _breathScale;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
    _introScale   = CurvedAnimation(parent: _introCtrl, curve: Curves.elasticOut);
    _introOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0, 0.5)));

    _breathCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));
    _breathScale = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
    );

    _introCtrl.forward().then((_) {
      if (mounted) _breathCtrl.repeat(reverse: true);
    });

    // Boot the store (restore auth, load data)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final store = context.read<KitchenStore>();
      if (!store.bootDone) await store.boot();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    if (!store.bootDone) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            Center(
              child: ScaleTransition(
                scale: _introScale,
                child: ScaleTransition(
                  scale: _breathScale,
                  child: FadeTransition(
                    opacity: _introOpacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 90, height: 90,
                          decoration: BoxDecoration(
                            gradient: kVioletGradient,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: kNeonViolet.withValues(alpha: 0.5),
                                blurRadius: 30, offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Icon(Icons.kitchen_rounded,
                              color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.white, size: 48), // Kept white because it sits on a vibrant purple gradient
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'KitchenOS',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Smart Kitchen Intelligence',
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 13),
                        ),
                        const SizedBox(height: 40),
                        const SizedBox(
                          width: 24, height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: kNeonViolet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Pioneering Smart Living for India',
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'A smart kitchen application by Ac 2025 Padmi Smart Ventures Pvt. Ltd.',
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const AnimatedSwitcher(
      duration: Duration(milliseconds: 400),
      child: MainShell(key: ValueKey('shell')),
    );
  }
}
