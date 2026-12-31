import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'splash_page.dart';

/// Titik masuk utama aplikasi Harmoni RS.
/// Menginisialisasi Firebase sebelum menampilkan halaman awal (SplashPage).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

/// Root widget aplikasi yang mengatur tema global, font, dan halaman pertama.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harmoni RS',
      debugShowCheckedModeBanner: false,
      // Tema Material 3 dengan warna utama teal dan font SF Pro Display.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF10B7B0)),
        fontFamily: 'SF Pro Display',
        useMaterial3: true,
      ),
      // Halaman pembuka berupa splash screen berlogo Harmoni.
      home: const SplashPage(),
    );
  }
}
