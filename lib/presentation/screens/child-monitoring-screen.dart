import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

// Import Data & Logic
import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/logic/checklist_cubit.dart';
import 'package:core_sentry/logic/checklist_state.dart';

// Ganti import ini sesuai dengan lokasi file ReportCard kamu
import 'package:core_sentry/presentation/widgets/report_card.dart';

class ChildMonitoringScreen extends StatefulWidget {
  const ChildMonitoringScreen({super.key});

  @override
  State<ChildMonitoringScreen> createState() => _ChildMonitoringScreenState();
}

class _ChildMonitoringScreenState extends State<ChildMonitoringScreen> {
  DateTime _selectedDate = DateTime.now();

  // State lokal untuk menampung data lokasi secara asinkron
  List<Map<String, dynamic>> _locations = [];
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  // Mengambil data lokasi jejak Papa (tracking_lokasi)
  Future<void> _loadLocations() async {
    if (!mounted) return;
    setState(() => _isLoadingLocation = true);
    try {
      final repo = context.read<ChecklistCubit>().repository;
      final data = await repo.getChildMonitoringData(_selectedDate);
      if (mounted) {
        setState(() {
          _locations = List<Map<String, dynamic>>.from(data['locations'] ?? []);
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  void _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.teal),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadLocations(); // Refresh lokasi jika tanggal ganti
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "Monitoring Papa",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          ShadButton.ghost(
            onPressed: () => _selectDate(context),
            child: const Icon(Icons.calendar_month, color: Colors.teal),
          ),
        ],
      ),
      body: BlocBuilder<ChecklistCubit, ChecklistState>(
        builder: (context, state) {
          if (state is ChecklistLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          }

          if (state is! ChecklistLoaded) {
            return const Center(child: Text("Gagal memuat data monitoring."));
          }

          // Filter tugas berdasarkan tanggal yang dipilih
          final tasks = state.tasks
              .where((t) => DateUtils.isSameDay(t.timestamp, _selectedDate))
              .toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // --- 1. HEADER MEDIS ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildMedicalHeader(state),
                ),
              ),

              // --- 2. JEJAK LOKASI ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Jejak Lokasi Hari Ini",
                        style: ShadTheme.of(context).textTheme.h4,
                      ),
                      const SizedBox(height: 12),
                      _isLoadingLocation
                          ? const SizedBox(
                              height: 250,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : _LocationHistoryMap(locations: _locations),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // --- 3. GROUPED TASKS MENGGUNAKAN REPORT CARD ---
              _buildTaskSection(
                context,
                "Ibadah Sholat",
                tasks.where((t) => t.type == TaskType.sholat).toList(),
              ),
              _buildTaskSection(
                context,
                "Konsumsi Obat",
                tasks.where((t) => t.type == TaskType.obat).toList(),
              ),
              _buildTaskSection(
                context,
                "Checkup Medis",
                tasks.where((t) => t.type == TaskType.checkup).toList(),
              ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMedicalHeader(ChecklistLoaded state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.blueGrey.shade50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.analytics_rounded,
                size: 18,
                color: Colors.blueGrey.shade400,
              ),
              const SizedBox(width: 8),
              Text(
                "Status Kesehatan Terakhir",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _medStat(
                  "Gula Darah",
                  state.gulaDarah,
                  "mg/dL",
                  Colors.redAccent,
                ),
              ),
              Container(height: 40, width: 1, color: Colors.blueGrey.shade50),
              Expanded(
                child: _medStat(
                  "Berat Badan",
                  state.beratBadan,
                  "kg",
                  Colors.blueAccent,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Colors.blueGrey.shade50, thickness: 1),
          ),
          Row(
            children: [
              Expanded(
                child: _medStat(
                  "Creatinin",
                  state.creatin,
                  "mg/dL",
                  Colors.orangeAccent,
                ),
              ),
              Container(height: 40, width: 1, color: Colors.blueGrey.shade50),
              Expanded(
                child: _medStat(
                  "Ureum",
                  state.ureum,
                  "mg/dL",
                  Colors.purpleAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _medStat(String label, String val, String unit, Color col) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.blueGrey.shade400,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            style: TextStyle(color: Colors.blueGrey.shade900),
            children: [
              TextSpan(
                text: val,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: col,
                ),
              ),
              TextSpan(
                text: " $unit",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.blueGrey.shade300,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaskSection(
    BuildContext context,
    String title,
    List<ChecklistModel> list,
  ) {
    if (list.isEmpty) return const SliverToBoxAdapter(child: SizedBox());

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          // Index 0 digunakan untuk judul kategori
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12, top: 8),
              child: Text(title, style: ShadTheme.of(context).textTheme.h4),
            );
          }

          final task = list[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ReportCard(
              item: task,
              onTap: () => _showMonitoringDetail(context, task),
            ),
          );
        }, childCount: list.length + 1),
      ),
    );
  }

  void _showMonitoringDetail(BuildContext context, ChecklistModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(item.title, style: ShadTheme.of(context).textTheme.h2),
              const SizedBox(height: 10),
              ShadBadge(child: Text(item.type.name.toUpperCase())),
              const Divider(height: 40),

              if (item.coordinates != null) ...[
                Text(
                  "Lokasi Selesai (Detail Peta)",
                  style: ShadTheme.of(context).textTheme.h4,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 250,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: MapLibreMap(
                      styleString:
                          "https://api.maptiler.com/maps/streets-v2/style.json?key=r48dKS6UUv0iraBGT84i",
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          item.coordinates!.latitude,
                          item.coordinates!.longitude,
                        ),
                        zoom: 15,
                      ),
                      onMapCreated: (MapLibreMapController controller) {
                        // Menggunakan addCircle agar lebih aman dan pasti muncul
                        controller.addCircle(
                          CircleOptions(
                            geometry: LatLng(
                              item.coordinates!.latitude,
                              item.coordinates!.longitude,
                            ),
                            circleColor: "#E53935", // Warna merah
                            circleRadius: 8, // Ukuran titik
                            circleStrokeColor: "#FFFFFF", // Garis pinggir putih
                            circleStrokeWidth: 2,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              Text("Catatan:", style: ShadTheme.of(context).textTheme.h4),
              Text(
                item.note ?? "Tidak ada catatan.",
                style: ShadTheme.of(context).textTheme.p,
              ),

              // --- TAMBAHKAN BAGIAN INI UNTUK MENAMPILKAN GAMBAR ---
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  "Hasil Lampiran / Medis",
                  style: ShadTheme.of(context).textTheme.h4,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    item.imageUrl!,
                    width: double.infinity,
                    fit: BoxFit
                        .contain, // Menggunakan contain agar gambar medis tidak terpotong
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: 200,
                        color: Colors.grey[50],
                        child: const Center(
                          child: CircularProgressIndicator(color: Colors.teal),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              color: Colors.grey,
                              size: 40,
                            ),
                            SizedBox(height: 8),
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
              ],
              // -----------------------------------------------------
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationHistoryMap extends StatelessWidget {
  final List<Map<String, dynamic>> locations;
  const _LocationHistoryMap({required this.locations});

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: Text("Belum ada data lokasi")),
      );
    }
    final center = LatLng(locations.first['lat'], locations.first['lng']);
    return SizedBox(
      height: 250,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: MapLibreMap(
          styleString:
              "https://api.maptiler.com/maps/streets-v2/style.json?key=r48dKS6UUv0iraBGT84i",
          initialCameraPosition: CameraPosition(target: center, zoom: 12),
          onMapCreated: (MapLibreMapController controller) {
            for (var loc in locations) {
              controller.addCircle(
                CircleOptions(
                  geometry: LatLng(loc['lat'], loc['lng']),
                  circleColor: "#009688",
                  circleRadius: 12,
                  circleOpacity: 0.3,
                ),
              );
            }
          },
        ),
      ),
    );
  }
}
