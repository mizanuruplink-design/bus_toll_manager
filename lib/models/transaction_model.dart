class TollTransaction {
  final String? key;
  final String busId;
  final String point;
  final double amount;
  final String type; // 'Income' (Collection) or 'Expense' (Toll)
  final String date;

  TollTransaction({this.key, required this.busId, required this.point, required this.amount, required this.type, required this.date});

  Map<String, dynamic> toJson() => {
    'bus_id': busId,
    'point': point,
    'amount': amount,
    'type': type,
    'date': date,
  };

  factory TollTransaction.fromSnapshot(String key, Map data) {
    return TollTransaction(
      key: key,
      busId: data['bus_id'],
      point: data['point'],
      amount: double.parse(data['amount'].toString()),
      type: data['type'],
      date: data['date'],
    );
  }
}