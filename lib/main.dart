import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'translation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0F1117),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const LinguaApp());
}

class LinguaApp extends StatelessWidget {
  const LinguaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Google Translate',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F1117),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4B7BF5),
          surface: Color(0xFF1A1D27),
          background: Color(0xFF0F1117),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF22263A),
          contentTextStyle: TextStyle(color: Color(0xFFEEF0F8)),
        ),
        useMaterial3: true,
      ),
      home: const TranslationScreen(),
    );
  }
}
