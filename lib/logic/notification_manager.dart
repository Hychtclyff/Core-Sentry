import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/repo/notification_service.dart';
import '../data/models/checklist_model.dart';

class NotificationManager {
  final NotificationService _service = NotificationService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> setupDailyReminders(List<ChecklistModel> dailyTasks) async {
    final now = DateTime.now();

    await _service.cancelAll();
    debugPrint("🧹 Notifikasi lama dibersihkan.");

    final todaysTasks = dailyTasks.where((task) {
      return task.timestamp.year == now.year &&
          task.timestamp.month == now.month &&
          task.timestamp.day == now.day;
    }).toList();

    for (var task in todaysTasks) {
      if (task.isDone || (task.isLate ?? false)) continue;

      if (task.type == TaskType.sholat) {
        DateTime endTime = task.timestamp.add(const Duration(hours: 2));

        await _service.schedulePrayerRoutine(
          baseId: task.id.hashCode,
          prayerName: task.title,
          adzanTime: task.timestamp,
          endTime: endTime,
          checklistDocId: task.id,
        );
      } else if (task.type == TaskType.obat || task.type == TaskType.checkup) {
        String bodyText = task.type == TaskType.obat
            ? "Waktunya minum obat ${task.title}, Pa."
            : "Waktunya ${task.title}, jangan lupa ya Pa.";

        _safeSchedule(
          id: task.id.hashCode,
          title: "Pemberitahuan",
          body: bodyText,
          scheduledDate: task.timestamp,
          checklistDocId: task.id,
        );
      }
    }
  }

  void _safeSchedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? checklistDocId,
  }) {
    if (scheduledDate.isAfter(DateTime.now())) {
      _service.scheduleNotification(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        checklistDocId: checklistDocId,
      );
    }
  }
}
