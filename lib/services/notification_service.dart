import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/pg_model.dart';
import '../screens/common/pg_detail_screen.dart';
import '../utils/constants.dart';
import 'quote_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _pendingPgId;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    tz_data.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (details) {
        final pgId = details.payload;
        if (pgId != null && pgId.isNotEmpty) {
          _openPgDetail(pgId);
        }
      },
    );

    // Request Android 13+ notification permission when available
    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    // Schedule date-specific quotes and sync the Android home-screen widget.
    try {
      final quoteService = QuoteService();
      await quoteService.load();
      final today = quoteService.getTodayQuote();
      await quoteService.syncHomeWidget(today);
      await scheduleDailyQuotes(quoteService);
    } catch (e) {
      debugPrint('Daily quote setup skipped: $e');
    }

    if (AppEnv.isFirebaseReady) {
      await _initFcm();
    }
  }

  Future<void> _initFcm() async {
    final fcm = FirebaseMessaging.instance;
    await fcm.requestPermission(alert: true, badge: true, sound: true);
    await fcm.subscribeToTopic(AppConstants.fcmTopicAllUsers);

    FirebaseMessaging.onMessage.listen((msg) {
      _showLocal(
        msg.notification?.title ?? 'New PG Listed!',
        msg.notification?.body ?? '',
        payload: msg.data['pgId'] as String?,
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      final pgId = msg.data['pgId'] as String?;
      if (pgId != null && pgId.isNotEmpty) {
        _openPgDetail(pgId);
      }
    });

    final initial = await fcm.getInitialMessage();
    final initialPgId = initial?.data['pgId'] as String?;
    if (initialPgId != null && initialPgId.isNotEmpty) {
      _pendingPgId = initialPgId;
    }
  }

  void flushPendingNavigation() {
    if (_pendingPgId != null) {
      final id = _pendingPgId!;
      _pendingPgId = null;
      _openPgDetail(id);
    }
  }

  void _openPgDetail(String pgId) {
    final nav = navigatorKey.currentState;
    if (nav == null) {
      _pendingPgId = pgId;
      return;
    }
    nav.push(
      MaterialPageRoute(builder: (_) => PgDetailScreen(pgId: pgId)),
    );
  }

  Future<void> showNewPgNotification(PgModel pg) async {
    await _showLocal(
      'New PG Listed: ${pg.name}',
      '${pg.rentDisplay} • ${pg.address}',
      payload: pg.id,
    );
  }

  Future<void> _showLocal(String title, String body, {String? payload}) async {
    const androidDetails = AndroidNotificationDetails(
      'pg_finder_channel',
      'PG Finder Updates',
      channelDescription: 'Notifications for new PG listings',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  Future<void> scheduleDailyQuotes(QuoteService quoteService) async {
    final now = tz.TZDateTime.now(tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_quote',
        'Daily Motivation (8 AM)',
        channelDescription: 'Daily motivational quote at 8:00 AM',
        importance: Importance.defaultImportance,
      ),
    );

    // Keep a rolling offline window; each notification uses that date's quote.
    for (var dayOffset = 0; dayOffset < 30; dayOffset++) {
      await _local.cancel(1001 + dayOffset);
    }
    for (var dayOffset = 0; dayOffset < 30; dayOffset++) {
      final date = DateTime(now.year, now.month, now.day + dayOffset);
      final localEightAm = DateTime(
        date.year,
        date.month,
        date.day,
        8,
      );
      final scheduled = tz.TZDateTime.from(localEightAm, tz.local);
      if (dayOffset == 0 && !scheduled.isAfter(now)) {
        continue;
      }

      final quote = quoteService.getTodayQuote(date);
      final id = 1001 + dayOffset;
      try {
        await _local.zonedSchedule(
          id,
          'Daily Motivation',
          '"${quote.quote}" — ${quote.author}',
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {
        await _local.zonedSchedule(
          id,
          'Daily Motivation',
          '"${quote.quote}" — ${quote.author}',
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  Future<String?> getToken() async {
    if (!AppEnv.isFirebaseReady) return null;
    return FirebaseMessaging.instance.getToken();
  }
}
