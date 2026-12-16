
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubscriptionManagementPage extends StatefulWidget {
  const SubscriptionManagementPage({super.key});

  @override
  State<SubscriptionManagementPage> createState() =>
      _SubscriptionManagementPageState();
}

class _SubscriptionManagementPageState
    extends State<SubscriptionManagementPage> {
  static const String ownerUid = 'ew8DK3B6dEhvwZXnkDTKrroducx1';

  final FirebaseFirestore db = FirebaseFirestore.instance;
  bool loading = false;

  // नए Membership Discount Rules
  int calculateDiscount(String planId, int subtotal) {
    if (planId == 'prime_plus' && subtotal > 100) {
      return 20;
    }

    if (planId == 'prime' && subtotal >= 200) {
      return 10;
    }

    return 0;
  }

  Future<void> activateSubscription({
    required String customerUid,
    required String planId,
    String paymentMethod = 'MANUAL',
    DocumentReference<Map<String, dynamic>>? requestRef,
  }) async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      throw Exception('केवल Owner Membership Activate कर सकता है।');
    }

    if (customerUid.trim().isEmpty) {
      throw Exception('Customer UID खाली है।');
    }

    final now = DateTime.now();
    final expiresAt = now.add(const Duration(days: 365));

    final isPrimePlus = planId == 'prime_plus';
    final planName = isPrimePlus ? 'Prime Plus' : 'Prime';
    final price = isPrimePlus ? 199 : 149;
    final discount = isPrimePlus ? 20 : 10;
    final minimumSubtotal = isPrimePlus ? 100 : 200;
    final exclusiveMinimum = isPrimePlus;

    final subscriptionRef =
        db.collection('subscriptions').doc(customerUid);

    await db.runTransaction((transaction) async {
      if (requestRef != null) {
        final requestSnapshot =
            await transaction.get(requestRef);

        if (!requestSnapshot.exists ||
            requestSnapshot.data()?['status'] != 'PENDING') {
          throw Exception('यह Request अब Pending नहीं है।');
        }
      }

      transaction.set(subscriptionRef, {
        'customerId': customerUid,
        'planId': planId,
        'planName': planName,
        'price': price,
        'discount': discount,
        'minimumSubtotal': minimumSubtotal,
        'exclusiveMinimum': exclusiveMinimum,
        'active': true,
        'paymentMethod': paymentMethod,
        'activatedAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(expiresAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (requestRef != null) {
        transaction.update(requestRef, {
          'status': 'APPROVED',
          'verifiedBy': ownerUid,
          'verifiedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> rejectRequest(DocumentReference requestRef) async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      throw Exception('केवल Owner Request Reject कर सकता है।');
    }

    await requestRef.update({
      'status': 'REJECTED',
      'verifiedBy': ownerUid,
      'verifiedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> manualActivationDialog() async {
    final uidController = TextEditingController();
    String selectedPlan = 'prime';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Manual Membership Activate'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: uidController,
                    decoration: const InputDecoration(
                      labelText: 'Customer Firebase UID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    value: selectedPlan,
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
                        setDialogState(() {
                          selectedPlan = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final uid = uidController.text.trim();

                    if (uid.isEmpty) return;

                    Navigator.pop(dialogContext);

                    try {
                      await activateSubscription(
                        customerUid: uid,
                        planId: selectedPlan,
                      );

                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Membership Activated!'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    }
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

  Widget requestCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final customerUid = data['customerId']?.toString() ?? '';
    final planId = data['planId']?.toString() ?? 'prime';
    final planName =
        planId == 'prime_plus' ? 'Prime Plus' : 'Prime';
    final paymentMethod =
        data['paymentMethod']?.toString() ?? 'Not specified';
    final amount = data['amount'] ?? data['price'] ?? '-';
    final utr = data['transactionId']?.toString() ??
        data['utr']?.toString() ??
        'Not provided';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              planName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText('Customer UID: $customerUid'),
            Text('Payment: $paymentMethod'),
            Text('Amount: ₹$amount'),
            SelectableText('Transaction ID / UTR: $utr'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            setState(() => loading = true);
                            try {
                              await activateSubscription(
                                customerUid: customerUid,
                                planId: planId,
                                paymentMethod: paymentMethod,
                                requestRef: doc.reference,
                              );

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Membership Activated!',
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => loading = false);
                              }
                            }
                          },
                    child: const Text('Verify & Activate'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            try {
                              await rejectRequest(doc.reference);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Request Rejected'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')),
                                );
                              }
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
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      return Scaffold(
        appBar: AppBar(title: const Text('Membership Management')),
        body: const Center(
          child: Text('केवल Owner इस पेज को खोल सकता है।'),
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
        onPressed: manualActivationDialog,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Manual Activate'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db
            .collection('subscription_requests')
            .where('status', isEqualTo: 'PENDING')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                color: Colors.red.shade50,
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Membership Discount Rules',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text('Prime: ₹200 या ज्यादा पर ₹10 छूट'),
                      Text('Prime Plus: ₹100 से ज्यादा पर ₹20 छूट'),
                      Text('Membership Validity: 365 Days'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Pending Requests (${requests.length})',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (requests.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(25),
                  child: Center(
                    child: Text('कोई Pending Request नहीं है।'),
                  ),
                ),
              ...requests.map(requestCard),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }
}
