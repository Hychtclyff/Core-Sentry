import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- Import File Kamu ---
import 'package:core_sentry/core/config/firebase_config.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';
import 'package:core_sentry/data/repo/notification_service.dart';
import 'package:core_sentry/logic/checklist_cubit.dart';
// import 'package:core_sentry/presentation/screens/child-monitoring-screen.dart'; // <-- Sudah tidak dipakai langsung di sini
import 'package:core_sentry/presentation/screens/home_dashboard_screen.dart';
import 'package:core_sentry/presentation/screens/login_screen.dart';
import 'package:core_sentry/presentation/screens/role_selection_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseConfig.init();
  await NotificationService().init();

  final checklistRepo = ChecklistRepository();
  _initializeDailySchedule(checklistRepo);

  runApp(
    RepositoryProvider.value(
      value: checklistRepo,
      child: BlocProvider(
        create: (context) => ChecklistCubit(checklistRepo)..watchChecklist(),
        child: const MyApp(),
      ),
    ),
  );
}

Future<void> _initializeDailySchedule(ChecklistRepository repo) async {
  try {
    debugPrint("🔄 Memulai sinkronisasi jadwal harian di background...");
    await repo.syncDynamicSholat(DateTime.now());
    await repo.evaluateMissedPrayers();
    debugPrint("✅ Sinkronisasi harian & evaluasi selesai.");
  } catch (e) {
    debugPrint("❌ Gagal sinkronisasi harian: $e");
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ShadApp(
      debugShowCheckedModeBanner: false,
      title: "Sistem Ortu",
      theme: ShadThemeData(
        brightness: Brightness.light,
        colorScheme: const ShadSlateColorScheme.light(primary: Colors.teal),
        radius: const BorderRadius.all(Radius.circular(16.0)),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.blue)),
          );
        }

        // 1. Jika User BELUM LOGIN
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginScreen();
        }

        // 2. Jika User SUDAH LOGIN
        final user = snapshot.data!;

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.email)
              .get(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(color: Colors.blue),
                ),
              );
            }

            // 3. JIKA USER BARU (Pilih Role)
            if (!roleSnapshot.hasData || !roleSnapshot.data!.exists) {
              return const RoleSelectionScreen();
            }

            // 4. JIKA USER LAMA -> Arahkan sesuai Role
            final userData = roleSnapshot.data!.data() as Map<String, dynamic>;
            final role = userData['role'];

            // PERBAIKAN: Keduanya dilempar ke HomeDashboardScreen
            // karena HomeDashboardScreen sudah diatur agar pintar menyembunyikan/menampilkan fitur
            if (role == 'ortu' || role == 'anak') {
              return const HomeDashboardScreen();
            } else {
              // Pencegahan jika ada error role
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text("Error Role. Keluar"),
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }
}
