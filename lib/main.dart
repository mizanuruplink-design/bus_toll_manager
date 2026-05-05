import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/dashboard_screen.dart';
import 'screens/entry_screen.dart';
import 'screens/history_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyDXVr8f5a0f7eyXKs7yTidPrRCXVsD_kkE",
        appId: "1:289466995222:android:7d9b38030b9e2cf9aedb37",
        messagingSenderId: "289466995222",
        projectId: "bustollmanager",
        databaseURL: "https://bustollmanager-default-rtdb.firebaseio.com",
        storageBucket: "bustollmanager.firebasestorage.app",
      ),
    );

    // ১. লোকাল ডাটা লোড করা
    await AuthService.init();

    runApp(const BusTollApp());
  } catch (e) {
    runApp(MaterialApp(
      home: Scaffold(body: Center(child: Text("Firebase Init Error: $e"))),
    ));
  }
}

class BusTollApp extends StatelessWidget {
  const BusTollApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BusToll Manager',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: StreamBuilder(
        stream: AuthService().userStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          // লগইন থাকলে ড্যাশবোর্ড, নাহলে লগইন স্ক্রিন
          return snapshot.hasData ? const DashboardScreen() : const LoginScreen();
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/entry': (context) => const EntryScreen(),
        '/history': (context) => const HistoryScreen(),
      },
    );
  }
}