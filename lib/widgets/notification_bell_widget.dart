import 'dart:async';
import 'package:flutter/material.dart';
import '../screens/notifications_inbox_screen.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class NotificationBellWidget extends StatefulWidget {
  const NotificationBellWidget({super.key});

  @override
  State<NotificationBellWidget> createState() => _NotificationBellWidgetState();
}

class _NotificationBellWidgetState extends State<NotificationBellWidget> {
  final NotificationService _notificationService = NotificationService();
  StreamSubscription<int>? _subscription;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _subscription = _notificationService.unreadCountStream.listen((count) {
      if (mounted) setState(() => _unreadCount = count);
    });
    _notificationService.refreshUnreadCount();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _openNotificationsInbox() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (ctx) => const NotificationsInboxScreen()),
    ).then((_) {
      _notificationService.refreshUnreadCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none, color: AppTheme.textPrimary, size: 22),
          onPressed: _openNotificationsInbox,
          tooltip: 'Notifications',
        ),
        if (_unreadCount > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppTheme.errorText,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Center(
                child: Text(
                  _unreadCount > 99 ? '99+' : '$_unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
