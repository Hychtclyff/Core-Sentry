import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';
import 'package:core_sentry/data/repo/notification_service.dart';
import 'package:core_sentry/logic/checklist_cubit.dart';
import 'package:core_sentry/presentation/widgets/task_card.dart';

class TaskGroupSection extends StatefulWidget {
  final String title;
  final List<ChecklistModel> tasks;
  final Color accentColor;
  final TaskType type;
  final ChecklistRepository repository;

  const TaskGroupSection({
    super.key,
    required this.title,
    required this.tasks,
    required this.accentColor,
    required this.type,
    required this.repository,
  });

  @override
  State<TaskGroupSection> createState() => _TaskGroupSectionState();
}

class _TaskGroupSectionState extends State<TaskGroupSection> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.9);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<ImageSource?> _showImageSourceDialog(BuildContext context) async {
    return showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Unggah Hasil Medis",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: const Text(
          "Dari mana Papa ingin mengambil foto hasil pemeriksaan?",
          style: TextStyle(color: Colors.black87),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: widget.accentColor,
              side: BorderSide(
                color: widget.accentColor.withValues(alpha: 0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.photo_library, size: 18),
            label: const Text("Galeri"),
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.camera_alt, size: 18),
            label: const Text("Kamera"),
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedTasks = List<ChecklistModel>.from(widget.tasks);
    sortedTasks.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: widget.accentColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: widget.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "${widget.tasks.length} Tugas",
                  style: TextStyle(
                    color: widget.accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- FIX TINGGI: Dioptimalkan agar tidak terlalu banyak ruang kosong ---
        SizedBox(
          height: widget.type == TaskType.checkup ? 400 : 310,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            physics: const BouncingScrollPhysics(),
            itemCount: sortedTasks.length,
            itemBuilder: (context, index) {
              final task = sortedTasks[index];

              return Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TaskCard(
                        task: task,
                        onComplete: () async {
                          if (!DateUtils.isSameDay(
                            task.timestamp,
                            DateTime.now(),
                          )) {
                            ShadToaster.of(context).show(
                              const ShadToast.destructive(
                                title: Text("Peringatan"),
                                description: Text(
                                  "Jadwal ini bukan untuk hari ini.",
                                ),
                              ),
                            );
                            return;
                          }

                          if (widget.type == TaskType.checkup) {
                            final source = await _showImageSourceDialog(
                              context,
                            );
                            if (source == null) return;

                            final picker = ImagePicker();
                            final pickedFile = await picker.pickImage(
                              source: source,
                              imageQuality: 70, // Kompresi awal dari kamera
                            );

                            if (pickedFile != null) {
                              _processCheckupUpload(
                                context,
                                task.id,
                                pickedFile,
                              );
                            }
                          } else {
                            context.read<ChecklistCubit>().toggleStatus(
                              task.id,
                              true,
                              context: context,
                            );
                          }
                        },
                      ),
                      if (widget.type == TaskType.checkup)
                        _buildMedicalAttachment(task.imageUrl),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        if (sortedTasks.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: _buildDotsIndicator(sortedTasks.length),
          ),

        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _processCheckupUpload(
    BuildContext context,
    String taskId,
    XFile pickedFile,
  ) async {
    // 1. SIMPAN NAVIGATOR SEBELUM AWAIT
    // Ini memastikan kita punya "kunci" untuk menutup dialog
    // meskipun widget ini nanti terkena rebuild/dispose oleh Stream Firestore.
    final navigator = Navigator.of(context, rootNavigator: true);

    NotificationService().showInstantNotification(
      id: 999,
      title: "Mengunggah...",
      body: "Laporan checkup sedang diproses.",
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => const Dialog(
        backgroundColor: Colors.white,
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.teal),
              SizedBox(width: 24),
              Text(
                "Mengunggah hasil lab...",
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      await widget.repository.completeCheckupWithPhoto(
        taskId: taskId,
        documentFile: File(pickedFile.path),
      );

      // 2. TUTUP DIALOG LANGSUNG PAKAI NAVIGATOR YANG DISIMPAN TADI
      // Tanpa perlu mengecek if (mounted) untuk pop dialog.
      navigator.pop();

      // 3. TAMPILKAN TOAST JIKA WIDGET MASIH ADA
      if (mounted) {
        ShadToaster.of(context).show(
          const ShadToast(
            title: Text("Berhasil"),
            description: Text("Foto hasil lab berhasil disimpan!"),
          ),
        );
      }
    } catch (e) {
      // PASTIKAN DIALOG JUGA DITUTUP SAAT ERROR
      navigator.pop();

      if (mounted) {
        ShadToaster.of(context).show(
          ShadToast.destructive(
            title: const Text("Gagal Unggah"),
            description: Text("Gagal menyimpan foto: $e"),
          ),
        );
      }
    }
  }

  Widget _buildMedicalAttachment(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: OutlinedButton.icon(
        onPressed: () => _showMedicalImageDialog(imageUrl),
        style: OutlinedButton.styleFrom(
          foregroundColor: widget.accentColor,
          side: BorderSide(color: widget.accentColor.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        ),
        icon: const Icon(Icons.document_scanner_rounded, size: 20),
        label: const Text(
          "LIHAT HASIL MEDIS",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }

  void _showMedicalImageDialog(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Hasil Pemeriksaan",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Container(
              height: MediaQuery.of(context).size.height * 0.4,
              width: double.infinity,
              color: Colors.black.withValues(alpha: 0.03),
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ShadButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("TUTUP"),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDotsIndicator(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final isActive = index == _currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 16 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive
                ? widget.accentColor
                : Colors.grey.withValues(alpha: 0.3),
          ),
        );
      }),
    );
  }
}
