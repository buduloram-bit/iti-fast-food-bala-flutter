
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerOrdersPage extends StatelessWidget {
  final String pageTitle;

  const CustomerOrdersPage({
    super.key,
    required this.pageTitle,
  });

  String statusText(String status) {
    switch (status) {
      case 'NEW':
        return 'नया ऑर्डर';
      case 'PREPARING':
        return 'तैयार हो रहा है';
      case 'READY':
        return 'ऑर्डर तैयार है';
      case 'COMPLETED':
        return 'ऑर्डर पूरा हुआ';
      case 'CANCELLED':
        return 'ऑर्डर रद्द हुआ';
      default:
        return status;
    }
  }

  Color statusColor(String status) {
    switch (status) {
      case 'COMPLETED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      case 'READY':
        return Colors.blue;
      case 'PREPARING':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String dateText(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }
    return 'समय उपलब्ध नहीं';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('कृपया Login करें।')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('customerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Orders लोड नहीं हुए: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs.toList() ?? [];

          orders.sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];

            final aTime = aDate is Timestamp
                ? aDate.millisecondsSinceEpoch
                : 0;
            final bTime = bDate is Timestamp
                ? bDate.millisecondsSinceEpoch
                : 0;

            return bTime.compareTo(aTime);
          });

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'अभी आपका कोई Order नहीं है।',
                style: TextStyle(fontSize: 17),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final data = orders[index].data();

              final status =
                  data['status']?.toString() ?? 'NEW';
              final orderNumber =
                  data['orderNumber']?.toString() ?? 'Pending';
              final items = data['items'] is List
                  ? data['items'] as List
                  : [];
              final total = data['grandTotal'] ??
                  data['totalPrice'] ??
                  0;
              final paymentStatus =
                  data['paymentStatus']?.toString() ?? 'PENDING';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              orderNumber,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '₹$total',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('दिनांक: ${dateText(data['createdAt'])}'),
                      const SizedBox(height: 10),
                      ...items.map((item) {
                        if (item is! Map) {
                          return const SizedBox.shrink();
                        }

                        final name = item['name'] ?? 'Food Item';
                        final quantity = item['quantity'] ?? 0;
                        final price = item['price'] ?? 0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(
                            '$name × $quantity  (₹${price * quantity})',
                          ),
                        );
                      }),
                      const Divider(height: 22),
                      Row(
                        children: [
                          const Text(
                            'Order Status: ',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              statusText(status),
                              style: TextStyle(
                                color: statusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Payment: $paymentStatus'),
                      Text(
                        'Order Type: ${data['orderType'] ?? 'Pickup'}',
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
