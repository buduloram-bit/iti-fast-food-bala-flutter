
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'owner_tools_page.dart';

class OrdersManagementPage extends StatelessWidget {
  const OrdersManagementPage({super.key});
  static final Set<String> _autoPrintQueuedOrderIds = {};

  Future<void> _autoPrintNewOrders(List<QueryDocumentSnapshot<Map<String, dynamic>>> orders) async {
    if (!printerReady) return;
    try {
      final settings = await FirebaseFirestore.instance.collection('shop_config').doc('settings').get();
      final config = settings.data() ?? {};
      if (config['autoPrintNewOrders'] != true || config['autoPrintEnabledAt'] is! Timestamp) return;
      final enabledAt = (config['autoPrintEnabledAt'] as Timestamp).toDate();
      for (final doc in orders) {
        final data = doc.data();
        final created = data['createdAt'];
        final paymentPending = _isOnlinePayment(data) && !_isPaymentVerified(data);
        final ownerConfirmationPending =
            (data['status'] ?? '').toString().toUpperCase() ==
                'PENDING_CONFIRMATION';
        if (data['autoPrintedAt'] != null ||
            created is! Timestamp ||
            created.toDate().isBefore(enabledAt) ||
            paymentPending ||
            ownerConfirmationPending) continue;
        if (!_autoPrintQueuedOrderIds.add(doc.id)) continue;
        try {
          await printOrderReceipt(data);
          await doc.reference.update({'autoPrintedAt': FieldValue.serverTimestamp()});
        } catch (_) { _autoPrintQueuedOrderIds.remove(doc.id); }
      }
    } catch (_) {}
  }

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
          'verifiedAt': FieldValue.serverTimestamp(),
          'verifiedBy': owner.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        final notificationRef = FirebaseFirestore.instance.collection('notifications').doc();
        transaction.set(notificationRef, {
          'recipientId': data['customerId'],
          'title': 'Payment Verified',
          'message': 'आपके Order ${data['orderNumber'] ?? ''} का भुगतान Verify हो गया है। Order Kitchen में भेज दिया गया है।',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': owner.uid,
        });
      });

      _showMessage(
        context,
        'Payment Verified. अब Owner Order Confirm कर सकता है।',
      );
    } catch (e) {
      _showMessage(context, 'Verification Error: $e');
    }
  }

  Future<void> _confirmOrder(
    BuildContext context,
    String orderId,
  ) async {
    if (!_isOwner()) {
      _showMessage(context, 'केवल Owner Order Confirm कर सकते हैं।');
      return;
    }

    final owner = FirebaseAuth.instance.currentUser;
    if (owner == null || owner.uid != ownerUid) {
      _showMessage(context, 'Owner Login नहीं है।');
      return;
    }

    try {
      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore.collection('orders').doc(orderId);

      await firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);
        if (!snapshot.exists) throw Exception('Order नहीं मिला।');

        final data = snapshot.data()!;
        final currentStatus = (data['status'] ?? '')
            .toString()
            .toUpperCase();

        if (currentStatus != 'PENDING_CONFIRMATION') {
          throw Exception('यह Order अब Confirmation के लिए उपलब्ध नहीं है।');
        }

        if (_isOnlinePayment(data) && !_isPaymentVerified(data)) {
          throw Exception('पहले PhonePe/UPI में पैसा जाँचकर Payment Verify करें।');
        }

        transaction.update(orderRef, {
          'status': 'NEW',
          'confirmedAt': FieldValue.serverTimestamp(),
          'confirmedBy': owner.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final notificationRef = firestore.collection('notifications').doc();
        transaction.set(notificationRef, {
          'recipientId': data['customerId'],
          'title': 'Order Confirmed',
          'message': 'आपका Order ${data['orderNumber'] ?? ''} Owner ने Confirm कर दिया है। अब Kitchen में तैयार होगा।',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': owner.uid,
        });
      });

      _showMessage(context, 'Order Confirm हो गया और Kitchen Display में भेज दिया गया।');
    } catch (e) {
      _showMessage(context, 'Order Confirm नहीं हुआ: $e');
    }
  }

  Future<void> _rejectOrder(
    BuildContext context,
    String orderId,
  ) async {
    if (!_isOwner()) {
      _showMessage(context, 'केवल Owner Order Reject कर सकते हैं।');
      return;
    }

    final owner = FirebaseAuth.instance.currentUser;
    if (owner == null || owner.uid != ownerUid) {
      _showMessage(context, 'Owner Login नहीं है।');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject Order?'),
        content: const Text('क्या आप इस Order को Reject करना चाहते हैं?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('नहीं'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('हाँ, Reject करें'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore.collection('orders').doc(orderId);

      await firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);
        if (!snapshot.exists) throw Exception('Order नहीं मिला।');
        final data = snapshot.data()!;
        if ((data['status'] ?? '').toString().toUpperCase() !=
            'PENDING_CONFIRMATION') {
          throw Exception('यह Order अब Pending नहीं है।');
        }

        transaction.update(orderRef, {
          'status': 'CANCELLED',
          'rejectedAt': FieldValue.serverTimestamp(),
          'rejectedBy': owner.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final notificationRef = firestore.collection('notifications').doc();
        transaction.set(notificationRef, {
          'recipientId': data['customerId'],
          'title': 'Order Rejected',
          'message': 'आपका Order ${data['orderNumber'] ?? ''} Owner द्वारा Reject कर दिया गया है।',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': owner.uid,
        });
      });

      _showMessage(context, 'Order Reject कर दिया गया।');
    } catch (e) {
      _showMessage(context, 'Order Reject नहीं हुआ: $e');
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
        final notificationRef = FirebaseFirestore.instance.collection('notifications').doc();
        transaction.set(notificationRef, {
          'recipientId': data['customerId'],
          'title': 'Order Status Updated',
          'message': 'आपके Order ${data['orderNumber'] ?? ''} का नया Status: $status',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': owner.uid,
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
          _autoPrintNewOrders(orders);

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
                      if (data['isAdvanceOrder'] == true) Text('ADVANCE ORDER: ${data['orderTime'] ?? '-'}', style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold)),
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
                      Text('Membership Discount: ₹${data['membershipDiscount'] ?? data['discount'] ?? 0}'),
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
                      OutlinedButton.icon(
                        onPressed: (paymentPending ||
                                status == 'PENDING_CONFIRMATION')
                            ? null
                            : () async {
                          try {
                            await printOrderReceipt(data);
                            _showMessage(context, 'Printer को Reprint आदेश भेजा गया। अगर Printer connect नहीं है तो पहले Owner Tools में connect करें।');
                          } catch (e) {
                            _showMessage(context, 'Print नहीं हुआ: $e');
                          }
                        },
                        icon: const Icon(Icons.print),
                        label: const Text('PRINT / REPRINT BILL'),
                      ),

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

                      if (status == 'PENDING_CONFIRMATION') ...[
                        const Text(
                          'CUSTOMER ORDER — OWNER CONFIRMATION REQUIRED',
                          style: TextStyle(
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (paymentPending)
                          const Text(
                            'पहले वास्तविक UPI Payment Verify करें, उसके बाद Order Confirm करें।',
                            style: TextStyle(color: Colors.red),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: paymentPending
                                    ? null
                                    : () => _confirmOrder(context, doc.id),
                                icon: const Icon(Icons.check_circle),
                                label: const Text('CONFIRM ORDER'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _rejectOrder(context, doc.id),
                                icon: const Icon(Icons.cancel),
                                label: const Text('REJECT'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (!paymentPending)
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
