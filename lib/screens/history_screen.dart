import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart'; // AuthService ইমপোর্ট করা হয়েছে

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime selectedDate = DateTime.now();
  final DatabaseService _dbService = DatabaseService();

  // ক্যালেন্ডার থেকে তারিখ সিলেক্ট করার ফাংশন
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.indigo),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ডাটাবেসের সাথে ম্যাচ করার জন্য তারিখের ফরম্যাট (YYYY-MM-DD)
    String formattedFilterDate = DateFormat('yyyy-MM-dd').format(selectedDate);
    // বর্তমানে লগইন করা পয়েন্ট আইডি
    final String? currentBusId = AuthService.selectedBusId;

    return Scaffold(
      appBar: AppBar(
        title: const Text("লেনদেনের ইতিহাস"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: "তারিখ পরিবর্তন করুন",
            onPressed: () => _selectDate(context),
          )
        ],
      ),
      body: Column(
        children: [
          // তারিখ প্রদর্শন করার বার
          Container(
            padding: const EdgeInsets.all(15),
            width: double.infinity,
            color: Colors.indigo.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "তারিখ: ${DateFormat('dd MMMM, yyyy').format(selectedDate)}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
                ),
                Text(
                  "পয়েন্ট: ${currentBusId ?? '---'}",
                  style: const TextStyle(fontSize: 14, color: Colors.indigo),
                ),
              ],
            ),
          ),

          // ডাটা লিস্ট
          Expanded(
            child: StreamBuilder(
              stream: _dbService.getTransactions(),
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                List<Map<String, dynamic>> historyList = [];

                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  Map<dynamic, dynamic> data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                  data.forEach((key, value) {
                    String fullDate = value['date'].toString();
                    String entryDate = fullDate.contains('T') ? fullDate.split('T')[0] : fullDate;

                    // এখানে ফিল্টার করা হচ্ছে: তারিখ এবং পয়েন্ট (BusId) অনুযায়ী
                    if (entryDate == formattedFilterDate && value['bus_id'] == currentBusId) {
                      historyList.add({
                        'key': key,
                        'point': value['point'] ?? 'Unknown',
                        'amount': value['amount'],
                        'type': value['type'],
                        'note': value['note'] ?? "",
                        'time': fullDate.contains('T')
                            ? fullDate.split('T')[1].substring(0, 5)
                            : "--:--",
                      });
                    }
                  });

                  // সময় অনুযায়ী নতুনগুলো উপরে দেখানোর জন্য সর্ট
                  historyList.sort((a, b) => b['time'].compareTo(a['time']));
                }

                if (historyList.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open, size: 50, color: Colors.grey),
                        SizedBox(height: 10),
                        Text("এই পয়েন্টে কোনো লেনদেন পাওয়া যায়নি।", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 10, bottom: 20),
                  itemCount: historyList.length,
                  itemBuilder: (context, index) {
                    var item = historyList[index];
                    bool isIncome = item['type'] == 'Income';

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isIncome ? Colors.green.shade100 : Colors.red.shade100,
                          child: Icon(
                            isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                            color: isIncome ? Colors.green : Colors.red,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          "${item['point']} - ${item['time']}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(isIncome ? "জমা (Collection)" : "খরচ (Expense)"),
                            if (item['note'].isNotEmpty)
                              Text("নোট: ${item['note']}", style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "৳${item['amount']}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isIncome ? Colors.green : Colors.red,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(width: 5),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                              onPressed: () => _confirmDelete(context, item['key']),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ডিলিট কনফার্মেশন ডায়ালগ
  void _confirmDelete(BuildContext context, String key) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("ডিলিট নিশ্চিত করুন"),
        content: const Text("আপনি কি নিশ্চিতভাবে এই এন্ট্রিটি ডিলিট করতে চান?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("না")),
          TextButton(
            onPressed: () {
              _dbService.deleteEntry(key);
              Navigator.pop(context);
            },
            child: const Text("হ্যাঁ", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}