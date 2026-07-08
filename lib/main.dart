// lib/main.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:vet_app/core/constants/app_constants.dart';
import 'package:vet_app/features/auth/screens/login_screen.dart';
import 'package:vet_app/core/services/notification_service.dart';
import 'package:vet_app/core/theme/theme_provider.dart';
import 'package:vet_app/core/theme/app_theme.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MyHttpOverrides();

  // Yüklü API Keyleri al
  await dotenv.load(fileName: ".env");

  // Türkçe tarih formatı için
  await initializeDateFormatting('tr_TR', null);

  // Bildirim Servisini Başlat
  await NotificationService().init();

  try {
    // Firebase Başlat (Sadece Mobil için JSON otomatik okunur)
    if (!kIsWeb) {
      await Firebase.initializeApp();
      // Yalnızca Android/iOS ortamında background izin iste
      FirebaseMessaging.instance.requestPermission();
    }
    // Supabase'i Başlatıyoruz
    await Supabase.initialize(
      url: AppConstants.supabaseUrl,
      anonKey: AppConstants.supabaseAnonKey,
    );

    runApp(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: const VetApp(),
      ),
    );
  } catch (e) {
    // Hata olursa, beyaz ekran yerine bu HATA UYGULAMASINI çalıştır
    runApp(ErrorApp(error: e.toString()));
  }
}

// Hata olursa çalışacak olan basit uygulama
class ErrorApp extends StatelessWidget {
  final String error;
  const ErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 48),
                ),
                const SizedBox(height: 24),
                Text(
                  'Uygulama Başlatılamadı',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  error,
                  style: const TextStyle(color: AppColors.lightTextSecondary, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Normal uygulamamız
class VetApp extends StatelessWidget {
  const VetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'VetApp — Veteriner Randevu Sistemi',
          debugShowCheckedModeBanner: false,

          // --- Türkçe Dil Desteği ---
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('tr', 'TR'), 
            Locale('en', 'US'), 
          ],
          locale: const Locale('tr', 'TR'), 
          // --- BİTTİ ---

          themeMode: themeProvider.themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const LoginScreen(),
        );
      },
    );
  }
}
