import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../widgets/balance_card.dart';
import '../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
  DateTime selectedDate = DateTime.now();
  String adminViewPoint = "All";

  final List<String> busPoints = [
    "All", 'Halishahar', 'Bahaddarhat', 'Chawkbazar', 'Katgor', 'Salimpur',
    'Kotowali', 'Agrabad', 'GEC', 'Oxygen', 'Accessroad', 'Alongkar', 'EPZ'
  ];

  @override
  Widget build(BuildContext context) {
    // AuthService থেকে ডেটা রিড (নিশ্চিত করা যে এটি নাল নয়)
    final bool isAdmin = AuthService.userRole == "admin";
    final String userBusId = AuthService.selectedBusId ?? "Unknown";
    final String dateFilter = DateFormat('yyyy-MM-dd').format(selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? "Admin Dashboard" : "Dashboard - $userBusId"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () => AuthService().logout(context),
          ),
        ],
      ),
      body: StreamBuilder(
        stream: _dbRef.onValue, // রুট রেফারেন্স
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          double totalColl = 0, totalExp = 0, filteredColl = 0, filteredExp = 0;
          String adminNotice = "";

          if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
            final dynamic data = snapshot.data!.snapshot.value;
            if (data is Map) {
              // ১. নোটিশ লোড
              if (data['notices'] != null) {
                adminNotice = data['notices']['text'] ?? "";
              }

              // ২. ট্রানজেকশন প্রসেসিং
              if (data['transactions'] != null) {
                final Map<dynamic, dynamic> txs = data['transactions'] as Map;
                txs.forEach((key, val) {
                  if (val is Map) {
                    String txBusId = (val['bus_id'] ?? "").toString().trim();

                    // অ্যাডমিন এবং ম্যানেজার ফিল্টার লজিক
                    bool matchesPoint = isAdmin
                        ? (adminViewPoint == "All" || txBusId == adminViewPoint)
                        : (txBusId == userBusId.trim());

                    if (matchesPoint) {
                      double amount = double.tryParse(val['amount'].toString()) ?? 0;
                      String type = val['type'] ?? 'Income';
                      String entryDate = (val['date'] ?? "").toString().split(' ')[0];

                      if (type == 'Income') {
                        totalColl += amount;
                        if (entryDate == dateFilter) filteredColl += amount;
                      } else {
                        totalExp += amount;
                        if (entryDate == dateFilter) filteredExp += amount;
                      }
                    }
                  }
                });
              }
            }
          }

          double currentBalance = totalColl - totalExp;
          bool isLowBalance = !isAdmin && currentBalance < 200;

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  if (isAdmin) _buildAdminFilter(),
                  if (adminNotice.isNotEmpty || isLowBalance)
                    _buildNoticeSection(adminNotice, isLowBalance),

                  BalanceCard(
                    title: "Present Balance",
                    amount: "৳${currentBalance.toStringAsFixed(0)}",
                    color: currentBalance < 200 ? Colors.red : Colors.indigo,
                    icon: Icons.account_balance_wallet,
                  ),
                  const SizedBox(height: 20),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: [
                      _smallCard("Total Collection", totalColl, Colors.green, Icons.trending_up),
                      _smallCard("Total Expense", totalExp, Colors.redAccent, Icons.trending_down),
                      _smallCard("Daily Collection", filteredColl, Colors.teal, Icons.today),
                      _smallCard("Daily Expense", filteredExp, Colors.orange, Icons.money_off),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: isAdmin ? null : FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/entry'),
        backgroundColor: Colors.indigo,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("New Entry", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _smallCard(String title, double amt, Color clr, IconData icon) {
    return BalanceCard(
      title: title,
      amount: "৳${amt.toStringAsFixed(0)}",
      color: clr,
      icon: icon,
    );
  }

  Widget _buildAdminFilter() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: adminViewPoint,
        decoration: InputDecoration(
          labelText: "Point Filter",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.white,
        ),
        items: busPoints.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
        onChanged: (v) => setState(() => adminViewPoint = v!),
      ),
    );
  }

  Widget _buildNoticeSection(String notice, bool isLow) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isLow ? Colors.red[50] : Colors.indigo[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isLow ? Colors.red : Colors.indigo),
      ),
      child: Text(
        isLow ? "Low Balance Alert! Please deposit cash." : notice,
        style: TextStyle(color: isLow ? Colors.red : Colors.indigo, fontWeight: FontWeight.bold),
      ),
    );
  }
}