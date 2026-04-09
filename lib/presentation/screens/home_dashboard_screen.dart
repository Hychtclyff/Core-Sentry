import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:core_sentry/data/models/checklist_model.dart';
import 'package:core_sentry/data/repo/checklist_repository.dart';
import 'package:core_sentry/data/repo/notification_service.dart';
import 'package:core_sentry/logic/checklist_cubit.dart';
import 'package:core_sentry/logic/checklist_state.dart';
import 'package:core_sentry/logic/notification_manager.dart';
import 'package:core_sentry/presentation/screens/child-monitoring-screen.dart';
import 'package:core_sentry/presentation/screens/health-management-screen.dart';
import 'package:core_sentry/presentation/widgets/circular-blur-container.dart';

import 'package:core_sentry/presentation/widgets/sholat_group_view.dart';
import 'package:core_sentry/presentation/widgets/task_group_section.dart';
import 'package:core_sentry/presentation/widgets/empty_state_card.dart';
import 'package:core_sentry/presentation/widgets/header_section.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final DateTime _selectedDate = DateTime.now();
  String _currentLocation = "Mencari lokasi...";
  int _currentIndex = 0;
  String? _userRole;

  // Daftar halaman untuk navigasi bawah (Role Anak)
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HealthManagementScreen(), // Index 0
      const ChildMonitoringScreen(), // Index 1
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApplication();
    });
  }

  Future<void> _initializeApplication() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null && user.email != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.email)
            .get();

        if (mounted && doc.exists) {
          final role = doc.data()?['role'] as String?;
          setState(() {
            _userRole = role ?? 'ortu';

            // Jika Anak, otomatis buka tab ke-2 (Monitor)
            // Index 1 karena list _pages hanya ada 2 item
            if (_userRole == 'anak') {
              _currentIndex = 1;
            }
          });
        }
      } catch (e) {
        debugPrint("Gagal mengambil role: $e");
      }
    }

    // Fallback jika role gagal diambil
    if (mounted && _userRole == null) {
      setState(() => _userRole = 'ortu');
    }

    // Inisialisasi Fitur HP
    if (!kIsWeb) {
      await _requestPermissions();
    }
    await _loadLocation();

    if (!mounted) return;

    // Sinkronisasi Data Checklist
    final cubit = context.read<ChecklistCubit>();
    await cubit.syncDynamicSholat(_selectedDate);
    await cubit.repository.evaluateMissedPrayers();
    cubit.watchChecklist();

    // Inisialisasi Notifikasi Berdasarkan Role
    if (!kIsWeb) {
      if (_userRole == 'ortu') {
        final todaysTasks = await cubit.repository
            .getDailyTasksForNotification();
        await NotificationManager().setupDailyReminders(todaysTasks);
        debugPrint("🔔 Mode Ortu: Pengingat dijadwalkan.");
      } else {
        // Mode Anak tidak butuh notifikasi lokal jadwal ortu
        await NotificationService().cancelAll();
        debugPrint("🔕 Mode Anak: Notifikasi lokal dibersihkan.");
      }
    }
  }

  Future<void> _requestPermissions() async {
    await [
      Permission.notification,
      Permission.scheduleExactAlarm,
      Permission.locationWhenInUse,
    ].request();
  }

  Future<void> _loadLocation() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _currentLocation = prefs.getString('last_known_city') ?? "Jambi";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. Loading saat mengecek Role
    if (_userRole == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Colors.teal)),
      );
    }

    // 2. Jika Role ORTU -> Tampilkan Dashboard Utama (Tanpa Navigasi Bawah)
    if (_userRole == 'ortu') {
      return _buildMainDashboard(context);
    }

    // 3. Jika Role ANAK -> Tampilkan Layar dengan 2 Tab Navigasi
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.health_and_safety_rounded),
            label: 'Manajemen',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_rounded),
            label: 'Monitor',
          ),
        ],
      ),
    );
  }

  // Widget Dashboard Khusus Ortu
  Widget _buildMainDashboard(BuildContext context) {
    final dateStr = DateFormat('EEEE, dd MMM', 'id_ID').format(_selectedDate);
    final repository = context.read<ChecklistCubit>().repository;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: BlocListener<ChecklistCubit, ChecklistState>(
        listener: (context, state) {
          if (state is ChecklistError) {
            ShadToaster.of(context).show(
              ShadToast.destructive(
                title: const Text("Peringatan"),
                description: Text(state.message),
              ),
            );
          }
        },
        child: Stack(
          children: [
            _buildBackgroundDecor(),
            SafeArea(
              child: BlocBuilder<ChecklistCubit, ChecklistState>(
                builder: (context, state) {
                  if (state is ChecklistLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.teal),
                    );
                  }

                  if (state is ChecklistLoaded) {
                    final dailyData = state.tasks
                        .where(
                          (t) =>
                              DateUtils.isSameDay(t.timestamp, _selectedDate),
                        )
                        .toList();

                    return CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                            child: HeaderSection(
                              dateStr: dateStr,
                              progress: state.progress,
                              location: _currentLocation,
                              gulaDarah: state.gulaDarah,
                              beratBadan: state.beratBadan,
                              creatin: state.creatin,
                              ureum: state.ureum,
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.only(top: 20, bottom: 100),
                          sliver: _buildTaskSlivers(dailyData, repository),
                        ),
                      ],
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskSlivers(
    List<ChecklistModel> dailyData,
    ChecklistRepository repository,
  ) {
    final pendingTasks = dailyData.where((t) => !t.isDone).toList();

    if (pendingTasks.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: EmptyStateCard(),
        ),
      );
    }

    final sholat = pendingTasks
        .where((t) => t.type == TaskType.sholat)
        .toList();
    final obat = pendingTasks.where((t) => t.type == TaskType.obat).toList();
    final checkup = pendingTasks
        .where((t) => t.type == TaskType.checkup)
        .toList();

    return SliverList(
      delegate: SliverChildListDelegate([
        if (sholat.isNotEmpty)
          _buildWrappedSection(
            SholatGroupView(
              tasks: sholat,
              accentColor: Colors.teal,
              onTaskComplete: (id) => context
                  .read<ChecklistCubit>()
                  .toggleStatus(id, true, context: context),
            ),
          ),
        if (obat.isNotEmpty)
          _buildWrappedSection(
            TaskGroupSection(
              title: "Jadwal Obat",
              tasks: obat,
              accentColor: Colors.orange.shade800,
              type: TaskType.obat,
              repository: repository,
            ),
          ),
        if (checkup.isNotEmpty)
          _buildWrappedSection(
            TaskGroupSection(
              title: "Checkup Medis",
              tasks: checkup,
              accentColor: Colors.purple.shade700,
              type: TaskType.checkup,
              repository: repository,
            ),
          ),
      ]),
    );
  }

  Widget _buildWrappedSection(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    child: child,
  );

  Widget _buildBackgroundDecor() {
    return Stack(
      children: [
        Positioned(
          top: -50,
          right: -50,
          child: CircularBlurContainer(
            color: Colors.teal.withValues(alpha: 0.12),
            size: 280,
          ),
        ),
        Positioned(
          bottom: 150,
          left: -80,
          child: CircularBlurContainer(
            color: Colors.purple.withValues(alpha: 0.08),
            size: 350,
          ),
        ),
      ],
    );
  }
}
