import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:core_sentry/firebase_options.dart';

class FirebaseConfig {
  // Flag penjaga agar inisialisasi tidak berulang (mencegah looping)
  static bool _isInitialized = false;

  static Future<void> init() async {
    // Jika sudah pernah berhasil jalan atau sedang jalan, hentikan proses di sini
    if (_isInitialized) {
      debugPrint(
        "Firebase sudah diinisialisasi sebelumnya, proses dihentikan.",
      );
      return;
    }

    try {
      WidgetsFlutterBinding.ensureInitialized();

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Tandai bahwa Firebase sudah sukses menyala
      _isInitialized = true;
      debugPrint("✅ Firebase initialized successfully!");
    } catch (e) {
      // Jika terjadi error (misal database belum ada atau tidak ada internet),
      // tangkap error-nya di sini dan biarkan proses berhenti dengan aman.
      debugPrint("❌ Gagal menginisialisasi Firebase: $e");

      // Proses otomatis berhenti (return) dan tidak akan mencoba looping ulang
      return;
    }
  }
}
