
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
class OrdersManagementPage extends StatelessWidget {
  const OrdersManagementPage({super.key});

  bool _isOnlinePayment(Map<String, dynamic> data) {
    final method =
        (data['paymentMethod'] ?? '').toString().toLowerCase();

    return method.contains('upi') || method.contains('online');
  }

  bool _isPaymentVerified(Map<String, dynamic> data) {
    return (data['paymentStatus'] ?? '').toString().toUpperCase() ==
        'VERIFIED';
  }

  Future<void> _verifyPayment(
    BuildContext context,
    String orderId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify UPI Payment?'),
        content: const Text(
          'पहले अपने UPI/PhonePe App में पैसा आने की जाँच करें। '
          'सिर्फ UTR नंबर देखकर Verify न करें। '
          'क्या आपने भुगतान प्राप्त होने की पुष्टि कर ली है?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('नहीं'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('हाँ, Verify करें'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
        'paymentStatus': 'VERIFIED',
        'status': 'NEW',
        'verifiedAt': FieldValue.serverTimestamp(),
'verifiedBy': FirebaseAuth.instance.currentUser!.uid,
'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment Verified. Order Kitchen में भेज दिया गया।'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification Error: $e')),
        );
      }
    }
  }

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

              final onlinePayment = _isOnlinePayment(data);
              final verified = _isPaymentVerified(data);
              final paymentStatus =
                  (data['paymentStatus'] ?? '-').toString();

              final paymentPending =
                  onlinePayment && !verified;

              final utr = (data['utr'] ??
                      data['transactionId'] ??
                      '-')
                  .toString();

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
                      Text('Payment Status: $paymentStatus'),
                      if (onlinePayment) ...[
                        const SizedBox(height: 5),
                        Text(
                          'UPI UTR / Transaction ID: $utr',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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

                      if (paymentPending) ...[
                        const Text(
                          'PAYMENT NOT VERIFIED',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () =>
                                _verifyPayment(context, doc.id),
                            child: const Text('VERIFY PAYMENT'),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ] else if (onlinePayment && verified) ...[
                        const Text(
                          'PAYMENT VERIFIED',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      Text(
                        'Current Status: $status',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),

                      if (!paymentPending)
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
                        )
                      else
                        const Text(
                          'Payment Verify होने के बाद ही Order Status बदलेगा।',
                          style: TextStyle(color: Colors.red),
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
        backgroundColor:
            status == 'CANCELLED' ? Colors.red : Colors.green,
        foregroundColor: Colors.white,
      ),
      onPressed: () => _updateStatus(context, orderId, status),
      child: Text(status),
    );
  }
}
