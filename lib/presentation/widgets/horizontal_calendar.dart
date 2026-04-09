import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HorizontalCalendar extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;

  const HorizontalCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  State<HorizontalCalendar> createState() => _HorizontalCalendarState();
}

class _HorizontalCalendarState extends State<HorizontalCalendar> {
  late ScrollController _scrollController;
  late List<DateTime> _days;

  @override
  void initState() {
    super.initState();
    // Generate 15 hari (7 lalu, hari ini, 7 depan)
    _days = List.generate(
      15,
      (index) => DateTime.now().add(Duration(days: index - 7)),
    );

    // MENGATUR POSISI AWAL SCROLL (Auto-Geser)
    // Index hari ini adalah 7.
    // Lebar item (65) + margin (12) = 77.
    // Posisi hari ini: 7 * 77 = 539. Kita kurangi ~140 agar posisinya pas di tengah layar HP.
    _scrollController = ScrollController(initialScrollOffset: 400.0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100, // Sedikit lebih tinggi agar shadow tidak terpotong
      child: ListView.builder(
        controller: _scrollController, // KUNCI UTAMA AUTO-SCROLL
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: _days.length,
        itemBuilder: (context, index) {
          final date = _days[index];
          final isSelected = DateUtils.isSameDay(date, widget.selectedDate);
          final dayName = DateFormat('EEE').format(date);

          return GestureDetector(
            onTap: () =>
                widget.onDateSelected(date), // Tetap panggil seperti biasa
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 65,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.teal.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected
                      ? Colors.teal.withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.teal.withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayName.toUpperCase(),
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black54,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "${date.day}",
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void didUpdateWidget(covariant HorizontalCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika tanggal dipilih berubah dari luar, kita bisa geser scroll-nya
    if (oldWidget.selectedDate != widget.selectedDate) {
      _scrollToSelectedDate();
    }
  }

  void _scrollToSelectedDate() {
    final index = _days.indexWhere(
      (d) => DateUtils.isSameDay(d, widget.selectedDate),
    );
    if (index != -1) {
      // Lebar item 65 + margin 12 (6+6) = 77
      double offset =
          (index * 77.0) - 140.0; // 140 adalah adjustment agar ke tengah
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          offset,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    }
  }
}
