
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerOrdersPage extends StatelessWidget {
  final String pageTitle;

  const CustomerOrdersPage({
    super.key,
    this.pageTitle = 'My Order Status / History',
  });

  String statusText(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING_CONFIRMATION':
        return 'Waiting for Owner Confirmation';
      case 'NEW':
        return 'Order Confirmed';
      case 'PREPARING':
        return 'Preparing';
      case 'READY':
        return 'Ready';
      case 'COMPLETED':
        return 'Completed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING_CONFIRMATION':
        return Colors.orange;
      case 'NEW':
        return Colors.blue;
      case 'PREPARING':
        return Colors.orange;
      case 'READY':
        return Colors.purple;
      case 'COMPLETED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String paymentText(String status) {
    switch (status.toUpperCase()) {
      case 'VERIFIED':
        return 'Payment Verified';
      case 'PENDING_VERIFICATION':
        return 'Waiting for Owner Verification';
      case 'PENDING':
        return 'Payment Pending';
      case 'REJECTED':
        return 'Payment Rejected';
      default:
        return status;
    }
  }

  Color paymentColor(String status) {
    switch (status.toUpperCase()) {
      case 'VERIFIED':
        return Colors.green;
      case 'PENDING_VERIFICATION':
        return Colors.orange;
      case 'REJECTED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;

      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$day/$month/$year  $hour:$minute $period';
    }

    return 'Date not available';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(pageTitle),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('पहले Customer Login करें।'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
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
            return const Center(
              child: Text(
                'Orders लोड नहीं हुए। इंटरनेट और Firebase Rules जाँचें।',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs.toList() ?? [];

          orders.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];

            final aDate = aTime is Timestamp
                ? aTime.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);

            final bDate = bTime is Timestamp
                ? bTime.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);

            return bDate.compareTo(aDate);
          });

          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long,
                    size: 70,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'अभी तक कोई Order नहीं है।',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text('आपके नए Orders यहाँ दिखाई देंगे।'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index].data();

              final orderNumber =
                  order['orderNumber'] ?? 'Order Number Pending';

              final status =
                  (order['status'] ?? 'NEW').toString();

              final paymentStatus =
                  (order['paymentStatus'] ?? 'PENDING').toString();

              final orderType =
                  (order['orderType'] ?? 'Pickup').toString();

              final total =
                  (order['grandTotal'] ?? order['totalPrice'] ?? 0) as num;

              final items =
                  order['items'] is List ? order['items'] as List : [];

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              orderNumber.toString(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Date: ${formatDate(order['createdAt'])}',
                      ),

                      Text('Order Type: $orderType'),

                      const Divider(height: 22),

                      const Text(
                        'Food Items',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(height: 6),

                      ...items.map((item) {
                        if (item is! Map) {
                          return const SizedBox.shrink();
                        }

                        final name = item['name'] ?? 'Food Item';
                        final quantity =
                            (item['quantity'] as num?)?.toInt() ?? 1;
                        final price =
                            (item['price'] as num?)?.toInt() ?? 0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('$name x $quantity'),
                              ),
                              Text('₹${price * quantity}'),
                            ],
                          ),
                        );
                      }),

                      const Divider(height: 22),

                      Text(
                        'Food Subtotal: ₹${order['foodSubtotal'] ?? total}',
                      ),

                      Text(
                        'Membership Discount: ₹${order['membershipDiscount'] ?? 0}',
                      ),

                      Text(
                        'Delivery Charge: ₹${order['deliveryCharge'] ?? 0}',
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Grand Total: ₹${total.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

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

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          const Text(
                            'Payment: ',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              paymentText(paymentStatus),
                              style: TextStyle(
                                color: paymentColor(paymentStatus),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (paymentStatus == 'PENDING_VERIFICATION') ...[
                        const SizedBox(height: 10),
                        const Text(
                          'आपका UPI Payment Owner द्वारा जाँचा जा रहा है। Verification के बाद Order Confirm होगा।',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 13,
                          ),
                        ),
                      ],

                      if (status == 'COMPLETED') ...[
                        const SizedBox(height: 10),
                        const Text(
                          'धन्यवाद! आपका Order पूरा हो गया है।',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],

                      if (status == 'CANCELLED') ...[
                        const SizedBox(height: 10),
                        const Text(
                          'यह Order Cancel हो गया है।',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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
