import 'dart:async';
import 'dart:ui';

import 'package:adhan/adhan.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../services/notification_service.dart';
import '../services/prayer_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const gold = Color(0xFFFFD27A);

  late Coordinates _coords;
  List<PrayerItem> _today = [];
  PrayerItem? _next;
  Duration _left = Duration.zero;
  final Set<String> _muted = {}; // prayers with alerts turned off
  Timer? _timer;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _coords = await PrayerService.getCoordinates();
    _today = PrayerService.forDate(_coords, DateTime.now());
    _computeNext();
    await NotificationService.scheduleWeek(_coords, _muted);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    if (mounted) setState(() => _loading = false);
  }

  void _computeNext() {
    final now = DateTime.now();
    final upcoming = _today.where((p) => p.time.isAfter(now));
    _next = upcoming.isNotEmpty
        ? upcoming.first
        : PrayerService.forDate(
            _coords,
            now.add(const Duration(days: 1)),
          ).first;
    _left = _next!.time.difference(now);
  }

  void _tick() {
    if (_next == null) return;
    final diff = _next!.time.difference(DateTime.now());
    if (diff.isNegative) {
      _today = PrayerService.forDate(_coords, DateTime.now());
      _computeNext();
    } else {
      _left = diff;
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggle(String name) async {
    setState(
      () => _muted.contains(name) ? _muted.remove(name) : _muted.add(name),
    );
    await NotificationService.scheduleWeek(_coords, _muted);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image (falls back to gradient if missing)
          Image.asset(
            'assets/images/mosque_bg.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0B3D2E), Color(0xFF06191A)],
                ),
              ),
            ),
          ),
          // Dark overlay so text is readable
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Color(0xE6000000)],
              ),
            ),
          ),
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: gold))
                : _content(),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Header
        Row(
          children: [
            const Icon(Icons.mosque, color: gold, size: 30),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Salat Alert',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: 'Test alert',
              icon: const Icon(Icons.notifications_active, color: gold),
              onPressed: () async {
                await NotificationService.scheduleTest();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Test alert in 5 seconds...')),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
            style: TextStyle(fontSize: 24, color: gold),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            DateFormat('EEEE, d MMMM y').format(DateTime.now()),
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        const SizedBox(height: 24),

        // Next prayer card
        _glass(
          child: Column(
            children: [
              const Text(
                'NEXT PRAYER',
                style: TextStyle(letterSpacing: 2, color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                _next!.arabic,
                style: const TextStyle(fontSize: 34, color: gold),
              ),
              Text(
                _next!.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _fmt(_left),
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w300,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'at ${DateFormat.jm().format(_next!.time)}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Prayer list
        ..._today.map(_prayerTile),
      ],
    );
  }

  Widget _prayerTile(PrayerItem p) {
    final isNext = _next?.name == p.name && _next!.time.day == p.time.day;
    final muted = _muted.contains(p.name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _glass(
        highlight: isNext,
        child: Row(
          children: [
            Icon(p.icon, color: isNext ? gold : Colors.white70, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(p.arabic, style: const TextStyle(color: Colors.white54)),
                ],
              ),
            ),
            Text(
              DateFormat.jm().format(p.time),
              style: TextStyle(
                fontSize: 18,
                color: isNext ? gold : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              icon: Icon(
                muted ? Icons.notifications_off : Icons.notifications_active,
                color: muted ? Colors.white38 : gold,
              ),
              onPressed: () => _toggle(p.name),
            ),
          ],
        ),
      ),
    );
  }

  // Frosted-glass card
  Widget _glass({required Widget child, bool highlight = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0x26FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: highlight ? gold : const Color(0x33FFFFFF),
              width: highlight ? 1.5 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
