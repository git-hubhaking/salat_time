import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await L.load();
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }
  runApp(const SalatTimeApp());
}

class SalatTimeApp extends StatelessWidget {
  const SalatTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: L.lang,
      builder: (_, lang, _) => MaterialApp(
        title: 'Salat Time',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1B8A5A),
            brightness: Brightness.dark,
          ),
        ),
        builder: (_, child) => Directionality(
          textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: child!,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
