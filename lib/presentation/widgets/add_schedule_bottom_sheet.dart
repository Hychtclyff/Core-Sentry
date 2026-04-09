import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class AddScheduleBottomSheet extends StatefulWidget {
  final dynamic repository;
  final DateTime selectedDate;

  const AddScheduleBottomSheet({
    super.key,
    required this.repository,
    required this.selectedDate,
  });

  @override
  State<AddScheduleBottomSheet> createState() => _AddScheduleBottomSheetState();
}

class _AddScheduleBottomSheetState extends State<AddScheduleBottomSheet> {
  final formObatKey = GlobalKey<ShadFormState>();
  final formCheckupKey = GlobalKey<ShadFormState>();

  final nameController = TextEditingController();
  final dosageValueController = TextEditingController();
  final durationController = TextEditingController(text: "30");
  final noteController = TextEditingController();

  String selectedUnit = "Tablet";
  String selectedRule = "Sesudah Makan";
  TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);

  final checkupTitleController = TextEditingController();
  final checkupNoteController = TextEditingController();
  late DateTime selectedCheckupDate;
  File? _selectedCheckupDoc;

  bool _isProcessing = false;
  bool _isSyncingSholat = false;
  final List<String> dosageUnits = [
    "Tablet",
    "Kapsul",
    "mg",
    "ml",
    "Sendok Makan",
    "Sendok Teh",
  ];
  final List<String> ruleOptions = [
    "Sesudah Makan",
    "Sebelum Makan",
    "Bersama Makan",
    "Perut Kosong",
    "Lainnya",
  ];

  @override
  void initState() {
    super.initState();
    selectedCheckupDate = widget.selectedDate;
  }

  @override
  void dispose() {
    nameController.dispose();
    dosageValueController.dispose();
    durationController.dispose();
    noteController.dispose();
    checkupTitleController.dispose();
    checkupNoteController.dispose();
    super.dispose();
  }

  void _notify(String title, String message, {bool isError = false}) {
    if (isError) {
      ShadToaster.of(context).show(
        ShadToast.destructive(title: Text(title), description: Text(message)),
      );
    } else {
      ShadToaster.of(
        context,
      ).show(ShadToast(title: Text(title), description: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 223, 3, 3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const TabBar(
              labelColor: Colors.teal,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.teal,
              indicatorWeight: 3,
              labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: [
                Tab(icon: Icon(Icons.medication_rounded), text: "Obat"),
                Tab(
                  icon: Icon(Icons.medical_information_rounded),
                  text: "Medis",
                ),
                Tab(icon: Icon(Icons.mosque_rounded), text: "Sholat"),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TabBarView(
                children: [
                  _buildObatTab(),
                  _buildCheckupTab(),
                  _buildSholatTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildObatTab() {
    return ShadForm(
      key: formObatKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 10),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShadBadge(child: Text("Data Rutin")),
            const SizedBox(height: 12),
            ShadInputFormField(
              controller: nameController,
              label: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.medication, size: 16),
                  SizedBox(width: 8),
                  Text("Nama Obat"),
                ],
              ),
              placeholder: const Text("Contoh: Amlodipine / Paracetamol"),
              validator: (v) =>
                  v.isEmpty ? "Nama obat tidak boleh kosong" : null,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: ShadInputFormField(
                    controller: dosageValueController,
                    label: const Text("Dosis"),
                    placeholder: const Text("500"),
                    keyboardType: TextInputType.number,
                    validator: (v) => v.isEmpty ? "Isi angka" : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Satuan",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ShadSelect<String>(
                        placeholder: const Text("Pilih Satuan"),
                        initialValue: selectedUnit,
                        selectedOptionBuilder: (context, value) => Text(value),
                        options: dosageUnits
                            .map((u) => ShadOption(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedUnit = v!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Aturan Pakai",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadSelect<String>(
              placeholder: const Text("Pilih Aturan"),
              initialValue: selectedRule,
              selectedOptionBuilder: (context, value) => Text(value),
              options: ruleOptions
                  .map((r) => ShadOption(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => setState(() => selectedRule = v!),
            ),
            if (selectedRule == "Lainnya") ...[
              const SizedBox(height: 8),
              ShadInput(
                controller: noteController,
                placeholder: const Text("Tulis aturan manual..."),
              ),
            ],
            const SizedBox(height: 16),
            ShadInputFormField(
              controller: durationController,
              label: const Text("Durasi Konsumsi (Hari)"),
              keyboardType: TextInputType.number,
              placeholder: const Text("30"),
              validator: (v) => int.tryParse(v) == null ? "Wajib angka" : null,
            ),
            const SizedBox(height: 16),
            const Text(
              "Waktu Minum Rutin",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadButton.outline(
              width: double.infinity,
              onPressed: () async {
                final time = await showTimePicker(
                  context: context,
                  initialTime: selectedTime,
                );
                if (time != null) {
                  setState(() => selectedTime = time);
                }
              },
              child: Text("Set Jam: ${selectedTime.format(context)}"),
            ),
            const SizedBox(height: 24),
            ShadButton(
              width: double.infinity,
              enabled: !_isProcessing,
              onPressed: _handleSaveObat,
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Simpan Jadwal Rutin"),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSaveObat() async {
    if (formObatKey.currentState!.validate()) {
      setState(() => _isProcessing = true);
      try {
        final finalRule = selectedRule == "Lainnya"
            ? noteController.text
            : selectedRule;
        await widget.repository.addObatMassal(
          title: nameController.text,
          dosage: "${dosageValueController.text} $selectedUnit",
          note: finalRule,
          durationDays: int.parse(durationController.text),
          setTime: selectedTime,
        );
        _notify(
          "Berhasil",
          "Jadwal obat berhasil dibuat untuk ${durationController.text} hari ke depan.",
        );
        if (mounted) Navigator.pop(context);
      } catch (e) {
        _notify("Gagal Menyimpan", "Terjadi error: $e", isError: true);
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _handleSyncSholat() async {
    setState(() => _isSyncingSholat = true);

    try {
      // Panggil repository!
      String usedCity = await widget.repository.syncDynamicSholat(
        widget.selectedDate,
      );

      _notify(
        "Berhasil",
        "Jadwal sholat untuk wilayah $usedCity telah diperbarui.",
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      _notify(
        "Gagal Sinkronisasi",
        "Pastikan internet menyala: $e",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSyncingSholat = false);
    }
  }

  Widget _buildCheckupTab() {
    return ShadForm(
      key: formCheckupKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ShadBadge(child: Text("Pemeriksaan Medis")),
            const SizedBox(height: 12),
            ShadInputFormField(
              controller: checkupTitleController,
              label: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.biotech_rounded, size: 16),
                  SizedBox(width: 8),
                  Text("Nama Pemeriksaan"),
                ],
              ),
              placeholder: const Text("Cek Darah / Kontrol Dokter"),
              validator: (v) => v.isEmpty ? "Wajib diisi" : null,
            ),
            const SizedBox(height: 16),
            const Text(
              "Tanggal Pemeriksaan",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadButton.outline(
              width: double.infinity,
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedCheckupDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() => selectedCheckupDate = picked);
                }
              },
              child: Text(
                DateFormat('EEEE, dd MMMM yyyy').format(selectedCheckupDate),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Lampiran Dokumen (Opsional)",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            _buildDocPreview(),
            const SizedBox(height: 24),
            ShadButton(
              width: double.infinity,
              enabled: !_isProcessing,
              onPressed: _handleSaveCheckup,
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Simpan Data Medis"),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDocPreview() {
    if (_selectedCheckupDoc != null) {
      return Stack(
        alignment: Alignment.topRight,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              _selectedCheckupDoc!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ShadButton.destructive(
              onPressed: () => setState(() => _selectedCheckupDoc = null),
              child: const Icon(Icons.delete, size: 16),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: ShadButton.outline(
            onPressed: () => _pickDoc(ImageSource.camera),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.camera_alt, size: 16),
                SizedBox(width: 8),
                Text("Kamera"),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ShadButton.outline(
            onPressed: () => _pickDoc(ImageSource.gallery),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image, size: 16),
                SizedBox(width: 8),
                Text("Galeri"),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDoc(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 70);
      if (picked != null) {
        setState(() => _selectedCheckupDoc = File(picked.path));
      }
    } catch (e) {
      _notify("Gagal", "Tidak dapat mengambil gambar: $e", isError: true);
    }
  }

  Future<void> _handleSaveCheckup() async {
    if (checkupTitleController.text.isNotEmpty) {
      setState(() => _isProcessing = true);
      try {
        await widget.repository.addCheckupWithDocument(
          title: checkupTitleController.text,
          date: selectedCheckupDate,
          note: checkupNoteController.text,
          documentFile: _selectedCheckupDoc,
        );
        _notify("Tersimpan", "Data medis berhasil dicatat.");
        if (mounted) Navigator.pop(context);
      } catch (e) {
        _notify("Error", "Gagal upload: $e", isError: true);
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Widget _buildSholatTab() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mosque, size: 64, color: Colors.teal),
          ),
          const SizedBox(height: 24),
          const Text(
            "Sinkronisasi Jadwal",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          const Text(
            "Jadwal sholat akan otomatis menyesuaikan dengan lokasi Bukittinggi dan tanggal yang dipilih.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 32),
          ShadButton.outline(
            width: double.infinity,
            enabled: !_isSyncingSholat,
            onPressed: _handleSyncSholat,
            child: _isSyncingSholat
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text("Sinkronkan Sekarang"),
          ),
        ],
      ),
    );
  }
}
