import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../widgets/kitchen_widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (store.notifications.isNotEmpty)
            TextButton(
              onPressed: store.clearNotifications,
              child: Text('Clear All', style: TextStyle(color: isDark ? kTextSecDark : kTextSecLight)),
            ),
        ],
      ),
      body: store.notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 64.sp,
                    color: isDark ? kTextSecDark.withValues(alpha: 0.5) : kTextSecLight.withValues(alpha: 0.5),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'No notifications yet',
                    style: TextStyle(color: isDark ? kTextSecDark : kTextSecLight, fontSize: 16.sp),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.symmetric(vertical: 8.h),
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
