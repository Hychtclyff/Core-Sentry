import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;

  // --- LOGIKA AUTENTIKASI ---
  // --- LOGIKA AUTENTIKASI ---
  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);

    try {
      if (kIsWeb) {
        // 1. CARA KHUSUS UNTUK WEB
        final googleProvider = GoogleAuthProvider();
        await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        // 2. CARA KHUSUS UNTUK HP (ANDROID / IOS)

        // A. Ambil Instance Google Sign In (Versi 7.0+)
        final googleSignIn = GoogleSignIn.instance;

        // B. Wajib inisialisasi Client ID sebelum login (Versi 7.0+)
        await googleSignIn.initialize(
          serverClientId:
              '128284795601-ngh5aja15c08dphe7i3fpg774m71ikri.apps.googleusercontent.com',
        );

        // C. Panggil authenticate() sebagai pengganti signIn() (Versi 7.0+)
        final googleUser = await googleSignIn.authenticate();

        // Jika user membatalkan popup login
        if (googleUser == null) {
          setState(() => _isLoading = false);
          return;
        }

        // D. Ambil token (Tanpa kata 'await' dan tanpa accessToken)
        final googleAuth = googleUser.authentication;

        // E. Firebase Auth masuk hanya menggunakan idToken
        final AuthCredential credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        await FirebaseAuth.instance.signInWithCredential(credential);
      }

      // Berhasil! AuthWrapper di main.dart akan otomatis mendeteksi status login
    } catch (e) {
      debugPrint("Google Sign In Error: $e");
      _showErrorToast(
        e.toString(),
      ); // Ini akan memunculkan error aslinya ke layar
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorToast(String actualError) {
    if (!mounted) return;
    ShadToaster.of(context).show(
      ShadToast.destructive(
        title: const Text("Gagal Login"),
        // KITA MUNCULKAN ERROR ASLINYA DI SINI:
        description: Text("Detail: $actualError"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderIcon(),
                const SizedBox(height: 32),
                _buildTitleText(context),
                const SizedBox(height: 64),
                _buildGoogleLoginButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIcon() {
    return Container(
      width: 150,
      height: 150,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Image.asset(
        'assets/icon/app_icon.jpg', // Path sesuai langkah terminal sebelumnya
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildTitleText(BuildContext context) {
    return Column(
      children: [
        Text(
          "CORE-SENTRY", // Nama diperbarui
          textAlign: TextAlign.center,
          style: ShadTheme.of(context).textTheme.h1.copyWith(
            color: Colors.blue.shade900,
            letterSpacing: 1.2, // Memberikan kesan teknis
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Sistem Monitoring Kesehatan & Ibadah Terpadu", // Deskripsi lebih spesifik
          textAlign: TextAlign.center,
          style: ShadTheme.of(context).textTheme.muted,
        ),
      ],
    );
  }

  Widget _buildGoogleLoginButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _handleGoogleSignIn,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 2,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: _isLoading
          ? const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.g_mobiledata_rounded, size: 36, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  "Lanjutkan dengan Google",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
    );
  }
}
