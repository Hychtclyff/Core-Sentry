import 'package:flutter/material.dart';

class ModernBottomSheetWrapper extends StatelessWidget {
  final Widget child;
  final double? heightFactor; // Nilai antara 0.0 sampai 1.0

  const ModernBottomSheetWrapper({
    super.key,
    required this.child,
    this.heightFactor,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return FractionallySizedBox(
      // Jika heightFactor null, dia akan menyesuaikan konten
      heightFactor: heightFactor,
      child: Container(
        // Margin membuat efek melayang (floating)
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 30,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize:
              MainAxisSize.min, // Agar container mengecil jika konten sedikit
          children: [
            // 1. Dekorasi Handle (Garis kecil di atas)
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // 2. Konten Utama
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Padding(
                  padding: EdgeInsets.only(
                    // Padding dinamis saat keyboard muncul
                    bottom: bottomInset > 0 ? bottomInset + 16 : 16,
                  ),
                  // Gunakan SingleChildScrollView agar aman dari overflow jika layar kecil
                  child: SingleChildScrollView(child: child),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
