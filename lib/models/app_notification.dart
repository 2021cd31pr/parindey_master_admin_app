class AppNotification {
  final String id;
  final String recipientType;
  final String recipientId;
  final String? orderId;
  final String? restaurantName;
  final String title;
  final String message;
  final String status;
  final bool isRead;
  final String createdAt;

  AppNotification({
    required this.id,
    required this.recipientType,
    required this.recipientId,
    this.orderId,
    this.restaurantName,
    required this.title,
    required this.message,
    required this.status,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? json['notificationId']?.toString() ?? '',
      recipientType: json['recipientType']?.toString() ?? 'ADMIN',
      recipientId: json['recipientId']?.toString() ?? 'MASTER_ADMIN',
      orderId: json['orderId']?.toString() ?? json['data']?['orderId']?.toString(),
      restaurantName: json['restaurantName']?.toString() ?? json['data']?['restaurantName']?.toString(),
      title: json['title']?.toString() ?? json['notification']?['title']?.toString() ?? 'Admin Alert',
      message: json['message']?.toString() ?? json['notification']?['body']?.toString() ?? json['body']?.toString() ?? '',
      status: json['status']?.toString().toUpperCase() ?? json['data']?['status']?.toString().toUpperCase() ?? 'UNREAD',
      isRead: json['isRead'] as bool? ?? json['read'] as bool? ?? false,
      createdAt: json['createdAt']?.toString() ?? json['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }
}

class NotificationUnreadCountResponse {
  final int unreadCount;

  NotificationUnreadCountResponse({required this.unreadCount});

  factory NotificationUnreadCountResponse.fromJson(Map<String, dynamic> json) {
    return NotificationUnreadCountResponse(
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}
