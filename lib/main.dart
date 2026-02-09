// lib/main.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Import Riverpod
import 'package:vargy_buzzer/firebase_options.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAuth.instance.signInAnonymously();

  runApp(const ProviderScope(child: MyApp()));
}

class AppColors {
  static const Color vargyBlue = Color(0xFF0D47A1); // Σκούρο Μπλε (Background)
  static const Color vargyRed = Color(0xFFD50000); // Κόκκινο (Buzzer)
  static const Color vargyGold = Color(0xFFFFD600); // Χρυσό (Highlights)
  static const Color vargyCyan = Color(0xFF00B0FF); // Γαλάζιο (Accents)
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vargy Buzzer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark, // Dark Mode για ατμόσφαιρα παιχνιδιού
        // Ορισμός της χρωματικής παλέτας
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.vargyBlue,
          brightness: Brightness.dark,
          primary: AppColors.vargyBlue,
          onPrimary: Colors.white,
          secondary: AppColors.vargyGold,
          onSecondary: Colors.black, // Μαύρα γράμματα πάνω στο χρυσό
          tertiary: AppColors.vargyCyan,
          error: AppColors.vargyRed,
          surface: const Color(0xFF051E3E), // Πολύ σκούρο μπλε για φόντο
        ),

        // Στυλ για το AppBar
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.vargyBlue,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
          iconTheme: IconThemeData(color: AppColors.vargyGold),
        ),

        // Στυλ για τα κύρια κουμπιά (όχι τα True/False)
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.vargyGold, // Χρυσά κουμπιά
            foregroundColor: Colors.black, // Μαύρα γράμματα
            elevation: 5,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        // Στυλ για τα TextFields
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.vargyCyan),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppColors.vargyCyan.withValues(alpha: 0.5),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.vargyGold, width: 2),
          ),
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIconColor: AppColors.vargyGold,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
