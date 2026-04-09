import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import '../../data/models/checklist_model.dart';

class TaskCard extends StatelessWidget {
  final ChecklistModel task;
  final VoidCallback onComplete;

  const TaskCard({super.key, required this.task, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    // 1. Filter Keamanan: Sembunyikan tipe internal
    if (task.type == TaskType.batasWaktu) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    final hour = task.timestamp.hour.toString().padLeft(2, '0');
    final minute = task.timestamp.minute.toString().padLeft(2, '0');

    // 2. Logika Tanggal: Apakah ini hari ini?
    final bool isToday = DateUtils.isSameDay(task.timestamp, now);
    final bool isFuture = task.timestamp.isAfter(now) && !isToday;

    final bool isDone = task.isDone;
    final bool isLate = task.isLate ?? false;

    // 3. Logika Visual Berdasarkan Tipe Tugas
    IconData taskIcon = Icons.task_alt;
    Color accentColor = Colors.teal;
    String buttonText = "Tandai Selesai";
    String categoryLabel = "Jadwal";
    String descriptionMsg =
        "Jadwal jam $hour:$minute. Jangan lupa konfirmasi ya, Pa.";

    switch (task.type) {
      case TaskType.sholat:
        taskIcon = Icons.mosque_rounded;
        accentColor = Colors.teal;
        buttonText = "Sudah Sholat";
        categoryLabel = "Pengingat Sholat";
        break;
      case TaskType.obat:
        taskIcon = Icons.medication_liquid_rounded;
        accentColor = Colors.orange.shade700;
        buttonText = "Sudah Minum";
        categoryLabel = "Jadwal Minum Obat";
        final dosis = task.dosage != null ? "\nDosis: ${task.dosage}" : "";
        descriptionMsg = "Waktunya minum obat jam $hour:$minute. $dosis";
        break;
      case TaskType.checkup:
        taskIcon = Icons.monitor_heart_rounded;
        accentColor = Colors.purple.shade600;
        buttonText = "Konfirmasi Selesai";
        categoryLabel = "Checkup & Kontrol";
        descriptionMsg =
            "Ada catatan medis atau jadwal checkup untuk diperhatikan hari ini.";
        break;
      case TaskType.batasWaktu:
        break;
    }

    // 4. Override Visual berdasarkan Status
    if (isDone) {
      accentColor = Colors.grey.shade600;
      categoryLabel = "SELESAI";
    } else if (isLate) {
      accentColor = Colors.red.shade600;
      categoryLabel = "TERLEWAT";
      descriptionMsg = "Waktu untuk jadwal ini sudah habis.";
    } else if (isFuture) {
      accentColor = Colors.blueGrey;
      categoryLabel = "AKAN DATANG";
      descriptionMsg = "Jadwal untuk hari mendatang.";
    }

    return ShadCard(
      padding: const EdgeInsets.all(24),
      backgroundColor: (isDone || isLate || isFuture)
          ? Colors.white.withValues(alpha: 0.6)
          : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: ShadBadge.outline(
                  child: Text(
                    categoryLabel,
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Icon(
                    isDone
                        ? Icons.check_circle
                        : (isLate ? Icons.cancel : Icons.access_time_rounded),
                    size: 16,
                    color: isDone
                        ? Colors.green
                        : (isLate ? Colors.red : Colors.black54),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "$hour:$minute",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: (isDone || isLate)
                          ? Colors.black54
                          : Colors.black87,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(taskIcon, size: 32, color: accentColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  task.title,
                  style: ShadTheme.of(context).textTheme.h3.copyWith(
                    height: 1.2,
                    color: (isDone || isLate) ? Colors.black54 : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            descriptionMsg,
            style: ShadTheme.of(context).textTheme.muted.copyWith(
              color: isLate ? Colors.red.shade700 : null,
            ),
          ),
          const SizedBox(height: 32),

          // LOGIKA TOMBOL: Hanya muncul jika HARI INI, belum SELESAI, dan belum TELAT
          if (isToday && !isDone && !isLate)
            ShadButton(
              width: double.infinity,
              backgroundColor: accentColor,
              onPressed: onComplete,
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            _buildStatusIndicator(isDone, isLate, isFuture),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(bool isDone, bool isLate, bool isFuture) {
    String text = "";
    Color color = Colors.grey;

    if (isDone) {
      text = "Tugas Selesai";
      color = Colors.green;
    } else if (isLate) {
      text = "Waktu Habis";
      color = Colors.red.shade700;
    } else if (isFuture) {
      text = "Belum Waktunya";
      color = Colors.blueGrey;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
