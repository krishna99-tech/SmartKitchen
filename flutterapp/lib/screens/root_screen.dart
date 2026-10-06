import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import 'main_shell.dart';
import 'splash_screen.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool _animationDone = false;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    final store = context.read<KitchenStore>();
    
    // Run the boot sequence and the minimum splash screen time concurrently
    await Future.wait([
      if (!store.bootDone) store.boot(),
      Future.delayed(const Duration(milliseconds: 2400)),
    ]);
    
    if (mounted) {
      setState(() {
        _animationDone = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    // Show splash screen until both the minimum animation time and boot sequence are complete
    if (!store.bootDone || !_animationDone) {
      return const SplashScreen(); // Just use our animated splash widget as a normal view
    }

    return const AnimatedSwitcher(
      duration: Duration(milliseconds: 400),
      child: MainShell(),
    );
  }
}
