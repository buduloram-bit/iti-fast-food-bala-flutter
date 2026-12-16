
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrdersManagementPage extends StatelessWidget {
  const OrdersManagementPage({super.key});

  static const String ownerUid = 'ew8DK3B6dEhvwZXnkDTKrroducx1';

  bool _isOwner() {
    return FirebaseAuth.instance.currentUser?.uid == ownerUid;
  }

  bool _isOnlinePayment(Map<String, dynamic> data) {
    final method =
        (data['paymentMethod'] ?? '').toString().toLowerCase();

    return method.contains('upi') || method.contains('online');
  }

  bool _isPaymentVerified(Map<String, dynamic> data) {
    return (data['paymentStatus'] ?? '').toString().toUpperCase() ==
        'VERIFIED';
  }

  void _showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _verifyPayment(
    BuildContext context,
    String orderId,
  ) async {
    if (!_isOwner()) {
      _showMessage(context, 'केवल Owner Payment Verify कर सकते हैं।');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify UPI Payment?'),
        content: const Text(
          'पहले अपने UPI/PhonePe App में वास्तविक पैसा आने की जाँच करें। '
          'सिर्फ UTR नंबर या Screenshot देखकर Verify न करें। '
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

    final owner = FirebaseAuth.instance.currentUser;

    if (owner == null || owner.uid != ownerUid) {
      _showMessage(context, 'Owner Login नहीं है।');
      return;
    }

    try {
      final orderRef =
          FirebaseFirestore.instance.collection('orders').doc(orderId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);

        if (!snapshot.exists) {
          throw Exception('Order नहीं मिला।');
        }

        final data = snapshot.data()!;

        if (!_isOnlinePayment(data)) {
          throw Exception('यह Online Payment Order नहीं है।');
        }

        if (_isPaymentVerified(data)) {
          throw Exception('Payment पहले ही Verify हो चुका है।');
        }

        transaction.update(orderRef, {
          'paymentStatus': 'VERIFIED',
          'status': 'NEW',
          'verifiedAt': FieldValue.serverTimestamp(),
          'verifiedBy': owner.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      _showMessage(
        context,
        'Payment Verified. Order Kitchen में भेज दिया गया।',
      );
    } catch (e) {
      _showMessage(context, 'Verification Error: $e');
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    String orderId,
    String status,
  ) async {
    if (!_isOwner()) {
      _showMessage(context, 'केवल Owner Order Status बदल सकते हैं।');
      return;
    }

    try {
      final owner = FirebaseAuth.instance.currentUser;

      if (owner == null) {
        _showMessage(context, 'Owner Login नहीं है।');
        return;
      }

      final orderRef =
          FirebaseFirestore.instance.collection('orders').doc(orderId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);

        if (!snapshot.exists) {
          throw Exception('Order नहीं मिला।');
        }

        final data = snapshot.data()!;

        if (_isOnlinePayment(data) && !_isPaymentVerified(data)) {
          throw Exception('पहले Payment Verify करें।');
        }

        transaction.update(orderRef, {
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusUpdatedBy': owner.uid,
        });
      });

      _showMessage(context, 'Order Status: $status');
    } catch (e) {
      _showMessage(context, 'Status Update Error: $e');
    }
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    return 'Date unavailable';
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

  @override
  Widget build(BuildContext context) {
    if (!_isOwner()) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Orders Management'),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('यह पेज केवल Owner के लिए है।'),
        ),
      );
    }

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
              child: Text('Orders लोड नहीं हो पाए। Firebase Rules जाँचें।'),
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

              final rawItems = data['items'];
              final items = rawItems is List ? rawItems : [];

              final status =
                  (data['status'] ?? 'NEW').toString();

              final orderNumber =
                  data['orderNumber']?.toString() ?? 'पुराना Order';

              final onlinePayment = _isOnlinePayment(data);
              final verified = _isPaymentVerified(data);

              final paymentPending = onlinePayment && !verified;

              final paymentStatus =
                  (data['paymentStatus'] ?? 'PENDING').toString();

              final utr = (data['utr'] ??
                      data['transactionId'] ??
                      '-')
                  .toString();

              final total =
                  data['grandTotal'] ?? data['totalPrice'] ?? 0;

              return Card(
                elevation: 3,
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

                      Text('Date: ${_formatDate(data['createdAt'])}'),
                      Text('Customer: ${data['customerName'] ?? '-'}'),
                      Text('Mobile: ${data['mobile'] ?? '-'}'),
                      Text('Order Type: ${data['orderType'] ?? '-'}'),
                      Text('Address: ${data['address'] ?? '-'}'),
                      Text('Payment: ${data['paymentMethod'] ?? '-'}'),
                      Text('Payment Status: $paymentStatus'),

                      if (onlinePayment) ...[
                        const SizedBox(height: 5),
                        SelectableText(
                          'UPI UTR / Transaction ID: $utr',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],

                      Text(
                        'Subtotal: ₹${data['foodSubtotal'] ?? data['subtotal'] ?? data['totalPrice'] ?? 0}',
                      ),
                      Text('Discount: ₹${data['discount'] ?? 0}'),
                      Text('Delivery: ₹${data['deliveryCharge'] ?? 0}'),

                      Text(
                        'Total: ₹$total',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),

                      const SizedBox(height: 10),
                      const Text(
                        'Food Items:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      ...items.map((item) {
                        if (item is! Map) {
                          return const Text('Item details unavailable');
                        }

                        return Text(
                          '${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}',
                        );
                      }),

                      const SizedBox(height: 12),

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
}
