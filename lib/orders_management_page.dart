
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrdersManagementPage extends StatelessWidget {
  const OrdersManagementPage({super.key});

  Future<void> _updateStatus(
    BuildContext context,
    String orderId,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order Status: $status')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Orders Management'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Orders लोड नहीं हो पाए।'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'अभी कोई Order नहीं आया है।',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final data = doc.data();

              final items = data['items'] ?? [];
              final status = data['status'] ?? 'NEW';
              final orderNumber =
                  data['orderNumber']?.toString() ?? 'पुराना Order';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        orderNumber,
                        style: const TextStyle(
                          fontSize: 23,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(),
                      Text('Customer: ${data['customerName'] ?? '-'}'),
                      Text('Mobile: ${data['mobile'] ?? '-'}'),
                      Text('Order Type: ${data['orderType'] ?? '-'}'),
                      Text('Address: ${data['address'] ?? '-'}'),
                      Text('Payment: ${data['paymentMethod'] ?? '-'}'),
                      Text('Payment Status: ${data['paymentStatus'] ?? '-'}'),
                      Text(
                        'Total: ₹${data['grandTotal'] ?? data['totalPrice'] ?? 0}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Food Items:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (items is List)
                        ...items.map(
                          (item) => Text(
                            '${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}',
                          ),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        'Current Status: $status',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _statusButton(context, doc.id, 'NEW'),
                          _statusButton(context, doc.id, 'PREPARING'),
                          _statusButton(context, doc.id, 'READY'),
                          _statusButton(context, doc.id, 'COMPLETED'),
                          _statusButton(context, doc.id, 'CANCELLED'),
                        ],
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

  Widget _statusButton(
    BuildContext context,
    String orderId,
    String status,
  ) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: status == 'CANCELLED'
            ? Colors.red
            : Colors.green,
        foregroundColor: Colors.white,
      ),
      onPressed: () => _updateStatus(context, orderId, status),
      child: Text(status),
    );
  }
}
