import 'package:flutter/material.dart';
import '../style.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';

class ReceiptDialog extends StatefulWidget {
  final int orderId;
  const ReceiptDialog({super.key, required this.orderId});

  @override
  State<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<ReceiptDialog> {
  late Future<Order?> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = ApiService.fetchHistoryDetail(widget.orderId);
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStyle();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.5,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: FutureBuilder<Order?>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
              }
              if (snapshot.hasError || snapshot.data == null) {
                return Center(child: Text("Data Detail ID ${widget.orderId} Tidak Ditemukan / 403"));
              }

              final order = snapshot.data!;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // HEADER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.invoiceNo, style: AppStyle.priceText.copyWith(fontSize: 18)),
                          Text(order.date, style: AppStyle.subTitleText),
                        ],
                      ),
                      IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                    ],
                  ),
                  const Divider(height: 30),
                  
                  // INFO KASIR & TABEL
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppStyle.bgLightBlue, borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildInfo("KASIR", order.cashierName),
                        _buildInfo("TIPE", order.tableNo),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Align(alignment: Alignment.centerLeft, child: Text("Rincian Pesanan", style: TextStyle(fontWeight: FontWeight.bold))),
                  const Divider(),

                  // LIST ITEM
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: order.items.length,
                      itemBuilder: (context, i) {
                        final item = order.items[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.itemName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text("${item.quantity} x ${style.formatHarga(item.unitPrice)}", style: AppStyle.subTitleText.copyWith(fontSize: 11)),
                                ],
                              ),
                              Text(style.formatHarga(item.subtotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 30),

                  // TOTAL
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total Tagihan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(style.formatHarga(order.totalPrice), 
                            style: const TextStyle(fontSize: 22, color: Colors.green, fontWeight: FontWeight.w900)),
                          Text("Metode: ${order.paymentMethod}", style: AppStyle.subTitleText),
                        ],
                      )
                    ],
                  )
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
      ],
    );
  }
}