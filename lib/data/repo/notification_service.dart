import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_core/firebase_core.dart';

// ============================================================================
// 1. FUNGSI BACKGROUND TINGKAT ATAS (TOP-LEVEL)
// ============================================================================
@pragma('vm:entry-point')
void notificationTapBackground(
  NotificationResponse notificationResponse,
) async {
  final FlutterLocalNotificationsPlugin backgroundPlugin =
      FlutterLocalNotificationsPlugin();

  if (notificationResponse.notificationResponseType ==
      NotificationResponseType.selectedNotificationAction) {
    if (notificationResponse.actionId == 'action_selesai') {
      // PEMBATALAN BERANTAI: Hapus notif persiapan & warning jika sudah selesai
      if (notificationResponse.id != null) {
        int baseId = notificationResponse.id!;
        if (baseId >= 20000)
          baseId -= 20000;
        else if (baseId >= 10000)
          baseId -= 10000;

        await backgroundPlugin.cancel(baseId);
        await backgroundPlugin.cancel(baseId + 10000);
        await backgroundPlugin.cancel(baseId + 20000);
      }

      final String? docId = notificationResponse.payload;
      if (docId != null && docId.isNotEmpty) {
        try {
          if (Firebase.apps.isEmpty) await Firebase.initializeApp();

          await FirebaseFirestore.instance
              .collection('checklist')
              .doc(docId)
              .update({
                'isDone': true,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        } catch (e) {
          debugPrint("❌ Background Error: $e");
        }
      }
    }
  }
}

// ============================================================================
// 2. CLASS NOTIFICATION SERVICE
// ============================================================================
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _channelId = 'parent_care_channel_v3';
  static const String _channelName = 'Pengingat Kesehatan Papa';

  Future<void> init() async {
    tz.initializeTimeZones();
    try {
      if (!kIsWeb) {
        final timezoneResult = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timezoneResult.toString()));
      }
    } catch (e) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestSoundPermission: false,
          requestBadgePermission: false,
          requestAlertPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint("🔔 Notif diklik: ${details.payload}");
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) return;
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      await androidImplementation.requestExactAlarmsPermission();
    }
  }

  NotificationDetails _notificationDetails({
    List<AndroidNotificationAction>? actions,
    int? timeoutAfter,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance: Importance.max,
        priority: Priority.high,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.alarm,
        actions: actions,
        timeoutAfter: timeoutAfter,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
    );
  }

  // =====================================================================
  // FUNGSI RUTINITAS SHOLAT (KHUSUS ORTU - DENGAN BUTTON)
  // =====================================================================
  Future<void> schedulePrayerRoutine({
    required int baseId,
    required String prayerName,
    required DateTime adzanTime,
    required DateTime endTime,
    required String checklistDocId,
  }) async {
    final now = DateTime.now();
    final warningTime = endTime.subtract(const Duration(minutes: 15));

    // 1. Persiapan
    final prepTime = adzanTime.subtract(const Duration(minutes: 15));
    if (prepTime.isAfter(now)) {
      await scheduleNotification(
        id: baseId + 10000,
        title: "Persiapan Sholat $prayerName",
        body: "Ayo siap-siap wudhu, Pa. 15 menit lagi Azan.",
        scheduledDate: prepTime,
        timeoutAfter: 15 * 60 * 1000,
      );
    }

    // 2. Utama (DENGAN BUTTON)
    if (adzanTime.isAfter(now)) {
      final mainDuration = warningTime.difference(adzanTime).inMilliseconds;
      await scheduleNotification(
        id: baseId,
        title: "Waktunya Sholat $prayerName",
        body: "Sudah masuk waktu $prayerName. Segera sholat ya, Pa.",
        scheduledDate: adzanTime,
        checklistDocId: checklistDocId,
        isSholat: true, // AKTIFKAN BUTTON SELESAI
        timeoutAfter: mainDuration > 0 ? mainDuration : null,
      );
    }

    // 3. Peringatan Akhir (DENGAN BUTTON)
    if (warningTime.isAfter(now) && warningTime.isAfter(adzanTime)) {
      await scheduleNotification(
        id: baseId + 20000,
        title: "Peringatan Waktu $prayerName",
        body: "Waktu $prayerName sisa 15 menit lagi, Pa!",
        scheduledDate: warningTime,
        checklistDocId: checklistDocId,
        isSholat: true, // AKTIFKAN BUTTON SELESAI
        timeoutAfter: 15 * 60 * 1000,
      );
    }
  }

  // =====================================================================
  // FUNGSI INTI PENJADWALAN
  // =====================================================================
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? checklistDocId,
    bool isSholat = false,
    int? timeoutAfter,
  }) async {
    if (scheduledDate.isBefore(DateTime.now())) return;

    final tz.TZDateTime scheduledTZ = tz.TZDateTime.from(
      scheduledDate,
      tz.local,
    );

    List<AndroidNotificationAction>? actionButtons;

    // Tombol Selesai tetap HANYA untuk Sholat
    if (checklistDocId != null && isSholat) {
      actionButtons = [
        const AndroidNotificationAction(
          'action_selesai',
          '✅ Selesai (Tandai Berhasil)',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ];
    }

    try {
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledTZ,
        // PERBAIKAN: Gunakan detail yang memastikan notifikasi "berisik"
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.max, // Wajib Max
            priority: Priority.high, // Wajib High
            fullScreenIntent: true,
            category: AndroidNotificationCategory
                .alarm, // Set kategori ke alarm agar tembus mode hemat baterai
            actions: actionButtons,
            timeoutAfter: timeoutAfter,
            playSound: true,
            enableVibration: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        payload: checklistDocId,
        androidScheduleMode: AndroidScheduleMode
            .exactAllowWhileIdle, // Sangat penting untuk ketepatan waktu
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint("📅 Jadwal diset: $title pada $scheduledTZ");
    } catch (e) {
      debugPrint("❌ Gagal menjadwalkan: $e");
    }
  }

  // =====================================================================
  // FUNGSI KHUSUS MONITORING ANAK (INSTAN)
  // =====================================================================
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _notificationsPlugin.show(
        id,
        title,
        body,
        _notificationDetails(),
        payload: payload,
      );
    } catch (e) {
      debugPrint("❌ Gagal notif instan: $e");
    }
  }

  Future<void> cancel(int id) async {
    await _notificationsPlugin.cancel(id);
    await _notificationsPlugin.cancel(id + 10000);
    await _notificationsPlugin.cancel(id + 20000);
  }

  Future<void> cancelAll() async => await _notificationsPlugin.cancelAll();
}
