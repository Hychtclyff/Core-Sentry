import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';
import 'package:core_sentry/logic/checklist_cubit.dart';
import 'package:core_sentry/logic/checklist_state.dart';
import 'package:core_sentry/presentation/widgets/add_schedule_bottom_sheet.dart';
import 'package:core_sentry/presentation/widgets/modern-bottom-sheet-wrapper.dart';

class HealthManagementScreen extends StatefulWidget {
  const HealthManagementScreen({super.key});

  @override
  State<HealthManagementScreen> createState() => _HealthManagementScreenState();
}

class _HealthManagementScreenState extends State<HealthManagementScreen> {
  final formKey = GlobalKey<ShadFormState>();

  @override
  Widget build(BuildContext context) {
    final repository = context.read<ChecklistCubit>().repository;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "Manajemen Kesehatan",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: BlocListener<ChecklistCubit, ChecklistState>(
        listener: (context, state) {
          if (state is ChecklistError) {
            ShadToaster.of(context).show(
              ShadToast.destructive(
                title: const Text("Gagal"),
                description: Text(state.message),
              ),
            );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: ShadTabs(
                value: 'manajemen',
                tabBarConstraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width - 32,
                ),
                tabs: [
                  ShadTab(
                    value: 'manajemen',
                    content: _buildManajemenTab(context),
                    child: SizedBox(
                      width: (MediaQuery.of(context).size.width - 64) / 2,
                      child: _buildTabHeader(
                        Icons.medication_liquid_rounded,
                        'Daftar Medis',
                      ),
                    ),
                  ),
                  ShadTab(
                    value: 'laporan',
                    content: _buildMedisTab(context),
                    child: SizedBox(
                      width: (MediaQuery.of(context).size.width - 64) / 2,
                      child: _buildTabHeader(
                        Icons.analytics_rounded,
                        'Input Vital',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSchedule(context, repository),
        backgroundColor: Colors.teal,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          "Tambah Medis",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildTabHeader(IconData icon, String label) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.max,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  // --- TAB MANAJEMEN MEDIS (GROUPING OBAT & CHECKUP) ---
  Widget _buildManajemenTab(BuildContext context) {
    return BlocBuilder<ChecklistCubit, ChecklistState>(
      builder: (context, state) {
        if (state is ChecklistLoading) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.teal),
          );
        }

        if (state is ChecklistLoaded) {
          final medTasks = state.tasks
              .where(
                (t) => t.type == TaskType.obat || t.type == TaskType.checkup,
              )
              .toList();

          // Grouping Obat
          final Map<String, ChecklistModel> groupedMeds = {};
          // List untuk Dokumen/Foto Medis (yang sudah selesai & ada gambarnya)
          final List<ChecklistModel> medicalDocs =
              state.tasks
                  .where(
                    (t) =>
                        t.isDone &&
                        t.imageUrl != null &&
                        t.imageUrl!.isNotEmpty,
                  )
                  .toList()
                ..sort(
                  (a, b) => b.timestamp.compareTo(a.timestamp),
                ); // Urutkan terbaru

          for (var task in medTasks) {
            if (task.type == TaskType.obat &&
                !groupedMeds.containsKey(task.title)) {
              groupedMeds[task.title] = task;
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- SECTION 1: ARSIP DOKUMEN (HASIL FOTO) ---
              if (medicalDocs.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.folder_shared_rounded,
                        color: Colors.teal,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Arsip Dokumen Medis",
                        style: ShadTheme.of(context).textTheme.h4,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 160,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: medicalDocs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) =>
                        _buildDocumentCard(context, medicalDocs[index]),
                  ),
                ),
              ],

              // --- SECTION 2: DAFTAR OBAT ---
              if (groupedMeds.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 8),
                  child: Text(
                    "Daftar Obat Rutin",
                    style: ShadTheme.of(context).textTheme.h4,
                  ),
                ),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: groupedMeds.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _buildManagementCard(
                    context,
                    groupedMeds.values.elementAt(index),
                  ),
                ),
              ],

              const SizedBox(height: 120),
            ],
          );
        }
        return const Center(child: Text("Gagal memuat data."));
      },
    );
  }

  Widget _buildDocumentCard(BuildContext context, ChecklistModel doc) {
    return GestureDetector(
      onTap: () => _showImagePreview(context, doc),
      child: Container(
        width: 130,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blueGrey.shade50),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Image.network(
                  doc.imageUrl!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade100,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    DateFormat('dd MMM yy').format(doc.timestamp),
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Fungsi untuk preview gambar full screen (bisa dicomot dari ReportCard kamu)
  void _showImagePreview(BuildContext context, ChecklistModel doc) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(doc.imageUrl!, fit: BoxFit.contain),
              ),
            ),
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

  // KARTU MANAJEMEN (Tanpa Checkbox, Ada Tombol Delete/Edit)
  Widget _buildManagementCard(BuildContext context, ChecklistModel task) {
    final bool isObat = task.type == TaskType.obat;
    return ShadCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isObat ? Colors.orange : Colors.blue).withValues(
                alpha: 0.1,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isObat
                  ? Icons.medication_rounded
                  : Icons.medical_information_rounded,
              color: isObat ? Colors.orange : Colors.blue,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (isObat)
                  Text(
                    "Dosis: ${task.dosage ?? '-'}\nWaktu: ${DateFormat('HH:mm').format(task.timestamp)} WIB",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  )
                else
                  Text(
                    "Tanggal: ${DateFormat('dd MMM yyyy').format(task.timestamp)}",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
              ],
            ),
          ),
          // Tombol Aksi (Delete)
          IconButton(
            onPressed: () => _confirmDelete(context, task),
            icon: Icon(
              Icons.delete_outline_rounded,
              color: Colors.red.shade300,
            ),
            tooltip: "Hapus",
          ),
        ],
      ),
    );
  }

  // Dialog Konfirmasi Hapus
  void _confirmDelete(BuildContext context, ChecklistModel task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Hapus Data?"),
        content: Text(
          "Apakah kamu yakin ingin menghapus ${task.type == TaskType.obat ? 'semua jadwal obat' : 'rencana checkup'} '${task.title}'?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // Panggil fungsi hapus di Repository (Perlu ditambahkan di repository)
              try {
                if (task.type == TaskType.obat) {
                  await context
                      .read<ChecklistCubit>()
                      .repository
                      .deleteObatMassal(task.title);
                } else {
                  await context.read<ChecklistCubit>().repository.deleteTask(
                    task.id,
                  );
                }
                ShadToaster.of(
                  context,
                ).show(const ShadToast(description: Text("Berhasil dihapus.")));
                // Refresh list
                context.read<ChecklistCubit>().watchChecklist();
              } catch (e) {
                ShadToaster.of(context).show(
                  ShadToast.destructive(
                    description: Text("Gagal menghapus: $e"),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- TAB LAPORAN VITAL ---
  Widget _buildMedisTab(BuildContext context) {
    return BlocBuilder<ChecklistCubit, ChecklistState>(
      builder: (context, state) {
        if (state is ChecklistLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(color: Colors.teal),
            ),
          );
        }

        if (state is ChecklistLoaded) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Status Kesehatan Terakhir",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey,
                  ),
                ),
                const SizedBox(height: 12),
                _buildLastMedicalDataCard(state),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Divider(),
                ),
                const Text(
                  "Input Laporan Vital Baru",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                ShadForm(
                  key: formKey,
                  child: Column(
                    children: [
                      _buildInputField(
                        'gula_darah',
                        "Gula Darah",
                        "mg/dL",
                        Icons.water_drop,
                        Colors.redAccent,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        'berat_badan',
                        "Berat Badan",
                        "kg",
                        Icons.monitor_weight,
                        Colors.blueAccent,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        'creatinin',
                        "Creatinin",
                        "mg/dL",
                        Icons.biotech_rounded,
                        Colors.orangeAccent,
                      ),
                      const SizedBox(height: 16),
                      _buildInputField(
                        'ureum',
                        "Ureum",
                        "mg/dL",
                        Icons.science_rounded,
                        Colors.purpleAccent,
                      ),
                      const SizedBox(height: 32),
                      ShadButton(
                        width: double.infinity,
                        size: ShadButtonSize.lg,
                        onPressed: _handleSaveMedis,
                        child: const Text("Simpan Data Vital"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return const Center(child: Text("Gagal memuat data medis."));
      },
    );
  }

  Widget _buildLastMedicalDataCard(ChecklistLoaded state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueGrey.shade50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  "Gula Darah",
                  state.gulaDarah,
                  "mg/dL",
                  Colors.redAccent,
                ),
              ),
              Container(height: 30, width: 1, color: Colors.grey.shade200),
              Expanded(
                child: _miniStat(
                  "Berat Badan",
                  state.beratBadan,
                  "kg",
                  Colors.blueAccent,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(),
          ),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  "Creatinin",
                  state.creatin,
                  "mg/dL",
                  Colors.orangeAccent,
                ),
              ),
              Container(height: 30, width: 1, color: Colors.grey.shade200),
              Expanded(
                child: _miniStat(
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

  Widget _miniStat(String label, String val, String unit, Color col) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.blueGrey.shade400,
            fontWeight: FontWeight.w500,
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
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: col,
                ),
              ),
              TextSpan(
                text: " $unit",
                style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade300),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputField(
    String id,
    String label,
    String unit,
    IconData icon,
    Color color,
  ) {
    return ShadInputFormField(
      id: id,
      label: Text("$label ($unit)"),
      placeholder: const Text("Kosongkan jika tidak ada"),
      keyboardType: TextInputType.number,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              msg,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSaveMedis() {
    if (formKey.currentState!.saveAndValidate()) {
      final values = formKey.currentState!.value;

      final gula = values['gula_darah'];
      final berat = values['berat_badan'];
      final creatin = values['creatinin'];
      final ureum = values['ureum'];

      context.read<ChecklistCubit>().updateHealthMetrics(
        gula: (gula == null || gula.toString().isEmpty) ? "-" : gula.toString(),
        berat: (berat == null || berat.toString().isEmpty)
            ? "-"
            : berat.toString(),
        creatin: (creatin == null || creatin.toString().isEmpty)
            ? "-"
            : creatin.toString(),
        ureum: (ureum == null || ureum.toString().isEmpty)
            ? "-"
            : ureum.toString(),
      );

      ShadToaster.of(context).show(
        const ShadToast(description: Text("Statistik kesehatan diperbarui!")),
      );
      formKey.currentState!.reset();
    }
  }

  void _showAddSchedule(BuildContext context, ChecklistRepository repo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ModernBottomSheetWrapper(
        child: AddScheduleBottomSheet(
          repository: repo,
          selectedDate: DateTime.now(),
        ),
      ),
    );
  }
}
