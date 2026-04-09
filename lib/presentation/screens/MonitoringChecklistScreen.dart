import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:intl/intl.dart';
import 'package:core_sentry/presentation/widgets/report_card.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';

class MonitoringChecklistScreen extends StatelessWidget {
  final ChecklistRepository _repository = ChecklistRepository();

  MonitoringChecklistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Log Aktivitas Papa",
              style: ShadTheme.of(context).textTheme.h4,
            ),
            Text(
              DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(DateTime.now()),
              style: ShadTheme.of(
                context,
              ).textTheme.muted.copyWith(fontSize: 12),
            ),
          ],
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
      ),
      body: StreamBuilder<List<ChecklistModel>>(
        stream: _repository.getDailyChecklist(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          }
          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return Center(
              child: Text(
                "Belum ada data aktivitas hari ini.",
                style: ShadTheme.of(context).textTheme.muted,
              ),
            );
          }

          // --- LOGIKA GROUPING DATA ---
          final sholatTasks = data
              .where((t) => t.type == TaskType.sholat)
              .toList();
          final obatTasks = data.where((t) => t.type == TaskType.obat).toList();
          final checkupTasks = data
              .where((t) => t.type == TaskType.checkup)
              .toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverPadding(padding: EdgeInsets.only(top: 16)),

              if (sholatTasks.isNotEmpty)
                _buildTaskGroup(
                  context,
                  "Ibadah Sholat",
                  Icons.mosque_rounded,
                  Colors.teal,
                  sholatTasks,
                ),

              if (obatTasks.isNotEmpty)
                _buildTaskGroup(
                  context,
                  "Jadwal Minum Obat",
                  Icons.medication_liquid_rounded,
                  Colors.orange.shade700,
                  obatTasks,
                ),

              if (checkupTasks.isNotEmpty)
                _buildTaskGroup(
                  context,
                  "Checkup Medis",
                  Icons.monitor_heart_rounded,
                  Colors.purple.shade600,
                  checkupTasks,
                ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          );
        },
      ),
    );
  }

  // --- WIDGET GROUPING ---
  Widget _buildTaskGroup(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    List<ChecklistModel> tasks,
  ) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Header Group
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey.shade900,
                  ),
                ),
              ],
            ),
          ),
          // List Cards dalam Group
          ...tasks.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _showMonitoringDetail(context, item),
                child: ReportCard(item: item),
              ),
            ),
          ),
          const SizedBox(height: 8), // Jarak antar grup
        ]),
      ),
    );
  }

  void _showMonitoringDetail(BuildContext context, ChecklistModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: ShadTheme.of(context).textTheme.h3,
                          ),
                        ),
                        ShadBadge(child: Text(item.type.name.toUpperCase())),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Jadwal: ${DateFormat('HH:mm').format(item.timestamp)} WIB",
                      style: ShadTheme.of(context).textTheme.muted,
                    ),
                    if (item.isDone && item.updatedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          "Dikerjakan pada: ${DateFormat('HH:mm').format(item.updatedAt!)} WIB",
                          style: TextStyle(
                            color: (item.isLate ?? false)
                                ? Colors.orange.shade700
                                : Colors.teal,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    const Divider(height: 40),

                    // LOKASI (Khusus Sholat atau jika ada koordinat)
                    if (item.type == TaskType.sholat ||
                        item.coordinates != null) ...[
                      Text(
                        "Titik Lokasi Papa",
                        style: ShadTheme.of(context).textTheme.h4,
                      ),
                      const SizedBox(height: 12),
                      _InteractiveMap(item: item),
                      const SizedBox(height: 24),
                    ],

                    // DOKUMEN / FOTO (Khusus Checkup)
                    if (item.type == TaskType.checkup) ...[
                      Text(
                        "Foto Hasil Checkup",
                        style: ShadTheme.of(context).textTheme.h4,
                      ),
                      const SizedBox(height: 12),
                      _buildImageResult(context, item.imageUrl),
                      const SizedBox(height: 24),
                    ],

                    Text(
                      "Catatan Tambahan",
                      style: ShadTheme.of(context).textTheme.h4,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.note ?? "Tidak ada catatan.",
                      style: ShadTheme.of(context).textTheme.p,
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageResult(BuildContext context, String? url) {
    if (url == null || url.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.grey.shade300,
            style: BorderStyle.solid,
          ),
        ),
        child: const Center(
          child: Text(
            "Belum ada dokumen yang diunggah.",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _showFullScreenImage(context, url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(
          url,
          height: 250,
          width: double.infinity,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: 250,
              width: double.infinity,
              color: Colors.grey.shade100,
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            height: 250,
            width: double.infinity,
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image, color: Colors.grey, size: 50),
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            InteractiveViewer(child: Image.network(url)),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- WIDGET MAP ---
class _InteractiveMap extends StatelessWidget {
  final ChecklistModel item;
  const _InteractiveMap({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.coordinates == null) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: Text("Koordinat lokasi tidak tersedia.")),
      );
    }

    final lat = item.coordinates!.latitude;
    final lng = item.coordinates!.longitude;

    return Column(
      children: [
        SizedBox(
          height: 250,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: MaplibreMap(
              styleString:
                  "https://api.maptiler.com/maps/streets-v2/style.json?key=r48dKS6UUv0iraBGT84i",
              initialCameraPosition: CameraPosition(
                target: LatLng(lat, lng),
                zoom: 14,
              ),
              onMapCreated: (controller) {
                controller.addSymbol(
                  SymbolOptions(
                    geometry: LatLng(lat, lng),
                    iconImage: "marker-15",
                    iconSize: 2.0,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        ShadButton.secondary(
          size: ShadButtonSize.sm,
          onPressed: () async {
            final url =
                "https://www.google.com/maps/search/?api=1&query=$lat,$lng";
            if (await canLaunchUrl(Uri.parse(url))) {
              await launchUrl(Uri.parse(url));
            }
          },
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.explore_rounded, size: 16),
              SizedBox(width: 8),
              Text("Buka di Google Maps"),
            ],
          ),
        ),
      ],
    );
  }
}
