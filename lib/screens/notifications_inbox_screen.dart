import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dark_loading_widgets.dart';
import '../widgets/glass_container.dart';
import '../widgets/web_responsive_layout.dart';
import 'admin_order_dispatch_screen.dart';
import 'restaurant_applications_screen.dart';
import 'rider_hisab_screen.dart';

class NotificationsInboxScreen extends StatefulWidget {
  final bool embedded;

  const NotificationsInboxScreen({super.key, this.embedded = false});

  @override
  State<NotificationsInboxScreen> createState() => _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState extends State<NotificationsInboxScreen> {
  final ApiService _apiService = ApiService();
  final NotificationService _notificationService = NotificationService();

  List<AppNotification> _notifications = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isMarkingAllRead = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (_notifications.isEmpty) {
      setState(() => _isLoading = true);
    } else {
      setState(() => _isRefreshing = true);
    }

    try {
      final fetched = await _apiService.fetchNotifications(page: 0, size: 40);
      if (mounted) {
        setState(() {
          _notifications = fetched;
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
      }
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
        await _loadNotifications();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('All notifications marked as read!'), backgroundColor: AppTheme.successText),
          );
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isMarkingAllRead = false);
  }

  void _handleNotificationNavigation(AppNotification notification) {
    final status = notification.status;
    final orderId = notification.orderId;

    if ((orderId != null && orderId.isNotEmpty) ||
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

  Widget _buildBody() {
    return Column(
      children: [
        if (widget.embedded)
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 24, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceColor,
                  border: Border(bottom: BorderSide(color: AppTheme.borderLight)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.notifications_active, color: AppTheme.secondaryAccent, size: 22),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('NOTIFICATION ALERTS', style: TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
                            if (!compact)
                              const Text('Live order events, shop onboarding requests & rider payout alerts', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: _isMarkingAllRead ? null : _markAllRead,
                          icon: _isMarkingAllRead
                              ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondaryAccent))
                              : const Icon(Icons.done_all, size: 16, color: AppTheme.secondaryAccent),
                          label: Text(compact ? 'Read All' : 'Mark All Read', style: const TextStyle(color: AppTheme.secondaryAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
                          onPressed: _loadNotifications,
                          tooltip: 'Refresh',
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        TopSyncProgressBar(active: _isRefreshing, label: 'Refreshing notifications...'),
        Expanded(
          child: _isLoading && _notifications.isEmpty
              ? const DarkPulseLoader(
                  message: 'Loading alert inbox...',
                  subMessage: 'Syncing platform notifications',
                )
              : RefreshIndicator(
                  color: AppTheme.secondaryAccent,
                  backgroundColor: AppTheme.surfaceColor,
                  onRefresh: _loadNotifications,
                  child: _notifications.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('No notification alerts yet.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
                          ],
                        )
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: WebPageBody(
                            child: ResponsiveGrid(
                              maxColumns: 2,
                              children: _notifications.map((item) {
                                final isRead = item.isRead;
                                return GlassContainer(
                                  borderRadius: 14,
                                  padding: const EdgeInsets.all(14),
                                  color: isRead ? AppTheme.surfaceColor : AppTheme.infoBg.withValues(alpha: 0.6),
                                  borderColor: isRead ? AppTheme.borderLight : AppTheme.primaryAccent.withValues(alpha: 0.5),
                                  onTap: () => _markRead(item),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: isRead ? AppTheme.surfaceElevated : AppTheme.primaryAccent.withValues(alpha: 0.25),
                                        child: Icon(
                                          Icons.notifications,
                                          size: 18,
                                          color: isRead ? AppTheme.textSecondary : AppTheme.secondaryAccent,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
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
                                                      fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  _formatShortTimestamp(item.createdAt),
                                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.message,
                                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildBody();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('NOTIFICATION ALERTS'),
        backgroundColor: AppTheme.surfaceColor,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          TextButton.icon(
            onPressed: _isMarkingAllRead ? null : _markAllRead,
            icon: _isMarkingAllRead
                ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondaryAccent))
                : const Icon(Icons.done_all, size: 16, color: AppTheme.secondaryAccent),
            label: const Text('Mark All Read', style: TextStyle(color: AppTheme.secondaryAccent, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadNotifications,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}