import 'package:flutter/material.dart';
import '../style.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../widgets/receipt_dialog.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Order>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = ApiService.fetchHistory();
  }

  Color _getSideColor(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return AppStyle.primaryBlue;
      case 'qris':
        return Colors.redAccent;
      case 'credit':
      case 'debit':
        return Colors.amber;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStyle();

    return Scaffold(
      backgroundColor: AppStyle.bgLightBlue,
      body: FutureBuilder<List<Order>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppStyle.primaryBlue));
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada data history", style: AppStyle.subTitleText));
          }

          final orders = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(32),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
              mainAxisExtent: 100, 
            ),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final sideColor = _getSideColor(order.paymentMethod);

              return Container(
                decoration: BoxDecoration(
                  color: AppStyle.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      // Garis dekorasi dinamis
                      Container(width: 6, color: sideColor),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(order.invoiceNo, style: AppStyle.menuText.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(order.date, style: AppStyle.subTitleText.copyWith(fontSize: 11)),
                            Text('Tabel: ${order.tableNo}', style: AppStyle.subTitleText.copyWith(fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: Row(
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(style.formatHarga(order.totalPrice), style: AppStyle.priceText.copyWith(fontSize: 16)),
                                const SizedBox(height: 4),
                                Text(order.paymentMethod.toUpperCase(), style: TextStyle(color: sideColor, fontSize: 10, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(width: 12),
                            // Ikon kertas statis tetap BIRU
                            IconButton(
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => ReceiptDialog(orderId: order.id),
                              ),
                              icon: const Icon(Icons.receipt_long_rounded, color: AppStyle.primaryBlue, size: 28),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}