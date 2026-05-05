import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final List<String> _locations = [
    'Halishahar', 'Bahaddarhat', 'Chawkbazar', 'Katgor', 'Salimpur',
    'Kotowali', 'Agrabad', 'GEC', 'Oxygen', 'Accessroad', 'Alongkar', 'EPZ'
  ];

  String? _selectedLocation;
  bool _isLoading = false;

  void _handleLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (_selectedLocation == null || email.isEmpty || password.isEmpty) {
      _showSnackBar("সবগুলো তথ্য সঠিকভাবে দিন!", Colors.redAccent);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ১. FirebaseAuth দিয়ে লগইন
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // ২. Realtime Database থেকে শুধুমাত্র এই ইউজারের ডাটা কুয়েরি করা (Better Performance)
      // নোট: আপনার Database-এ 'users' নোডের আন্ডারে ডাটা থাকতে হবে
      final userQuery = FirebaseDatabase.instance.ref().child('users')
          .orderByChild('email')
          .equalTo(email)
          .limitToFirst(1);

      final snapshot = await userQuery.get();

      if (snapshot.exists) {
        // ফায়ারবেস কুয়েরি ম্যাপ রিটার্ন করে, তাই প্রথম ভ্যালুটি নিতে হবে
        Map<dynamic, dynamic> userDataMap = snapshot.value as Map;
        var userData = userDataMap.values.first;

        String actualBusId = userData['bus_id'] ?? "";
        String role = userData['role'] ?? "manager";

        // ৩. পয়েন্ট ভ্যালিডেশন (অ্যাডমিন সব পয়েন্টে পারবে, ম্যানেজার শুধু নির্দিষ্ট পয়েন্টে)
        if (role != "admin" && actualBusId != _selectedLocation) {
          await FirebaseAuth.instance.signOut(); // পারমিশন না থাকলে লগআউট
          _showSnackBar("এই পয়েন্টে আপনার এক্সেস নেই!", Colors.red);
          setState(() => _isLoading = false);
          return;
        }

        // ৪. সফল হলে AuthService এবং স্ট্যাটিক ভেরিয়েবল আপডেট করা
        AuthService.selectedBusId = (role == "admin") ? "All" : actualBusId;
        AuthService.userRole = role;

        // ৫. ড্যাশবোর্ডে পাঠানো
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/dashboard');
        }
      } else {
        await FirebaseAuth.instance.signOut();
        _showSnackBar("ইউজার ডাটাবেসে পাওয়া যায়নি!", Colors.red);
      }
    } on FirebaseAuthException catch (e) {
      String message = "লগইন ব্যর্থ হয়েছে";
      if (e.code == 'user-not-found') message = "এই ইমেইলে কোনো অ্যাকাউন্ট নেই";
      else if (e.code == 'wrong-password') message = "ভুল পাসওয়ার্ড!";
      _showSnackBar(message, Colors.red);
    } catch (e) {
      _showSnackBar("এরর: ${e.toString()}", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center( // পুরো কন্টেন্ট মাঝখানে রাখার জন্য
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.directions_bus_rounded, size: 90, color: Colors.indigo),
              const SizedBox(height: 15),
              const Text("BusToll Manager",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.indigo)),
              const SizedBox(height: 40),

              // ডিউটি পয়েন্ট ড্রপডাউন
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: "আপনার ডিউটি পয়েন্ট",
                  prefixIcon: const Icon(Icons.location_on, color: Colors.redAccent),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
                value: _selectedLocation,
                items: _locations.map((loc) => DropdownMenuItem(value: loc, child: Text(loc))).toList(),
                onChanged: (val) => setState(() => _selectedLocation = val),
              ),
              const SizedBox(height: 20),

              // ইমেইল ফিল্ড
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                    labelText: "ইমেইল",
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
                ),
              ),
              const SizedBox(height: 20),

              // পাসওয়ার্ড ফিল্ড
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: "পাসওয়ার্ড",
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))
                ),
              ),
              const SizedBox(height: 35),

              // লগইন বাটন
              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                  ),
                  onPressed: _handleLogin,
                  child: const Text("লগইন করুন", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}