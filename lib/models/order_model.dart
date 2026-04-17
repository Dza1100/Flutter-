import 'package:intl/intl.dart';

class OrderLog {
  final String action, itemName, time, reason, actor;
  OrderLog({required this.action, required this.itemName, required this.time, required this.reason, required this.actor});

  factory OrderLog.fromJson(Map<String, dynamic> json) {
    String rawDate = json['created_at'] ?? "";
    String formattedTime = "-";
    if (rawDate.isNotEmpty) {
      try {
        DateTime parsedDate = DateTime.parse(rawDate).toLocal();
        formattedTime = DateFormat('dd MMM yyyy HH:mm', 'id_ID').format(parsedDate);
      } catch (e) { formattedTime = rawDate; }
    }
    var product = json['product'] ?? {};
    String name = product['name'] ?? json['product_name'] ?? json['item_name'] ?? "";
    return OrderLog(
      action: "${json['action'] ?? 'Edit'} ${json['qty'] ?? '1'}x $name",
      itemName: name, time: formattedTime,
      reason: json['reason'] ?? json['notes'] ?? "-",
      actor: json['user']?['name'] ?? json['actor_name'] ?? "Staff",
    );
  }
}

class OrderItem {
  final int id;
  int quantity; 
  final String itemName;
  final double unitPrice;
  final bool isVoided;
  String notes;

  OrderItem({required this.id, required this.quantity, required this.itemName, required this.unitPrice, this.isVoided = false, this.notes = ""});

  double get subtotal => isVoided ? 0 : (quantity * unitPrice);

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    var product = json['product'] ?? {};
    return OrderItem(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      quantity: int.tryParse((json['qty'] ?? json['quantity'])?.toString() ?? '1') ?? 1,
      itemName: product['name'] ?? json['product_name'] ?? json['item_name'] ?? 'Item',
      unitPrice: double.tryParse((json['price'] ?? json['unit_price'] ?? json['amount'])?.toString() ?? '0') ?? 0.0,
      isVoided: json['is_void'] == 1 || json['status'] == 'void' || json['is_void'] == true,
      notes: json['notes'] ?? "",
    );
  }
}

class Order {
  final int id;
  final String invoiceNo, date, cashierName, tableNo, paymentMethod;
  final double totalPrice;
  final List<OrderItem> items;
  final List<OrderLog> logs; 

  Order({
    required this.id, required this.invoiceNo, required this.date, 
    required this.cashierName, required this.tableNo, required this.paymentMethod, 
    required this.totalPrice, required this.items, required this.logs,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // PROTEKSI: Deep Access untuk data detail vs list
    final Map<String, dynamic> d = (json['data'] != null && json['data'] is Map) ? json['data'] : json;
    
    var itemsRaw = (d['items'] ?? d['order_items'] ?? []) as List;
    var logsRaw = (d['logs'] ?? d['order_logs'] ?? []) as List;

    String rawDate = d['paid_at'] ?? d['created_at'] ?? "";
    String formattedDate = "-";
    if (rawDate.isNotEmpty) {
      try {
        DateTime parsedDate = DateTime.parse(rawDate).toLocal();
        formattedDate = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(parsedDate);
      } catch (e) { formattedDate = rawDate; }
    }

    return Order(
      id: int.tryParse(d['id']?.toString() ?? '0') ?? 0,
      invoiceNo: d['invoice_number']?.toString() ?? "-",
      date: formattedDate,
      cashierName: d['cashier']?['name'] ?? d['user']?['name'] ?? "User ${d['cashier_id']}",
      tableNo: (d['table_id'] != null && d['table_id'] != 0) ? "Meja ${d['table_id']}" : (d['table_id'] ?? "YAY"),
      paymentMethod: (d['payment_method']?.toString() ?? "CASH").toUpperCase(),
      totalPrice: double.tryParse((d['subtotal_price'] ?? d['total'] ?? d['amount'] ?? '0').toString()) ?? 0.0,
      items: itemsRaw.map((i) => OrderItem.fromJson(i)).toList(),
      logs: logsRaw.map((l) => OrderLog.fromJson(l)).toList(),
    );
  }
}