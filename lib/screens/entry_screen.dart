import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';

class EntryScreen extends StatefulWidget {
  const EntryScreen({super.key});

  @override
  _EntryScreenState createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  // ডিফল্টভাবে 'Income' (জমা) সিলেক্ট থাকবে
  String selectedType = 'Income';
  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // শুরুতেই ইনকাম মোড থাকে তাই কন্ট্রোলার খালি থাকবে
  }

  // টাইপ চেঞ্জ হলে অ্যামাউন্ট কন্ট্রোল করার লজিক
  void _onTypeChanged(String type) {
    setState(() {
      selectedType = type;
      if (selectedType == 'Expense') {
        // খরচ হলে অটোমেটিক ২০০ টাকা ফিক্সড হয়ে যাবে
        _amountController.text = "200";
      } else {
        // জমা হলে ইউজার নিজের মতো ইনপুট দিবে, তাই খালি করে দেওয়া হলো
        _amountController.clear();
      }
    });
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  void _saveData() {
    final String amountText = _amountController.text.trim();
    final double? amount = double.tryParse(amountText);
    final String? userPoint = AuthService.selectedBusId;

    if (amountText.isEmpty || amount == null || amount <= 0) {
      _showSnackBar("সঠিক টাকার পরিমাণ লিখুন");
      return;
    }

    if (userPoint == null) {
      _showSnackBar("পয়েন্ট পাওয়া যায়নি, আবার লগইন করুন");
      return;
    }

    DateTime now = DateTime.now();
    DateTime finalDateTime = DateTime(
        selectedDate.year, selectedDate.month, selectedDate.day,
        now.hour, now.minute, now.second
    );

    DatabaseService().addTransaction(
      busId: userPoint,
      point: userPoint,
      amount: amount,
      type: selectedType,
      note: _noteController.text.trim(),
      date: finalDateTime.toIso8601String(),
    );

    _showSnackBar("সফলভাবে সেভ হয়েছে", color: Colors.green);
    Navigator.pop(context);
  }

  void _showSnackBar(String message, {Color color = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String displayPoint = AuthService.selectedBusId ?? "Unknown";

    return Scaffold(
      appBar: AppBar(title: const Text("নতুন এন্ট্রি")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "পয়েন্ট: $displayPoint",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),

            // ১. জমা নাকি খরচ সিলেক্টর
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text("জমা")),
                    selected: selectedType == 'Income',
                    selectedColor: Colors.green.shade200,
                    onSelected: (val) => _onTypeChanged('Income'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text("খরচ (টোল)")),
                    selected: selectedType == 'Expense',
                    selectedColor: Colors.red.shade200,
                    onSelected: (val) => _onTypeChanged('Expense'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ২. টাকার পরিমাণ ইনপুট
            TextField(
              controller: _amountController,
              // যদি খরচ (Expense) হয় তাহলে টাইপ করা যাবে না (ReadOnly), ইনকাম হলে করা যাবে
              readOnly: selectedType == 'Expense',
              decoration: InputDecoration(
                labelText: selectedType == 'Expense' ? "টোল খরচ (ফিক্সড)" : "জমার পরিমাণ",
                border: const OutlineInputBorder(),
                prefixText: "৳ ",
                filled: selectedType == 'Expense',
                fillColor: selectedType == 'Expense' ? Colors.grey.shade100 : Colors.white,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 15),

            // ৩. তারিখ
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("তারিখ: ${DateFormat('dd-MM-yyyy').format(selectedDate)}"),
                    const Icon(Icons.calendar_today, color: Colors.indigo, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 15),

            // ৪. নোট
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: "নোট (ঐচ্ছিক)", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 25),

            // ৫. সেভ বাটন
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                onPressed: _saveData,
                child: Text(
                  selectedType == 'Expense' ? "টোল সেভ করুন (৳২০০)" : "জমা সেভ করুন",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}