import 'package:flutter/material.dart';

import 'presentation/pages/home_page.dart';

class SmartAlbumApp extends StatelessWidget {
  const SmartAlbumApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFFF7AA2),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: '次元相册',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: baseScheme.copyWith(
          primary: const Color(0xFFFF6E9F),
          secondary: const Color(0xFF79D7FF),
          tertiary: const Color(0xFFFFC66D),
          surface: Colors.white.withValues(alpha: 0.84),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF7FB),
        textTheme: ThemeData.light().textTheme.copyWith(
          headlineSmall: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
          titleLarge: const TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
          titleMedium: const TextStyle(fontWeight: FontWeight.w700),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white.withValues(alpha: 0.72),
          indicatorColor: const Color(0xFFFFD8E6),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}
