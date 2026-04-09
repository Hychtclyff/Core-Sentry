import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

import 'package:core_sentry/core/config/app_constants.dart';
import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/notification_service.dart';
import 'package:core_sentry/data/services/location_service.dart';
import 'package:core_sentry/data/services/storage_service.dart';

class ChecklistRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NotificationService _notifyService = NotificationService();

  final List<String> _sholatOrder = [
    'Subuh',
    'Fajar',
    'Dzuhur',
    'Ashar',
    'Maghrib',
    'Isya',
  ];

  Future<File> _compressImage(File file) async {
    try {
      final dir = await getTemporaryDirectory();
      final targetPath =
          '${dir.absolute.path}/comp_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 60,
        minWidth: 1024,
        minHeight: 1024,
      );

      return result != null ? File(result.path) : file;
    } catch (e) {
      debugPrint("⚠️ Gagal kompresi: $e");
      return file;
    }
  }

  Future<String> syncDynamicSholat(DateTime date) async {
    final city = await LocationService.getCurrentCity();
    final apiDateStr = DateFormat('dd-MM-yyyy').format(date);
    final docIdPrefix = DateFormat('yyyyMMdd').format(date);
    final url =
        "https://api.aladhan.com/v1/timingsByCity/$apiDateStr?city=$city&country=Indonesia&method=11";

    final response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = json.decode(response.body)['data']['timings'];
      final Map<String, String> prayers = {
        "Subuh": data['Fajr'],
        "Fajar": data['Sunrise'],
        "Dzuhur": data['Dhuhr'],
        "Ashar": data['Asr'],
        "Maghrib": data['Maghrib'],
        "Isya": data['Isha'],
      };

      WriteBatch batch = _db.batch();
      for (var entry in prayers.entries) {
        final customId = "${docIdPrefix}_${entry.key}";
        final fullTime = DateTime.parse(
          "${DateFormat('yyyy-MM-dd').format(date)} ${entry.value}:00",
        );

        batch.set(
          _db.collection(AppConstants.collectionChecklist).doc(customId),
          {
            'title': entry.key,
            'type': entry.key == 'Fajar' ? 'batas_waktu' : 'sholat',
            'timestamp': fullTime,
            'isDone': false,
            'isLate': false,
            'location': city,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
      await batch.commit();
      return city;
    } else {
      throw Exception("Gagal mengambil jadwal sholat.");
    }
  }

  DateTime _getPrayerEndTime(ChecklistModel current, List<ChecklistModel> all) {
    final sorted = all
        .where(
          (t) => t.type == TaskType.sholat || t.type == TaskType.batasWaktu,
        )
        .toList();
    sorted.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final currentIndex = sorted.indexWhere((t) => t.id == current.id);
    if (currentIndex != -1 && currentIndex < sorted.length - 1) {
      return sorted[currentIndex + 1].timestamp;
    }
    return current.timestamp.add(const Duration(hours: 3));
  }

  void _cancelTaskNotifications(String taskId) {
    _notifyService.cancel(taskId.hashCode);
  }

  void setupNotifications(List<ChecklistModel> tasks) {
    for (var task in tasks) {
      final bool done = task.isDone;
      final bool? late = task.isLate;

      if (task.isDone || (task.isLate ?? false)) continue;

      if (task.type == TaskType.sholat) {
        _notifyService.schedulePrayerRoutine(
          baseId: task.id.hashCode,
          prayerName: task.title,
          adzanTime: task.timestamp,
          endTime: _getPrayerEndTime(task, tasks),
          checklistDocId: task.id,
        );
      } else if (task.type == TaskType.obat) {
        _notifyService.scheduleNotification(
          id: task.id.hashCode,
          title: "Waktunya Minum Obat",
          body: "Jadwal: ${task.title}. Jangan lupa diminum ya, Pa.",
          scheduledDate: task.timestamp,
          checklistDocId: task.id,
          isSholat: false,
        );
      }
    }
  }

  Future<void> addCheckupWithDocument({
    required String title,
    required DateTime date,
    String? note,
    File? documentFile,
  }) async {
    try {
      String? imageUrl;

      if (documentFile != null) {
        final compressedFile = await _compressImage(documentFile);

        final path =
            'checkup_docs/papa_new_${DateTime.now().millisecondsSinceEpoch}';

        imageUrl = await StorageService.uploadImage(compressedFile, path);
        if (imageUrl == null) throw Exception("Gagal mengunggah dokumen/foto.");
      }

      final docRef = _db.collection(AppConstants.collectionChecklist).doc();
      await docRef.set({
        'title': title,
        'type': 'checkup',
        'timestamp': date,
        'note': note,
        'imageUrl': imageUrl,
        'isDone': false,
        'isLate': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("❌ Error addCheckupWithDocument: $e");
      rethrow;
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      await _db.collection(AppConstants.collectionChecklist).doc(id).delete();
      _cancelTaskNotifications(id);
    } catch (e) {
      throw Exception("Gagal menghapus tugas: $e");
    }
  }

  Future<void> deleteObatMassal(String title) async {
    try {
      final snapshot = await _db
          .collection(AppConstants.collectionChecklist)
          .where('type', isEqualTo: 'obat')
          .where('title', isEqualTo: title)
          .get();

      WriteBatch batch = _db.batch();
      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
        _cancelTaskNotifications(doc.id);
      }
      await batch.commit();
    } catch (e) {
      throw Exception("Gagal menghapus jadwal obat: $e");
    }
  }

  Future<void> evaluateMissedPrayers() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snap = await _db
        .collection(AppConstants.collectionChecklist)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    if (snap.docs.isEmpty) return;

    Map<String, DocumentSnapshot> todaySchedule = {};
    for (var doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data.containsKey('title')) todaySchedule[data['title']] = doc;
    }

    WriteBatch batch = _db.batch();
    bool hasUpdates = false;

    for (int i = 0; i < _sholatOrder.length - 1; i++) {
      String currentPrayer = _sholatOrder[i];
      if (currentPrayer == 'Fajar') continue;

      String nextLimit = (currentPrayer == 'Subuh')
          ? 'Fajar'
          : _sholatOrder[i + 1];

      if (todaySchedule.containsKey(currentPrayer) &&
          todaySchedule.containsKey(nextLimit)) {
        var currentDoc = todaySchedule[currentPrayer]!;
        var limitDoc = todaySchedule[nextLimit]!;
        var currentData = currentDoc.data() as Map<String, dynamic>;
        var limitData = limitDoc.data() as Map<String, dynamic>;

        DateTime limitTime = (limitData['timestamp'] as Timestamp).toDate();
        if (now.isAfter(limitTime) &&
            !(currentData['isDone'] ?? false) &&
            !(currentData['isLate'] ?? false)) {
          batch.update(currentDoc.reference, {
            'isLate': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          hasUpdates = true;
        }
      }
    }
    if (hasUpdates) await batch.commit();
  }

  Future<void> saveHealthMetrics({
    required DateTime date,
    required Map<String, dynamic> data,
  }) async {
    try {
      final dateId = DateFormat('yyyyMMdd').format(date);

      await _db.collection('health_metrics').doc(dateId).set({
        ...data,
        'timestamp': Timestamp.fromDate(date),
      }, SetOptions(merge: true));

      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _db
          .collection(AppConstants.collectionChecklist)
          .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
          .where('timestamp', isLessThan: endOfDay)
          .get();

      for (var doc in snapshot.docs) {
        if (doc.data()['type'] == 'checkup') {
          await doc.reference.update(data);
        }
      }
    } catch (e) {
      throw Exception("Gagal menyimpan data medis: $e");
    }
  }

  Future<void> addObatMassal({
    required String title,
    required String dosage,
    required int durationDays,
    required TimeOfDay setTime,
    String? note,
  }) async {
    final batch = _db.batch();
    final now = DateTime.now();

    List<ChecklistModel> tasksForToday = [];

    for (int i = 0; i < durationDays; i++) {
      final scheduledDate = DateTime(
        now.year,
        now.month,
        now.day + i,
        setTime.hour,
        setTime.minute,
      );

      final docRef = _db.collection(AppConstants.collectionChecklist).doc();
      final Map<String, dynamic> data = {
        'title': title,
        'type': 'obat',
        'dosage': dosage,
        'note': note,
        'timestamp': Timestamp.fromDate(scheduledDate),
        'isDone': false,
        'isLate': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

      batch.set(docRef, data);

      if (DateUtils.isSameDay(scheduledDate, now) &&
          scheduledDate.isAfter(now)) {
        tasksForToday.add(ChecklistModel.fromFirestore(data, docRef.id));
      }
    }

    await batch.commit();

    if (tasksForToday.isNotEmpty) {
      final allTasks = await getDailyTasksForNotification();
      setupNotifications(allTasks);
      debugPrint("💊 Notifikasi disinkronkan ulang tanpa double.");
    }
  }

  Stream<Map<String, dynamic>> getLatestHealthMetrics() {
    final dateId = DateFormat('yyyyMMdd').format(DateTime.now());
    return _db.collection('health_metrics').doc(dateId).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return doc.data() as Map<String, dynamic>;
      }
      return <String, dynamic>{};
    });
  }

  Future<List<ChecklistModel>> getChecklists() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _db
        .collection(AppConstants.collectionChecklist)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    return snapshot.docs
        .map((doc) => ChecklistModel.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  Future<void> updateChecklistStatus(String id, bool status) async {
    final docRef = _db.collection(AppConstants.collectionChecklist).doc(id);
    final doc = await docRef.get();
    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    final DateTime scheduledTime = (data['timestamp'] as Timestamp).toDate();
    final DateTime now = DateTime.now();

    if (status) {
      if (data['isLate'] ?? false) throw Exception("Waktu sudah habis.");

      if (now.isBefore(scheduledTime) && data['type'] == 'sholat') {
        throw Exception("Belum masuk waktu sholat.");
      }

      final Map<String, dynamic> updateData = {
        'isDone': true,
        'isLate': false,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      try {
        final loc = await Future.any([
          LocationService.getFullLocationData(),
          Future.delayed(const Duration(seconds: 3), () => null),
        ]);
        if (loc != null) {
          updateData['location'] = loc['city'];
          updateData['coordinates'] = GeoPoint(
            loc['latitude']!,
            loc['longitude']!,
          );
        }
      } catch (_) {}

      await docRef.update(updateData);
      _cancelTaskNotifications(id);
    } else {
      await docRef.update({
        'isDone': false,
        'isLate': false,
        'location': FieldValue.delete(),
        'coordinates': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<Map<String, dynamic>> getChildMonitoringData(
    DateTime selectedDate,
  ) async {
    final startOfDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final taskSnap = await _db
        .collection(AppConstants.collectionChecklist)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    final tasks = taskSnap.docs
        .map((doc) => ChecklistModel.fromFirestore(doc.data(), doc.id))
        .where((task) => task.type != TaskType.batasWaktu)
        .toList();
    tasks.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final locSnap = await _db
        .collection('tracking_lokasi')
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    List<Map<String, dynamic>> locations = [];
    for (var doc in locSnap.docs) {
      final data = doc.data();
      if (data.containsKey('koordinat') && data['koordinat'] != null) {
        final GeoPoint geo = data['koordinat'];
        locations.add({
          'lat': geo.latitude,
          'lng': geo.longitude,
          'event': data['event'] ?? 'Aktivitas',
          'time': (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        });
      }
    }

    for (var task in tasks) {
      if (task.isDone && task.coordinates != null) {
        locations.add({
          'lat': task.coordinates!.latitude,
          'lng': task.coordinates!.longitude,
          'event': 'Selesai: ${task.title}',
          'time': task.updatedAt ?? task.timestamp,
        });
      }
    }
    locations.sort(
      (a, b) => (a['time'] as DateTime).compareTo(b['time'] as DateTime),
    );
    return {'tasks': tasks, 'locations': locations};
  }

  Future<void> completeCheckupWithPhoto({
    required String taskId,
    required File documentFile,
  }) async {
    try {
      final compressedFile = await _compressImage(documentFile);
      final path =
          'checkup_docs/papa_completed_${DateTime.now().millisecondsSinceEpoch}';

      final imageUrl = await StorageService.uploadImage(compressedFile, path);
      if (imageUrl == null)
        throw Exception("Gagal mengunggah gambar hasil checkup.");

      String? city;
      GeoPoint? coords;
      try {
        final loc = await Future.any([
          LocationService.getFullLocationData(),
          Future.delayed(const Duration(seconds: 3), () => null),
        ]);
        if (loc != null) {
          city = loc['city'];
          coords = GeoPoint(loc['latitude']!, loc['longitude']!);
        }
      } catch (_) {}

      await _db
          .collection(AppConstants.collectionChecklist)
          .doc(taskId)
          .update({
            'isDone': true,
            'isLate': false,
            'imageUrl': imageUrl,
            'location': city,
            'coordinates': coords,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _notifyService.showInstantNotification(
        id: taskId.hashCode,
        title: "Hasil Checkup Terkirim",
        body: "Foto hasil pemeriksaan Papa sudah berhasil diunggah.",
      );

      _cancelTaskNotifications(taskId);
    } catch (e) {
      debugPrint("❌ Error Complete Checkup: $e");
      rethrow;
    }
  }

  Stream<List<ChecklistModel>> getDailyChecklist() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _db
        .collection(AppConstants.collectionChecklist)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChecklistModel.fromFirestore(doc.data(), doc.id))
              .where((task) => task.type != TaskType.batasWaktu)
              .toList(),
        );
  }

  Future<List<ChecklistModel>> getDailyTasksForNotification() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final snapshot = await _db
        .collection(AppConstants.collectionChecklist)
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    return snapshot.docs
        .map((doc) => ChecklistModel.fromFirestore(doc.data(), doc.id))
        .where((task) => task.type != TaskType.batasWaktu)
        .toList();
  }
}
