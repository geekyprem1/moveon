import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../rie/domain/models/healing_score.dart';
import '../../rie/domain/models/recovery_stage.dart';
import '../../../providers/providers.dart';

class NotificationService {
  final Ref _ref;
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static bool _reengagementScheduled = false;

  NotificationService(this._ref);

  /// Initialize Notifications (FCM + Local)
  Future<void> init() async {
    // 1. Initialize Timezones
    tz.initializeTimeZones();

    // 2. Initialize Local Notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _handlePayload(response.payload!);
        }
      },
    );

    // 3. Setup FCM handlers
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      // Handle foreground message
      if (message.notification != null) {
        _showForegroundNotification(message.notification!);
      }
    });

    // Handle launch notification payload
    try {
      final NotificationAppLaunchDetails? launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final payload = launchDetails.notificationResponse?.payload;
        if (payload != null) {
          _handlePayload(payload);
        }
      }
    } catch (_) {}

    // 4. Schedule Re-engagement if user is logged in
    try {
      if (FirebaseAuth.instance.currentUser != null && !_reengagementScheduled) {
        await scheduleReengagementNotifications();
        _reengagementScheduled = true;
      }
    } catch (_) {}
  }

  void _handlePayload(String payload) {
    AppTab? tab;
    switch (payload) {
      case 'dashboard':
        tab = AppTab.dashboard;
        break;
      case 'coach':
        tab = AppTab.coach;
        break;
      case 'insights':
        tab = AppTab.insights;
        break;
    }
    if (tab != null) {
      _ref.read(activeTabProvider.notifier).state = tab;
    }
  }

  /// Request permissions for iOS and Android 13+
  Future<void> requestPermissions() async {
    // FCM Permissions
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Local notifications iOS permission request
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    // Local notifications Android 13+ permission request
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Show a foreground push notification as a local notification
  Future<void> _showForegroundNotification(RemoteNotification notification) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'fcm_default_channel',
      'Alerts',
      channelDescription: 'FCM push notification delivery channel',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      platformDetails,
    );
  }

  /// Schedule Daily Reminders
  Future<void> scheduleDailyReminders() async {
    // Cancel existing daily scheduled notifications to avoid duplicates (do NOT call cancelAll to preserve RIE/re-engagement)
    await _localNotifications.cancel(101);
    await _localNotifications.cancel(102);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'daily_reminders_channel',
      'Daily Reminders',
      channelDescription: 'Channel for daily recovery reminder alerts',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    // 1. Mood Reminder: 8:00 PM (20:00)
    await _localNotifications.zonedSchedule(
      101,
      'How are you feeling today?',
      'Take a moment to check in with your emotions.',
      _nextInstanceOfTime(20, 0),
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'dashboard',
    );

    // 2. Task Reminder: 9:00 AM (09:00)
    await _localNotifications.zonedSchedule(
      102,
      'Ready for your healing tasks?',
      'Completing small goals builds your streak and helps you recover.',
      _nextInstanceOfTime(9, 0),
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'dashboard',
    );

    // Reschedule re-engagement notifications as well
    await scheduleReengagementNotifications();
  }

  /// Schedule Re-engagement Alerts (24h, 72h, 7d)
  Future<void> scheduleReengagementNotifications() async {
    try {
      await _localNotifications.cancel(201);
      await _localNotifications.cancel(202);
      await _localNotifications.cancel(203);

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'reengagement_channel',
        'Re-engagement Alerts',
        channelDescription: 'Reminders to log in and continue recovery when inactive',
        importance: Importance.max,
        priority: Priority.high,
      );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

      // 24h reminder
      await _localNotifications.zonedSchedule(
        201,
        'Your daily check-in is waiting',
        'Take a moment to record your mood and maintain your streak.',
        now.add(const Duration(hours: 24)),
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'dashboard',
      );

      // 72h reminder
      await _localNotifications.zonedSchedule(
        202,
        'Small steps build progress',
        'It has been 3 days. Reconnect with your healing path.',
        now.add(const Duration(hours: 72)),
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'dashboard',
      );

      // 7d reminder
      await _localNotifications.zonedSchedule(
        203,
        'Your healing journey matters',
        'A week of progress awaits. Let\'s review your insights.',
        now.add(const Duration(days: 7)),
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'dashboard',
      );
    } catch (_) {}
  }

  /// Helper to calculate the next occurrence of a specific time
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  /// Schedule RIE-powered contextual notifications based on current snapshot.
  /// Called after each successful RIE recalculation.
  Future<void> scheduleRIENotifications({
    required HealingTrend trend,
    required HealingMomentum momentum,
    required RecoveryStage stage,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'rie_insights_channel',
        'Recovery Insights',
        channelDescription: 'Personalized notifications from your Recovery Intelligence Engine',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      );
      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      // Cancel existing RIE notifications to avoid duplicates
      await _localNotifications.cancel(301);
      await _localNotifications.cancel(302);
      await _localNotifications.cancel(303);
      await _localNotifications.cancel(304);
      await _localNotifications.cancel(305);

      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

      // 301: Improving trend
      if (trend == HealingTrend.improving) {
        await _localNotifications.zonedSchedule(
          301,
          'Your healing is moving forward ✨',
          'Your healing score improved this week. Keep the momentum going.',
          now.add(const Duration(hours: 4)),
          platformDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'insights',
        );
      }

      // 303: Momentum rising
      if (momentum == HealingMomentum.rising) {
        await _localNotifications.zonedSchedule(
          303,
          'Your momentum is rising 🔥',
          'Something is working. Your recovery is accelerating.',
          now.add(const Duration(hours: 6)),
          platformDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'insights',
        );
      }

      // 305: Stage-specific daily message at 8 PM
      final stageMessage = _stageMessage(stage);
      await _localNotifications.zonedSchedule(
        305,
        stageMessage.$1,
        stageMessage.$2,
        _nextInstanceOfTime(20, 0),
        platformDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'coach',
      );
    } catch (_) {}
  }

  /// Returns (title, body) for stage-specific notification.
  (String, String) _stageMessage(RecoveryStage stage) {
    switch (stage) {
      case RecoveryStage.shock:
        return ('Be gentle with yourself today', 'What you are feeling is real. You do not have to rush this.');
      case RecoveryStage.withdrawal:
        return ('One more day', 'Every day you hold is a day you are healing. You are stronger than the urge.');
      case RecoveryStage.rumination:
        return ('Your thoughts are not facts', 'You are processing deeply. That takes courage. Breathe.');
      case RecoveryStage.acceptance:
        return ('You are finding your footing', 'The pain is becoming wisdom. You are growing.');
      case RecoveryStage.rebuilding:
        return ('Keep building', 'Every small action today is part of your new chapter.');
      case RecoveryStage.freedom:
        return ('You earned this', 'You have come so far. This feeling of peace is yours.');
    }
  }
}
