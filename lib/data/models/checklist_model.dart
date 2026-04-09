import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskType { sholat, obat, checkup, batasWaktu }

class ChecklistModel {
  final String id;
  final String title;
  final TaskType type;
  final DateTime timestamp;
  final DateTime? confirmedAt;
  final String? location;
  final bool isDone;

  final bool? isLate;
  final GeoPoint? coordinates;
  final DateTime? updatedAt;

  final String? note;
  final String? imageUrl;
  final String? dosage;

  final String? gulaDarah;
  final String? beratBadan;
  final String? creatin;
  final String? ureum;

  ChecklistModel({
    required this.id,
    required this.title,
    required this.type,
    required this.timestamp,
    this.confirmedAt,
    this.location,
    this.isDone = false,
    this.isLate,
    this.coordinates,
    this.updatedAt,
    this.note,
    this.imageUrl,
    this.dosage,
    this.gulaDarah,
    this.beratBadan,
    this.creatin,
    this.ureum,
  });

  factory ChecklistModel.empty() {
    return ChecklistModel(
      id: '',
      title: '',
      type: TaskType.sholat,
      timestamp: DateTime.now(),
    );
  }

  factory ChecklistModel.fromFirestore(
    Map<String, dynamic> json,
    String docId,
  ) {
    return ChecklistModel(
      id: docId,
      title: json['title'] ?? '',
      type: _parseType(json['type']),
      // Pastikan konversi zona waktu lokal untuk menghindari bug "Beda Hari"
      timestamp: _parseTimestamp(json['timestamp']).toLocal(),
      confirmedAt: json['confirmedAt'] != null
          ? _parseTimestamp(json['confirmedAt']).toLocal()
          : null,
      updatedAt: json['updatedAt'] != null
          ? _parseTimestamp(json['updatedAt']).toLocal()
          : null,
      isDone: json['isDone'] ?? false,
      isLate: json['isLate'],
      coordinates: json['coordinates'] is GeoPoint
          ? json['coordinates'] as GeoPoint
          : null,
      location: json['location'],
      note: json['note'],
      imageUrl: json['imageUrl'],
      dosage: json['dosage'],
      // FIX PENTING: Jangan lupa ambil data medis dari JSON!
      gulaDarah: json['gulaDarah']?.toString(),
      beratBadan: json['beratBadan']?.toString(),
      creatin: json['creatin']?.toString(),
      ureum: json['ureum']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'type': _typeToString(type),
      'timestamp': timestamp,
      'confirmedAt': confirmedAt,
      'updatedAt': updatedAt,
      'location': location,
      'isDone': isDone,
      'isLate': isLate,
      'coordinates': coordinates,
      'note': note,
      'imageUrl': imageUrl,
      'dosage': dosage,
      'gulaDarah': gulaDarah,
      'beratBadan': beratBadan,
      'creatin': creatin,
      'ureum': ureum,
    };
  }

  // --- HELPER UNTUK PARSING ---

  static DateTime _parseTimestamp(dynamic time) {
    if (time is Timestamp) return time.toDate();
    if (time is String) return DateTime.parse(time);
    return DateTime.now();
  }

  static TaskType _parseType(String? type) {
    switch (type) {
      case 'sholat':
        return TaskType.sholat;
      case 'checkup':
        return TaskType.checkup;
      case 'batas_waktu':
        return TaskType.batasWaktu;
      case 'obat':
      default:
        return TaskType.obat;
    }
  }

  static String _typeToString(TaskType type) {
    switch (type) {
      case TaskType.batasWaktu:
        return 'batas_waktu';
      default:
        return type.name;
    }
  }

  ChecklistModel copyWith({
    String? title,
    TaskType? type,
    DateTime? timestamp,
    DateTime? confirmedAt,
    String? location,
    bool? isDone,
    bool? isLate,
    GeoPoint? coordinates,
    DateTime? updatedAt,
    String? note,
    String? imageUrl,
    String? dosage,
    String? gulaDarah,
    String? beratBadan,
    String? creatin,
    String? ureum,
  }) {
    return ChecklistModel(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      location: location ?? this.location,
      isDone: isDone ?? this.isDone,
      isLate: isLate ?? this.isLate,
      coordinates: coordinates ?? this.coordinates,
      updatedAt: updatedAt ?? this.updatedAt,
      note: note ?? this.note,
      imageUrl: imageUrl ?? this.imageUrl,
      dosage: dosage ?? this.dosage,
      gulaDarah: gulaDarah ?? this.gulaDarah,
      beratBadan: beratBadan ?? this.beratBadan,
      creatin: creatin ?? this.creatin,
      ureum: ureum ?? this.ureum,
    );
  }
}
  