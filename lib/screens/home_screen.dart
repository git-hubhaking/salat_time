import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../services/strings.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color gold = Color(0xFFFFD27A);
  Coordinates? _coords;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await SettingsService.load();
    final c = await PrayerService.getCoordinates();
    if (!mounted) return;
    setState(() => _coords = c);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    await _reschedule();
  }

  Future<void> _reschedule() async {
    try {
      await NotificationService.scheduleWeek(_coords!);
    } catch (e) {
      debugPrint('Scheduling failed: $e');
    }
  }

  Future<void> _apply(VoidCallback change) async {
    setState(change);
    await SettingsService.save();
    await _reschedule();
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  String _time(DateTime d) => L.digits(DateFormat.jm(L.lang.value).format(d));

  String _left(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return L.digits(
      '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}',
    );
  }

  String _soundName(String key) => switch (key) {
    '' => L.t('default'),
    'azan' => L.t('azan'),
    'azan2' => '${L.t('azan')} ${L.digits('2')}',
    _ => SettingsService.customName ?? '',
  };

  Future<void> _pickJamaat(PrayerItem p) async {
    final current = SettingsService.jamaatTime(p.name, p.time);
    final t = await showTimePicker(
      context: context,
      helpText: L.t('pickHelp', L.t(p.name)),
      confirmText: L.t('ok'),
      cancelText: L.t('cancel'),
      initialTime: TimeOfDay.fromDateTime(current ?? p.time),
    );
    if (t == null || !mounted) return;
    final minutes = t.hour * 60 + t.minute;
    final diff = minutes - (p.time.hour * 60 + p.time.minute);
    if (diff < 0) {
      _say(L.t('early', L.t(p.name)));
      return;
    }
    await _apply(
      () =>
          SettingsService.jamaat[p.name] = p.name == 'Maghrib' ? diff : minutes,
    );
  }

  Future<void> _pickSound() async {
    try {
      final file = await const MethodChannel('salat_time/sound')
          .invokeMapMethod<String, String>('pick');
      if (file == null || !mounted) return;
      await _apply(() {
        SettingsService.customUri = file['uri'];
        SettingsService.customName = file['name'];
        SettingsService.sound = 'custom';
      });
    } on PlatformException catch (_) {
      if (mounted) _say(L.t('fileError'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/mosque_bg.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF0B3D2E)),
          ),
          const ColoredBox(color: Color(0x99000000)),
          SafeArea(
            child: _coords == null
                ? const Center(child: CircularProgressIndicator(color: gold))
                : _content(),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    final now = DateTime.now();
    final today = PrayerService.forDate(_coords!, now);
    final tomorrow = PrayerService.forDate(
      _coords!,
      DateTime(now.year, now.month, now.day + 1, 12),
    );

    // (text key, prayer, time)
    final events =
        <(String, String, DateTime)>[
            for (final p in [...today, ...tomorrow]) ...[
              ('nextWaqt', p.name, p.time),
              if (SettingsService.jamaatTime(p.name, p.time) case final j?)
                ('nextJamaat', p.name, j),
            ],
          ].where((e) => e.$3.isAfter(now)).toList()
          ..sort((a, b) => a.$3.compareTo(b.$3));
    final next = events.first;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.mosque, color: gold, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                L.t('app'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.language, color: gold),
              onSelected: (code) async {
                await L.set(code);
                if (!mounted) return;
                setState(() {});
                await _reschedule(); // notifications use the new language
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'bn', child: Text('বাংলা')),
                PopupMenuItem(value: 'en', child: Text('English')),
                PopupMenuItem(value: 'ar', child: Text('العربية')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 24, color: gold),
          ),
        ),
        Center(
          child: Text(
            L.digits(DateFormat('EEEE, d MMMM y', L.lang.value).format(now)),
          ),
        ),
        const SizedBox(height: 16),
        _card(
          Column(
            children: [
              Text(
                L.t(next.$1, L.t(next.$2)),
                style: const TextStyle(fontSize: 20),
              ),
              Text(
                _left(next.$3.difference(now)),
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 44, color: gold),
              ),
              Text('${L.t('at')} ${_time(next.$3)}'),
            ],
          ),
        ),
        _card(
          Row(
            children: [
              const Icon(Icons.music_note, color: gold),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  underline: const SizedBox(),
                  value:
                      SettingsService.sounds.containsKey(SettingsService.sound)
                      ? SettingsService.sound
                      : '',
                  items: [
                    for (final key in SettingsService.sounds.keys)
                      DropdownMenuItem(
                        value: key,
                        child: Text(
                          _soundName(key),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => _apply(() => SettingsService.sound = v!),
                ),
              ),
              TextButton(
                onPressed: () async {
                  await NotificationService.scheduleTest();
                  if (mounted) _say(L.t('testSoon'));
                },
                child: Text(L.t('test')),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: _pickSound,
          icon: const Icon(Icons.folder_open),
          label: Text(L.t('choose')),
        ),
        for (final p in today) _tile(p),
      ],
    );
  }

  Widget _tile(PrayerItem p) {
    final j = SettingsService.jamaatTime(p.name, p.time);
    final muted = SettingsService.muted.contains(p.name);
    return _card(
      Column(
        children: [
          Row(
            children: [
              Icon(p.icon, color: gold),
              const SizedBox(width: 12),
              Expanded(
                child: Text(L.t(p.name), style: const TextStyle(fontSize: 18)),
              ),
              Text(_time(p.time), style: const TextStyle(fontSize: 18)),
              IconButton(
                icon: Icon(
                  muted ? Icons.notifications_off : Icons.notifications_active,
                  color: muted ? Colors.white38 : gold,
                ),
                onPressed: () => _apply(
                  () => muted
                      ? SettingsService.muted.remove(p.name)
                      : SettingsService.muted.add(p.name),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(
                    j == null
                        ? L.t('setJamaat')
                        : '${L.t('jamaat')} ${_time(j)}',
                  ),
                  onPressed: () => _pickJamaat(p),
                ),
              ),
              if (j != null)
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () =>
                      _apply(() => SettingsService.jamaat.remove(p.name)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0x2EFFFFFF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
