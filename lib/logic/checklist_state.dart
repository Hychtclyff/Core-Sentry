import 'package:equatable/equatable.dart';
import '../../data/models/checklist_model.dart';

abstract class ChecklistState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ChecklistInitial extends ChecklistState {}

class ChecklistLoading extends ChecklistState {}

class ChecklistLoaded extends ChecklistState {
  final List<ChecklistModel> tasks;
  final double progress;

  /// Menampung data dari koleksi 'health_metrics' (gulaDarah, beratBadan, dll)
  final Map<String, dynamic> healthMetrics;

  ChecklistLoaded(
    this.tasks,
    this.progress, {
    this.healthMetrics = const {}, // Default kosong agar tidak null
  });

  @override
  List<Object?> get props => [tasks, progress, healthMetrics];

  /// Helper untuk memudahkan pengecekan data di UI
  String get gulaDarah => healthMetrics['gulaDarah']?.toString() ?? "-";
  String get beratBadan => healthMetrics['beratBadan']?.toString() ?? "-";
  String get creatin => healthMetrics['creatin']?.toString() ?? "-";
  String get ureum => healthMetrics['ureum']?.toString() ?? "-";
}

class ChecklistError extends ChecklistState {
  final String message;
  ChecklistError(this.message);

  @override
  List<Object?> get props => [message];
}
  