import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'reev_points_channel',
    'REEV Points Bildirimleri',
    description: 'Uygulama bildirimleri',
    importance: Importance.high,
  );

  static bool _initialized = false;
  static int? _currentUserId;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings = AndroidInitializationSettings('launcher_icon');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _localNotifications.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      final messaging = FirebaseMessaging.instance;

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageOpenedApp(initialMessage);
      }

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen(_onTokenRefresh);

      _initialized = true;
      print('NotificationService initialized');
    } catch (e) {
      print('NotificationService init error: $e');
    }
  }

  /// Kullanıcı giriş yaptığında veya oturum açıkken çağrılır.
  /// FCM token'ını alıp backend'e kaydeder.
  static Future<void> registerTokenForUser(int userId) async {
    if (kIsWeb) return;
    _currentUserId = userId;
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendTokenToBackend(userId, token);
      }
    } catch (e) {
      print('FCM token error: $e');
    }
  }

  static Future<void> _sendTokenToBackend(int userId, String token) async {
    try {
      final platform =
          defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await ApiService().post('/api/fcm-token', data: {
        'user_id': userId,
        'token': token,
        'platform': platform,
      });
    } catch (e) {
      print('FCM token register error: $e');
    }
  }

  static void _onTokenRefresh(String token) {
    final userId = _currentUserId;
    if (userId != null && token.isNotEmpty) {
      _sendTokenToBackend(userId, token);
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;
    _localNotifications.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'reev_points_channel',
          'REEV Points Bildirimleri',
          channelDescription: 'Uygulama bildirimleri',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'launcher_icon',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['type'] == 'announcement'
          ? 'announcement:${message.data['announcement_id']}'
          : null,
    );
  }

  static void _handleMessageOpenedApp(RemoteMessage message) {
    // Uygulama açıldığında duyurular dashboard'da zaten listeleniyor
    print('Notification opened: ${message.data}');
  }

  static void _onNotificationTap(NotificationResponse response) {
    print('Local notification tapped: ${response.payload}');
  }
}
