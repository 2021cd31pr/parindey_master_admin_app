import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import 'admin_order_dispatch_screen.dart';
import 'restaurant_applications_screen.dart';
import 'rider_hisab_screen.dart';

class NotificationsInboxScreen extends StatefulWidget {
  const NotificationsInboxScreen({super.key});

  @override
  State<NotificationsInboxScreen> createState() => _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState extends State<NotificationsInboxScreen> {
  final ApiService _apiService = ApiService();
  final NotificationService _notificationService = NotificationService();

  List<AppNotification> _notifications = [];
  bool _isLoading = true;
  bool _isMarkingAllRead = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await _apiService.fetchNotifications(page: 0, size: 40);
      if (mounted) {
        setState(() {
          _notifications = fetched;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markRead(AppNotification notification) async {
    if (!notification.isRead) {
      await _apiService.markNotificationRead(notification.id);
      _notificationService.refreshUnreadCount();
      _loadNotifications();
    }
    _handleNotificationNavigation(notification);
  }

  Future<void> _markAllRead() async {
    setState(() => _isMarkingAllRead = true);
    try {
      await _apiService.markAllNotificationsRead();
      await _notificationService.refreshUnreadCount();
      if (mounted) {
        _loadNotifications();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications marked as read!'), backgroundColor: AppTheme.successText),
        );
      }
    } catch (_) {}
    if (mounted) setState(() => _isMarkingAllRead = false);
  }

  void _handleNotificationNavigation(AppNotification notification) {
    final status = notification.status;
    final orderId = notification.orderId;

    if (orderId != null && orderId.isNotEmpty ||
        status == 'PLACED' ||
        status == 'ACCEPTED' ||
        status == 'RIDER_ASSIGNED' ||
        status == 'READY_FOR_PICKUP' ||
        status == 'OUT_FOR_DELIVERY' ||
        status == 'DELIVERED' ||
        status == 'CANCELLED') {
      Navigator.push(context, MaterialPageRoute(builder: (ctx) => const AdminOrderDispatchScreen()));
    } else if (status == 'APPLICATION_PENDING' || status == 'APPROVED' || status == 'REJECTED') {
      Navigator.push(context, MaterialPageRoute(builder: (ctx) => const RestaurantApplicationsScreen()));
    } else if (status.contains('RIDER') || status.contains('PAYOUT')) {
      Navigator.push(context, MaterialPageRoute(builder: (ctx) => const RiderHisabScreen()));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (ctx) => const AdminOrderDispatchScreen()));
    }
  }

  String _formatShortTimestamp(String isoStr) {
    try {
      final dt = DateTime.parse(isoStr);
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${dt.day}/${dt.month} $hour:$minute $ampm';
    } catch (_) {
      return isoStr.length > 10 ? isoStr.substring(0, 10) : isoStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('NOTIFICATION ALERTS'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0.5,
        actions: [
          TextButton.icon(
            onPressed: _isMarkingAllRead ? null : _markAllRead,
            icon: _isMarkingAllRead
                ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.done_all, size: 16, color: AppTheme.primaryAccent),
            label: const Text('Mark All Read', style: TextStyle(color: AppTheme.primaryAccent, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadNotifications,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent),
                  SizedBox(height: 16),
                  Text('Loading admin alerts inbox...', style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            )
          : RefreshIndicator(
              color: AppTheme.primaryAccent,
              onRefresh: _loadNotifications,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Recent Alerts (${_notifications.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary)),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (_notifications.isEmpty)
                      GlassContainer(
                        borderRadius: 12,
                        padding: const EdgeInsets.all(24),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.notifications_off_outlined, size: 48, color: AppTheme.textSecondary),
                              SizedBox(height: 12),
                              Text('No notification alerts in inbox.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _notifications.length,
                        itemBuilder: (ctx, idx) {
                          final item = _notifications[idx];

                          IconData iconData = Icons.notifications_active;
                          Color iconColor = AppTheme.primaryAccent;

                          if (item.status == 'PLACED' || item.status == 'ACCEPTED') {
                            iconData = Icons.delivery_dining;
                            iconColor = const Color(0xFFD97706);
                          } else if (item.status == 'APPLICATION_PENDING') {
                            iconData = Icons.storefront;
                            iconColor = AppTheme.primaryAccent;
                          } else if (item.status.contains('RIDER')) {
                            iconData = Icons.two_wheeler;
                            iconColor = AppTheme.successText;
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: GlassContainer(
                              borderRadius: 12,
                              padding: const EdgeInsets.all(12),
                              color: item.isRead ? Colors.white : const Color(0xFFEFF6FF),
                              onTap: () => _markRead(item),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: iconColor.withValues(alpha: 0.1),
                                    radius: 18,
                                    child: Icon(iconData, color: iconColor, size: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: TextStyle(
                                                  color: AppTheme.textPrimary,
                                                  fontSize: 13,
                                                  fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (!item.isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                margin: const EdgeInsets.only(left: 6),
                                                decoration: const BoxDecoration(
                                                  color: AppTheme.primaryAccent,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.message,
                                          style: TextStyle(
                                            color: item.isRead ? AppTheme.textSecondary : AppTheme.textPrimary,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatShortTimestamp(item.createdAt),
                                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.chevron_right, size: 18, color: AppTheme.textSecondary),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
