import 'package:firebase_database/firebase_database.dart';

class DatabaseService {
  // ফায়ারবেস ডাটাবেস রেফারেন্স
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // ১. নতুন ট্রানজেকশন সেভ করা (জমা ও খরচ)
  Future<void> addTransaction({
    required String busId,
    required String point,
    required double amount,
    required String type,
    String? note,
    String? date, // টেস্টিং বা কাস্টম তারিখের জন্য এটি যোগ করা হয়েছে
  }) async {
    try {
      await _dbRef.child("transactions").push().set({
        'bus_id': busId,
        'point': point,
        'amount': amount,
        'type': type, // Income বা Expense
        'note': note ?? "",
        // যদি বাইরে থেকে date পাঠানো হয় তবে সেটি সেভ হবে, নাহলে বর্তমান সময় (এখনকার) সেভ হবে
        'date': date ?? DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception("ডাটা সেভ করতে সমস্যা হয়েছে: $e");
    }
  }

  // ২. নোটিশ বোর্ড রিড করা
  Stream<DatabaseEvent> getNotice() {
    return _dbRef.child("notice").onValue;
  }

  // ৩. সব ট্রানজেকশন রিড করা (হিস্ট্রি বোর্ডের জন্য)
  Stream<DatabaseEvent> getTransactions() {
    // এখানে ট্রানজেকশনগুলো টাইমস্ট্যাম্প অনুযায়ী সাজিয়ে আনা যেতে পারে (ঐচ্ছিক)
    return _dbRef.child("transactions").onValue;
  }

  // ৪. ডাটা আপডেট করা
  Future<void> updateEntry(String key, {String? point, double? amount, String? note}) async {
    try {
      Map<String, dynamic> updates = {
        'last_edited': DateTime.now().toIso8601String(),
      };

      if (point != null) updates['point'] = point;
      if (amount != null) updates['amount'] = amount;
      if (note != null) updates['note'] = note;

      await _dbRef.child("transactions").child(key).update(updates);
    } catch (e) {
      throw Exception("আপডেট করতে সমস্যা হয়েছে: $e");
    }
  }

  // ৫. ডাটা ডিলিট করা
  Future<void> deleteEntry(String key) async {
    try {
      await _dbRef.child("transactions").child(key).remove();
    } catch (e) {
      throw Exception("ডিলিট করতে সমস্যা হয়েছে: $e");
    }
  }
}