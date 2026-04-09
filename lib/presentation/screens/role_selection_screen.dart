import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// PASTIKAN IMPORT INI SESUAI DENGAN LOKASI FILE KAMU
import 'package:core_sentry/presentation/screens/home_dashboard_screen.dart';
import 'package:core_sentry/presentation/screens/child-monitoring-screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _isLoading = false;

  Future<void> _saveRole(String selectedRole) async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && user.email != null) {
        // 1. Simpan Role ke Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.email)
            .set({
              'role': selectedRole,
              'email': user.email,
              'name': user.displayName ?? 'User Baru',
              'createdAt': FieldValue.serverTimestamp(),
            });

        // 2. NAVIGASI BERDASARKAN ROLE
        if (mounted) {
          if (selectedRole == 'ortu') {
            // Papa langsung ke Dashboard
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const HomeDashboardScreen(),
              ),
            );
          } else if (selectedRole == 'anak') {
            // Yudi langsung ke Monitoring
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const ChildMonitoringScreen(),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false); // Matikan loading jika error
        ShadToaster.of(context).show(
          ShadToast.destructive(
            title: const Text("Gagal Menyimpan"),
            description: Text("Terjadi kesalahan: ${e.toString()}"),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tampilan Loading yang lebih bersih
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.blue, strokeWidth: 3),
              SizedBox(height: 20),
              Text(
                "Menyiapkan akun Anda...",
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Colors.blueGrey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.red),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Selamat Datang!",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Silakan pilih peran Anda untuk memulai aplikasi.",
                style: TextStyle(fontSize: 16, color: Colors.blueGrey),
              ),
              const SizedBox(height: 40),

              // Kartu Pilihan Ortu
              Expanded(
                child: _buildRoleCard(
                  context,
                  title: "Saya Orang Tua",
                  description: "Melihat jadwal harian dan lapor kesehatan.",
                  icon: Icons.elderly_rounded,
                  color: Colors.teal,
                  onTap: () => _saveRole('ortu'),
                ),
              ),

              const SizedBox(height: 24),

              // Kartu Pilihan Anak
              Expanded(
                child: _buildRoleCard(
                  context,
                  title: "Saya Anak",
                  description:
                      "Pantau jadwal dan lokasi orang tua secara real-time.",
                  icon: Icons.health_and_safety_rounded,
                  color: Colors.blue,
                  onTap: () => _saveRole('anak'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 2),
          color: color.withValues(alpha: 0.05),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: color),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.blueGrey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
