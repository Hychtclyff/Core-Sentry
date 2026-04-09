import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:core_sentry/data/models/checklist_model.dart';

class ReportCard extends StatelessWidget {
  final ChecklistModel item;
  final VoidCallback? onTap;

  const ReportCard({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool isDone = item.isDone;
    final bool isLate = item.isLate ?? false;
    final Color statusColor = !isDone
        ? Colors.blueGrey
        : (isLate ? Colors.orange : Colors.teal);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ShadCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: statusColor.withOpacity(0.1),
                child: Icon(
                  item.type == TaskType.sholat
                      ? Icons.mosque
                      : Icons.medical_services,
                  color: statusColor,
                ),
              ),
              title: Text(
                item.title,
                style: ShadTheme.of(context).textTheme.h4,
              ),
              subtitle: Text(
                "Jadwal: ${DateFormat('HH:mm').format(item.timestamp)} WIB",
              ),
              trailing: ShadBadge(
                backgroundColor: statusColor,
                child: Text(
                  isDone ? "SELESAI" : "PENDING",
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),

            if (isDone) ...[
              const Divider(height: 1),
              if (item.coordinates != null)
                _buildEmbeddedMap(
                  item.coordinates!.latitude,
                  item.coordinates!.longitude,
                ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildReportRow(
                      context,
                      Icons.history,
                      "Waktu Selesai:",
                      "${DateFormat('HH:mm').format(item.updatedAt ?? DateTime.now())} WIB",
                      valueColor: isLate ? Colors.red : Colors.teal,
                    ),
                    const SizedBox(height: 10),
                    if (item.coordinates != null)
                      _buildReportRow(
                        context,
                        Icons.gps_fixed,
                        "Koordinat:",
                        "${item.coordinates!.latitude.toStringAsFixed(5)}, ${item.coordinates!.longitude.toStringAsFixed(5)}",
                        isLink: true,
                        onTap: () => _openGoogleMaps(
                          item.coordinates!.latitude,
                          item.coordinates!.longitude,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmbeddedMap(double lat, double lng) {
    const String mapTilerKey = "r48dKS6UUv0iraBGT84i";
    final String lonLat = "$lng,$lat";
    // URL diperbaiki: Hapus parameter &markers=
    final String staticMapUrl =
        "https://api.maptiler.com/maps/streets-v2/static/$lonLat,15/800x200.png?key=$mapTilerKey";

    return Container(
      height: 120,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.network(
              staticMapUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    ),
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.grey[200],
                child: const Center(
                  child: Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
            // Marker Icon Flutter (Sudah pasti selalu muncul di tengah)
            const Icon(
              Icons.location_on,
              color: Colors.red,
              size: 36,
              shadows: [Shadow(color: Colors.black38, blurRadius: 4)],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    // Gunakan skema HTTPS yang standar agar kompatibel di Android & iOS
    final String googleMapsUrl =
        "https://www.google.com/maps/search/?api=1&query=$lat,$lng";
    final String appleMapsUrl = "https://maps.apple.com/?q=$lat,$lng";

    final Uri uri = Uri.parse(googleMapsUrl);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode
              .externalApplication, // Memaksa buka aplikasi Google Maps jika ada
        );
      } else {
        // Fallback jika tidak bisa buka https (jarang terjadi), coba Apple Maps jika di iOS
        throw 'Could not launch $googleMapsUrl';
      }
    } catch (e) {
      debugPrint("❌ Gagal membuka peta: $e");
      // Jika gagal total, tampilkan pesan ke user
    }
  }

  // --- FUNGSI BARU UNTUK MENAMPILKAN GAMBAR DI DALAM APLIKASI ---
  void _showImageDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // InteractiveViewer memungkinkan user melakukan zoom in/out
            InteractiveViewer(
              panEnabled: true,
              minScale: 0.5,
              maxScale: 4.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(20),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.broken_image, size: 50, color: Colors.grey),
                        SizedBox(height: 10),
                        Text(
                          "Gagal memuat gambar",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Tombol Close (X) di pojok kanan atas
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.cancel, color: Colors.white, size: 36),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportRow(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
    bool isLink = false,
    Color? valueColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 8),
          Text(
            label,
            style: ShadTheme.of(context).textTheme.muted.copyWith(fontSize: 12),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isLink ? Colors.blue : (valueColor ?? Colors.black87),
              decoration: isLink ? TextDecoration.underline : null,
            ),
          ),
        ],
      ),
    );
  }
}
