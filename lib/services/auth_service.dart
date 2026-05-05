import 'package:flutter/material.dart'; // BuildContext এবং Navigator এর জন্য আবশ্যক
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // মেমরিতে রাখার জন্য
  static String? selectedBusId;
  static String? userRole;

  // অ্যাপ চালু হওয়ার সময় সেভ করা ডাটা লোড করার মেথড
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    selectedBusId = prefs.getString('last_selected_point');

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      // শুধু ইমেইল দিয়ে হার্ডকোড না করে এখানে চাইলে SharedPreferences থেকেও রোল নিতে পারেন
      userRole = prefs.getString('user_role') ?? (currentUser.email == "admin@gmail.com" ? "admin" : "manager");
    }
  }

  Stream<User?> get userStream => _auth.authStateChanges();

  // লগইন মেথড (লজিক ফিক্স করা হয়েছে)
  Future<User?> login(String email, String password, String busId, String role) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // ১. মেমরি ও স্টোরেজে সেভ
      selectedBusId = busId;
      userRole = role;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_selected_point', busId);
      await prefs.setString('user_role', role); // রোলটিও সেভ করে রাখা ভালো

      return result.user;
    } catch (e) {
      rethrow;
    }
  }

  // লগআউট মেথড (BuildContext এবং Navigator ফিক্স করা হয়েছে)
  Future<void> logout(BuildContext context) async {
    try {
      // ১. ফায়ারবেস সাইন আউট
      await _auth.signOut();

      // ২. লোকাল ডাটা ক্লিয়ার করা
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      selectedBusId = null;
      userRole = null;

      // ৩. লগইন স্ক্রিনে পাঠিয়ে দেওয়া (Context safe check সহ)
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (e) {
      debugPrint("Logout error: $e");
    }
  }
}