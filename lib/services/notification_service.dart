import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Handling background notification: ${message.messageId}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final ApiService _apiService = ApiService();
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  final _unreadCountController = StreamController<int>.broadcast();
  Stream<int> get unreadCountStream => _unreadCountController.stream;

  Function(Map<String, dynamic> data)? onNotificationTap;
  Function()? onForegroundMessage;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // 1. Android Notification Channel (High Importance)
      const androidChannel = AndroidNotificationChannel(
        'parindey_admin_alerts',
        'Parindey Admin Alerts',
        description: 'High priority alerts for incoming orders, shop applications and riders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          if (response.payload != null && onNotificationTap != null) {
            try {
              // Parse payload data
            } catch (_) {}
          }
        },
      );

      final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(androidChannel);
      }

      // 2. Request Notification Permissions (Android 13+ & iOS)
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('User notification permission status: ${settings.authorizationStatus}');

      // 3. Register FCM Token with Backend
      final fcmToken = await messaging.getToken();
      if (fcmToken != null) {
        await _registerTokenWithBackend(fcmToken);
      }

      messaging.onTokenRefresh.listen((newToken) {
        _registerTokenWithBackend(newToken);
      });

      // 4. Foreground Notifications Listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Got foreground notification: ${message.notification?.title}');

        final notification = message.notification;
        if (notification != null) {
          _localNotifications.show(
            notification.hashCode,
            notification.title ?? 'Admin Alert',
            notification.body ?? '',
            NotificationDetails(
              android: AndroidNotificationDetails(
                androidChannel.id,
                androidChannel.name,
                channelDescription: androidChannel.description,
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: true,
                presentSound: true,
              ),
            ),
          );
        }

        refreshUnreadCount();
        if (onForegroundMessage != null) {
          onForegroundMessage!();
        }
      });

      // 5. App Opened from Notification Handlers
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (onNotificationTap != null) {
          onNotificationTap!(message.data);
        }
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null && onNotificationTap != null) {
        onNotificationTap!(initialMessage.data);
      }

      refreshUnreadCount();
    } catch (e) {
      debugPrint('NotificationService initialization note: $e');
    }
  }

  Future<void> _registerTokenWithBackend(String token) async {
    final deviceType = kIsWeb ? 'WEB' : (defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID');
    await _apiService.registerFcmToken(fcmToken: token, deviceType: deviceType);
  }

  Future<void> refreshUnreadCount() async {
    try {
      final count = await _apiService.fetchNotificationUnreadCount();
      _unreadCountController.add(count);
    } catch (_) {}
  }

  void dispose() {
    _unreadCountController.close();
  }
}
