import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    tz.initializeTimeZones();

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {},
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // FCM entegrasyonu (mobilde)
    if (!kIsWeb) {
      await _setupFCM();
    }
  }

  /// FCM token al ve Supabase'e kaydet + foreground bildirim dinleyici kur
  Future<void> _setupFCM() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // İzin iste
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      // FCM token'ı al
      final token = await messaging.getToken();
      if (token != null) {
        await _saveFcmToken(token);
      }

      // Token yenilendiğinde güncelle
      messaging.onTokenRefresh.listen(_saveFcmToken);

      // Uygulama ön plandayken gelen FCM bildirimleri
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: notification.title ?? 'VetApp',
            body: notification.body ?? '',
          );
        }
      });
    } catch (_) {
      // Firebase kurulu değilse sessizce geç
    }
  }

  /// FCM token'ı profiles tablosuna kaydet
  Future<void> _saveFcmToken(String token) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await Supabase.instance.client
            .from('profiles')
            .update({'fcm_token': token})
            .eq('id', user.id);
      }
    } catch (_) {}
  }

  /// Giriş yapıldıktan sonra FCM token'ı güncelle
  Future<void> onUserLogin() async {
    if (!kIsWeb) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          await _saveFcmToken(token);
        }
      } catch (_) {}
    }
    await setupAllReminders();
  }

  /// Anında bildirim gönderme
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'vet_app_channel_id',
      'Vet App Bildirimleri',
      channelDescription: 'Veteriner randevu, aşı ve ilaç hatırlatıcıları',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    await flutterLocalNotificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
    );
  }

  /// İleri tarihli planlı bildirim
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (scheduledDate.isBefore(DateTime.now())) {
      return;
    }

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'vet_app_scheduled_channel_id',
      'Vet App Planlı Bildirimler',
      channelDescription: 'Aşı ve ilaç zamanı geldiğinde haber verir',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    final loc = tz.getLocation('Europe/Istanbul');
    final scheduledTzDate = tz.TZDateTime.from(scheduledDate, loc);

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledTzDate,
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Belirli bir bildirimi iptal etme
  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id: id);
  }

  /// Tüm bildirimleri iptal etme
  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }

  // ─────────────────────────────────────────────────────────────────
  // AKILLI HATIRLATICILAR — Supabase'den çekerek planlı bildirim kur
  // ─────────────────────────────────────────────────────────────────

  /// Kullanıcının tüm evcil hayvanlarının aşı hatırlatmalarını planlar.
  Future<void> scheduleVaccineReminders() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final pets = await Supabase.instance.client
          .from('pets')
          .select('id, name, vaccine_info')
          .eq('owner_id', user.id)
          .eq('is_deleted', false);

      int notifId = 1000;
      final now = DateTime.now();

      for (final pet in pets as List) {
        final petName = pet['name'] as String? ?? 'Hayvanınız';
        final vaccines = pet['vaccine_info'] as List<dynamic>? ?? [];

        for (final vaccine in vaccines) {
          final nextDateStr = vaccine['next_date'] as String?;
          if (nextDateStr == null) continue;

          try {
            final nextDate = DateTime.parse(nextDateStr);
            final reminderDate = nextDate.subtract(const Duration(days: 3));
            if (reminderDate.isAfter(now)) {
              await scheduleNotification(
                id: notifId++,
                title: '💉 Aşı Hatırlatması — $petName',
                body: '${vaccine['name'] ?? 'Aşı'} için 3 gün kaldı! (${_formatDate(nextDate)})',
                scheduledDate: reminderDate,
              );
            }
            final onDay = DateTime(nextDate.year, nextDate.month, nextDate.day, 9, 0);
            if (onDay.isAfter(now)) {
              await scheduleNotification(
                id: notifId++,
                title: '🔔 Bugün Aşı Günü — $petName',
                body: '${vaccine['name'] ?? 'Aşı'} bugün yapılmalı!',
                scheduledDate: onDay,
              );
            }
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// Kullanıcının yaklaşan randevularını hatırlatır.
  Future<void> scheduleAppointmentReminders() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final now = DateTime.now();
      final appointments = await Supabase.instance.client
          .from('appointments')
          .select('appointment_date, pets(name), profiles:vet_id(clinic_name)')
          .eq('owner_id', user.id)
          .gte('appointment_date', now.toIso8601String())
          .eq('status', 'confirmed');

      int notifId = 2000;

      for (final app in appointments as List) {
        try {
          final petData = app['pets'] as Map<String, dynamic>?;
          final vetData = app['profiles'] as Map<String, dynamic>?;
          final petName = petData?['name'] as String? ?? 'Hayvanınız';
          final clinicName = vetData?['clinic_name'] as String? ?? 'Klinik';
          final apptDate = DateTime.parse(app['appointment_date'] as String).toLocal();

          final reminderDate = apptDate.subtract(const Duration(days: 1));
          if (reminderDate.isAfter(now)) {
            await scheduleNotification(
              id: notifId++,
              title: '📅 Yarın Randevunuz Var — $petName',
              body: '$clinicName — ${_formatDate(apptDate)} ${_formatTime(apptDate)}',
              scheduledDate: reminderDate,
            );
          }

          final twoHoursBefore = apptDate.subtract(const Duration(hours: 2));
          if (twoHoursBefore.isAfter(now)) {
            await scheduleNotification(
              id: notifId++,
              title: '⏰ 2 Saat Sonra Randevunuz Var — $petName',
              body: '$clinicName sizi bekliyor!',
              scheduledDate: twoHoursBefore,
            );
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Tüm akıllı hatırlatmaları sıfırla ve yeniden kur.
  Future<void> setupAllReminders() async {
    await cancelAllNotifications();
    await scheduleVaccineReminders();
    await scheduleAppointmentReminders();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
