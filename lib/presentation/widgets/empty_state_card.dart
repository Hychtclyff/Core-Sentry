import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ShadCard(
      padding: const EdgeInsets.all(24),
      // Menggunakan standar baru withValues agar tidak deprecated
      backgroundColor: Colors.white.withValues(alpha: 0.6),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.celebration,
              size: 48, // Sedikit lebih besar agar lebih menarik
              color: Colors.teal,
            ),
            const SizedBox(height: 20),
            Text(
              "Semua Selesai!",
              style: ShadTheme.of(
                context,
              ).textTheme.h3.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Hebat! Papa sudah menyelesaikan semua jadwal atau tidak ada aktivitas tertunda untuk tanggal ini.",
              textAlign: TextAlign.center,
              style: ShadTheme.of(context).textTheme.muted,
            ),
          ],
        ),
      ),
    );
  }
}
