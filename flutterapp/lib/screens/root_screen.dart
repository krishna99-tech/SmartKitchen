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

class _RootScreenState extends State<RootScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final store = context.read<KitchenStore>();
      if (!store.bootDone) await store.boot();
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    if (!store.bootDone) {
      // Minimal loading — native splash already handled the branding
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(
          child: CircularProgressIndicator(
            color: kFigmaTerracotta,
            strokeWidth: 2,
          ),
        ),
      );
    }

    return const AnimatedSwitcher(
      duration: Duration(milliseconds: 350),
      child: MainShell(key: ValueKey('shell')),
    );
  }
}
