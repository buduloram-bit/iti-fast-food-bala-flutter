
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionManagementPage extends StatefulWidget {
  const SubscriptionManagementPage({super.key});

  @override
  State<SubscriptionManagementPage> createState() =>
      _SubscriptionManagementPageState();
}

class _SubscriptionManagementPageState
    extends State<SubscriptionManagementPage> {
  static const String ownerUid = 'ew8DK3B6dEhvwZXnkDTKrroducx1';

  bool loading = false;

  final Map<String, Map<String, dynamic>> plans = {
    'prime': {
      'name': 'Prime',
      'price': 149,
      'discount': 10,
      'minimumSubtotal': 200,
      'exclusiveMinimum': false,
    },
    'prime_plus': {
      'name': 'Prime Plus',
      'price': 199,
      'discount': 20,
      'minimumSubtotal': 100,
      'exclusiveMinimum': true,
    },
  };

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool isOwner() {
    return FirebaseAuth.instance.currentUser?.uid == ownerUid;
  }

  Future<void> activateSubscription({
    required String customerUid,
    required String planId,
    required String paymentMethod,
    String? requestId,
  }) async {
    if (!isOwner()) {
      showMessage('केवल Owner यह काम कर सकते हैं।');
      return;
    }

    if (customerUid.trim().isEmpty || !plans.containsKey(planId)) {
      showMessage('Customer या Plan की जानकारी सही नहीं है।');
      return;
    }

    if (loading) return;

    setState(() => loading = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final owner = FirebaseAuth.instance.currentUser!;
      final plan = plans[planId]!;

      final subscriptionRef =
          firestore.collection('subscriptions').doc(customerUid);

      final requestRef = requestId == null
          ? null
          : firestore.collection('subscription_requests').doc(requestId);

      await firestore.runTransaction((transaction) async {
        if (requestRef != null) {
          final requestSnapshot =
              await transaction.get(requestRef);

          if (!requestSnapshot.exists ||
              requestSnapshot.data()?['status'] != 'PENDING' ||
              requestSnapshot.data()?['customerId'] != customerUid ||
              requestSnapshot.data()?['planId'] != planId) {
            throw Exception('Membership Request अब Pending नहीं है।');
          }
        }

        final now = DateTime.now();
        final expiry = now.add(const Duration(days: 365));

        transaction.set(subscriptionRef, {
          'customerId': customerUid,
          'planId': planId,
          'planName': plan['name'],
          'price': plan['price'],
          'discount': plan['discount'],
          'minimumSubtotal': plan['minimumSubtotal'],
          'exclusiveMinimum': plan['exclusiveMinimum'],
          'active': true,
          'paymentMethod': paymentMethod,
          'activatedAt': Timestamp.fromDate(now),
          'expiresAt': Timestamp.fromDate(expiry),
          'updatedAt': FieldValue.serverTimestamp(),
          'activatedBy': owner.uid,
        });

        if (requestRef != null) {
          transaction.update(requestRef, {
            'status': 'APPROVED',
            'verifiedBy': owner.uid,
            'verifiedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        final notificationRef = firestore.collection('notifications').doc();
        transaction.set(notificationRef, {
          'recipientId': customerUid,
          'title': 'Membership Activated',
          'message': '${plan['name']} Membership 365 दिनों के लिए Active हो गई है।',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': owner.uid,
        });
      });

      showMessage('Membership सफलतापूर्वक Active हो गई।');
    } catch (e) {
      showMessage('Membership Activate नहीं हुई: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> rejectRequest(String requestId) async {
    if (!isOwner()) {
      showMessage('केवल Owner यह काम कर सकते हैं।');
      return;
    }

    if (loading) return;

    setState(() => loading = true);

    try {
      final owner = FirebaseAuth.instance.currentUser!;

      final requestRef = FirebaseFirestore.instance
          .collection('subscription_requests')
          .doc(requestId);

      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(requestRef);

          if (!snapshot.exists ||
              snapshot.data()?['status'] != 'PENDING') {
            throw Exception('यह Request अब Pending नहीं है।');
          }

          transaction.update(requestRef, {
            'status': 'REJECTED',
            'verifiedBy': owner.uid,
            'verifiedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          final notificationRef = FirebaseFirestore.instance.collection('notifications').doc();
          transaction.set(notificationRef, {
            'recipientId': snapshot.data()?['customerId'],
            'title': 'Membership Request Rejected',
            'message': 'आपकी Membership Request स्वीकार नहीं हुई। अधिक जानकारी के लिए दुकान से संपर्क करें।',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': owner.uid,
          });
        },
      );

      showMessage('Membership Request Reject हो गई।');
    } catch (e) {
      showMessage('Request Reject नहीं हुई: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> showManualActivationDialog() async {
    if (!isOwner()) {
      showMessage('केवल Owner यह काम कर सकते हैं।');
      return;
    }

    final uidController = TextEditingController();
    String planId = 'prime';
    String paymentMethod = 'MANUAL';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Manual Membership Activation'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: uidController,
                      decoration: const InputDecoration(
                        labelText: 'Customer Firebase UID',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: planId,
                      decoration: const InputDecoration(
                        labelText: 'Membership Plan',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'prime',
                          child: Text('Prime - ₹149'),
                        ),
                        DropdownMenuItem(
                          value: 'prime_plus',
                          child: Text('Prime Plus - ₹199'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => planId = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'MANUAL',
                          child: Text('Manual / Cash Verified'),
                        ),
                        DropdownMenuItem(
                          value: 'UPI',
                          child: Text('UPI Verified'),
                        ),
                        DropdownMenuItem(
                          value: 'CASH',
                          child: Text('Cash Verified'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(
                            () => paymentMethod = value,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final uid = uidController.text.trim();

                    if (uid.isEmpty) {
                      showMessage('Customer UID भरें।');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await activateSubscription(
                      customerUid: uid,
                      planId: planId,
                      paymentMethod: paymentMethod,
                    );
                  },
                  child: const Text('Activate'),
                ),
              ],
            );
          },
        );
      },
    );

    uidController.dispose();
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return 'उपलब्ध नहीं';
  }

  Widget requestCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    final customerUid = data['customerId']?.toString() ?? '';
    final planId = data['planId']?.toString() ?? '';
    final planName = data['planName']?.toString() ?? planId;
    final amount = data['amount'] ?? 0;
    final method = data['paymentMethod']?.toString() ?? '';
    final utr = data['utr']?.toString() ?? '';
    final email = data['customerEmail']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              planName,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText('Customer UID: $customerUid'),
            if (email.isNotEmpty) Text('Email: $email'),
            Text('Amount: ₹$amount'),
            Text('Payment: $method'),
            if (method == 'UPI')
              SelectableText('UTR: $utr'),
            Text('Request Date: ${formatDate(data['createdAt'])}'),
            const SizedBox(height: 12),
            const Text(
              'Payment को अपने UPI/PhonePe या Cash Receipt में जाँचें। केवल UTR देखकर Approve न करें।',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: loading ||
                            !plans.containsKey(planId) ||
                            customerUid.isEmpty
                        ? null
                        : () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Verify Payment'),
                                content: const Text(
                                  'क्या आपने वास्तविक Payment अपने UPI/PhonePe या Cash में प्राप्त और Verify कर लिया है?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('नहीं'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('हाँ, Verify किया'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await activateSubscription(
                                customerUid: customerUid,
                                planId: planId,
                                paymentMethod: method,
                                requestId: document.id,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Verify & Activate'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Reject Request'),
                                content: const Text(
                                  'क्या आप इस Membership Request को Reject करना चाहते हैं?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('Reject'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await rejectRequest(document.id);
                            }
                          },
                    child: const Text('Reject'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isOwner()) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Membership Management'),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('यह पेज केवल Owner के लिए है।'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Membership Management'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: loading ? null : showManualActivationDialog,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Manual Activate'),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Membership Rules',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('Prime: ₹149 — 365 Days'),
                  Text('Prime: ₹200 या अधिक Food Subtotal पर ₹10 छूट।'),
                  Divider(),
                  Text('Prime Plus: ₹199 — 365 Days'),
                  Text('Prime Plus: ₹100 से अधिक Food Subtotal पर ₹20 छूट।'),
                  Divider(),
                  Text('दोनों Plans में Free Home Delivery।'),
                  Text('Payment Verify होने के बाद ही Membership Active होगी।'),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Pending Membership Requests',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('subscription_requests')
                  .where('status', isEqualTo: 'PENDING')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Requests लोड नहीं हो सकीं।'),
                  );
                }

                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final requests = snapshot.data?.docs ?? [];

                if (requests.isEmpty) {
                  return const Center(
                    child: Text('अभी कोई Pending Request नहीं है।'),
                  );
                }

                requests.sort((a, b) {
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

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    return requestCard(requests[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
