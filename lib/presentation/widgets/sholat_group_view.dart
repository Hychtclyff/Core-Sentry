import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:intl/intl.dart';
import 'package:core_sentry/data/models/checklist_model.dart'; // Pastikan package intl sudah di-import
// import '../../data/models/checklist_model.dart';

class SholatGroupView extends StatelessWidget {
  final List<ChecklistModel> tasks;
  final Function(String) onTaskComplete;
  final Color accentColor;

  const SholatGroupView({
    super.key,
    required this.tasks,
    required this.onTaskComplete,
    this.accentColor = Colors.teal,
  });

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    // 1. Urutkan berdasarkan waktu
    final sortedTasks = List<ChecklistModel>.from(tasks)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // 2. Cari Sholat Terdekat (Yang belum done dan belum late)
    ChecklistModel? mainTask;
    try {
      mainTask = sortedTasks.firstWhere(
        (task) => !(task.isDone ?? false) && !(task.isLate ?? false),
      );
    } catch (_) {
      // Jika semua sudah lewat/selesai, tampilkan yang paling terakhir saja
      mainTask = sortedTasks.isNotEmpty ? sortedTasks.last : null;
    }

    if (mainTask == null) return const SizedBox.shrink();

    // 3. Sisanya masuk ke daftar "Jadwal Lainnya" (kecuali yang jadi mainTask)
    final otherTasks = sortedTasks.where((t) => t.id != mainTask!.id).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- HEADER ---
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "Ibadah Sholat",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),

        // --- KARTU FOKUS (Jadwal Terdekat/Aktif) ---
        _buildMainFocusCard(context, mainTask),

        // --- DAFTAR JADWAL LAINNYA ---
        if (otherTasks.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(32, 28, 24, 12),
            child: Text(
              "JADWAL LAINNYA",
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                color: Colors.black45,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ...otherTasks.map((task) => _buildSubRow(context, task)),
          const SizedBox(height: 24), // Spacing bawah
        ],
      ],
    );
  }

  Widget _buildMainFocusCard(BuildContext context, ChecklistModel task) {
    final now = DateTime.now();
    final timeStr = DateFormat('HH:mm').format(task.timestamp);
    final bool isLate = task.isLate ?? false;
    final bool isDone = task.isDone ?? false;
    final bool cannotCheck = now.isBefore(task.timestamp);

    // Menentukan warna background & border berdasarkan status
    final Color bgColor = cannotCheck || isDone
        ? Colors.grey.withValues(alpha: 0.08)
        : accentColor.withValues(alpha: 0.1);
    final Color borderColor = cannotCheck || isDone
        ? Colors.grey.withValues(alpha: 0.2)
        : accentColor.withValues(alpha: 0.4);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: cannotCheck || isDone
            ? []
            : [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cannotCheck || isDone ? Colors.grey.shade400 : accentColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDone
                  ? Icons.check_circle
                  : (isLate ? Icons.timer_off : Icons.mosque),
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDone
                      ? "SELESAI"
                      : (isLate
                            ? "WAKTU TERLEWAT"
                            : (cannotCheck
                                  ? "BELUM DIMULAI"
                                  : "JADWAL TERDEKAT")),
                  style: TextStyle(
                    color: cannotCheck || isDone ? Colors.grey : accentColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  task.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: cannotCheck || isDone
                        ? Colors.black54
                        : Colors.black87,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Pukul $timeStr WIB",
                  style: TextStyle(
                    color: cannotCheck || isDone ? Colors.grey : Colors.black87,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // --- BAGIAN TOMBOL / STATUS ICON ---
          if (!isDone && !isLate && !cannotCheck)
            ShadButton(
              size: ShadButtonSize.lg,
              backgroundColor: accentColor,
              onPressed: () => onTaskComplete(task.id),
              child: const Icon(Icons.check_rounded, color: Colors.white),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDone
                    ? Colors.teal.withValues(alpha: 0.1)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isDone
                    ? Icons.done_all
                    : (cannotCheck ? Icons.lock_clock : Icons.block),
                color: isDone ? Colors.teal : Colors.grey.shade400,
                size: 28,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubRow(BuildContext context, ChecklistModel task) {
    final now = DateTime.now();
    final timeStr = DateFormat('HH:mm').format(task.timestamp);
    final bool isLate = task.isLate ?? false;
    final bool isDone = task.isDone ?? false;
    final bool isFuture = now.isBefore(task.timestamp);

    // Menentukan Icon dan Warna berdasarkan status jadwal
    IconData statusIcon = Icons.schedule;
    Color statusColor = Colors.grey;

    if (isDone) {
      statusIcon = Icons.check_circle_outline;
      statusColor = accentColor;
    } else if (isLate) {
      statusIcon = Icons.cancel_outlined;
      statusColor = Colors.redAccent;
    } else if (isFuture) {
      statusIcon = Icons.lock_clock_outlined;
      statusColor = Colors.grey.shade400;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              timeStr,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: (isDone || isLate) ? Colors.black38 : Colors.black87,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: (isDone || isLate) ? Colors.black38 : Colors.black87,
                decoration: isDone ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          Icon(statusIcon, size: 20, color: statusColor),
        ],
      ),
    );
  }
}
