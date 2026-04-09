import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

// PASTIKAN IMPORT INI SESUAI DENGAN LOKASI FILE KAMU
// Jika beda folder, sesuaikan path-nya ya!
import 'package:core_sentry/data/repo/notification_service.dart';

class HeaderSection extends StatelessWidget {
  final String dateStr;
  final String location;
  final double progress;
  final String gulaDarah;
  final String beratBadan;
  final String creatin;
  final String ureum;

  const HeaderSection({
    super.key,
    required this.dateStr,
    this.location = "Mencari lokasi...",
    required this.progress,
    this.gulaDarah = "-",
    this.beratBadan = "-",
    this.creatin = "-",
    this.ureum = "-",
  });

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final hour = DateTime.now().hour;
    String greeting = hour < 12
        ? "Pagi"
        : (hour < 15 ? "Siang" : (hour < 18 ? "Sore" : "Malam"));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- SALAM & PROGRESS RING ---
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Selamat $greeting, Pa!",
                    style: theme.textTheme.h3.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey.shade900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildSubInfo(
                    Icons.calendar_today_rounded,
                    dateStr,
                    Colors.blueGrey.shade500,
                  ),
                  const SizedBox(height: 4),
                  _buildSubInfo(
                    Icons.location_on_rounded,
                    location,
                    Colors.teal.shade600,
                  ),
                ],
              ),
            ),
            _buildProgressRing(progress),
          ],
        ),

        const SizedBox(height: 24),

        // --- GRID STATISTIK VITAL ---
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 12) / 2;
            return Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatCard(
                      cardWidth,
                      "Gula Darah",
                      gulaDarah,
                      "mg/dL",
                      Icons.water_drop_rounded,
                      Colors.redAccent,
                    ),
                    _buildStatCard(
                      cardWidth,
                      "Berat Badan",
                      beratBadan,
                      "kg",
                      Icons.monitor_weight_rounded,
                      Colors.blueAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatCard(
                      cardWidth,
                      "Creatinin",
                      creatin,
                      "mg/dL",
                      Icons.biotech_rounded,
                      Colors.orangeAccent,
                    ),
                    _buildStatCard(
                      cardWidth,
                      "Ureum",
                      ureum,
                      "mg/dL",
                      Icons.science_rounded,
                      Colors.purpleAccent,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSubInfo(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color.withValues(alpha: 0.8)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: color,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    double width,
    String label,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.blueGrey.shade50),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blueGrey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey.shade900,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.blueGrey.shade400,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressRing(double progress) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress),
      duration: const Duration(milliseconds: 1500),
      curve: Curves.easeOutBack,
      builder: (context, value, _) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.teal.withValues(alpha: 0.15),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                value: value,
                color: Colors.teal.shade400,
                backgroundColor: Colors.teal.shade50,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
              ),
            ),
            Text(
              "${(value * 100).toInt()}%",
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
