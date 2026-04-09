import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:rxdart/rxdart.dart'; // WAJIB: Tambahkan di pubspec.yaml

// Import Data & Models
import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';
import 'checklist_state.dart';

class ChecklistCubit extends Cubit<ChecklistState> {
  final ChecklistRepository repository;
  StreamSubscription? _subscription;

  ChecklistCubit(this.repository) : super(ChecklistInitial());

  /// Fungsi Utama untuk Memantau Data Tugas (Checklist) & Data Vital (Health Metrics)
  void watchChecklist() {
    emit(ChecklistLoading());
    _subscription?.cancel();

    // Menggabungkan Stream Checklist dan Stream Health Metrics secara Real-time
    _subscription =
        Rx.combineLatest2<
              List<ChecklistModel>,
              Map<String, dynamic>,
              ChecklistLoaded
            >(
              repository.getDailyChecklist(),
              repository.getLatestHealthMetrics(),
              (tasks, metrics) {
                double progress = 0;
                if (tasks.isNotEmpty) {
                  // Hanya hitung progres dari tugas yang bukan tipe 'batas_waktu'
                  final validTasks = tasks
                      .where((t) => t.type != TaskType.batasWaktu)
                      .toList();
                  if (validTasks.isNotEmpty) {
                    final doneCount = validTasks.where((t) => t.isDone).length;
                    progress = doneCount / validTasks.length;
                  }
                }
                return ChecklistLoaded(tasks, progress, healthMetrics: metrics);
              },
            )
            .listen(
              (state) => emit(state),
              onError: (e) {
                debugPrint("❌ Stream Error: $e");
                emit(ChecklistError(e.toString()));
              },
            );
  }

  /// Sinkronisasi Jadwal Sholat
  Future<void> syncDynamicSholat(DateTime date) async {
    try {
      await repository.syncDynamicSholat(date);
    } catch (e) {
      debugPrint("❌ Gagal sinkron sholat dari Cubit: $e");
    }
  }

  /// Mengubah Status Tugas (Ceklis/Unceklis)
  Future<void> toggleStatus(
    String id,
    bool status, {
    required BuildContext context,
  }) async {
    try {
      await repository.updateChecklistStatus(id, status);

      if (status && context.mounted) {
        ShadToaster.of(context).show(
          const ShadToast(
            title: Text("Berhasil"),
            description: Text("Tugas telah diselesaikan!"),
          ),
        );
      }
    } catch (e) {
      final errorMessage = e.toString().replaceAll("Exception: ", "");
      emit(ChecklistError(errorMessage));
      // Trigger ulang stream untuk mengembalikan UI ke state sebelumnya
      watchChecklist();
    }
  }

  /// Update Data Kesehatan (Gula Darah, Berat Badan, dll)
  Future<void> updateHealthMetrics({
    String? gula,
    String? berat,
    String? creatin,
    String? ureum,
  }) async {
    try {
      emit(ChecklistLoading());

      // 1. Simpan ke Firebase
      await repository.saveHealthMetrics(
        date: DateTime.now(),
        data: {
          'gulaDarah': gula,
          'beratBadan': berat,
          'creatin': creatin,
          'ureum': ureum,
        },
      );

      // 2. Refresh Stream untuk mendapatkan data terbaru dari health_metrics & checklists
      watchChecklist();
    } catch (e) {
      debugPrint("❌ Gagal update health metrics: $e");
      emit(ChecklistError(e.toString()));
      watchChecklist();
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
