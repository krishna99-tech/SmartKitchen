import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../widgets/kitchen_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (store.notifications.isNotEmpty)
            TextButton(
              onPressed: store.clearNotifications,
              child: const Text('Clear All', style: TextStyle(color: kTextSecDark)),
            ),
        ],
      ),
      body: store.notifications.isEmpty
          ? const Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: kTextSecDark, fontSize: 16),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: store.notifications.length,
              itemBuilder: (context, i) {
                final n = store.notifications[i];
                return NotifTile(
                  notif: n,
                  onDismiss: () => store.removeNotification(n.id),
                );
              },
            ),
    );
  }
}
