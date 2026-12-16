
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerSubscriptionPage extends StatefulWidget {
  const CustomerSubscriptionPage({super.key});

  @override
  State<CustomerSubscriptionPage> createState() =>
      _CustomerSubscriptionPageState();
}

class _CustomerSubscriptionPageState
    extends State<CustomerSubscriptionPage> {
  final utrController = TextEditingController();

  final String upiId = '6372892830-3@ybl';

  String selectedPlan = 'prime';
  String paymentMethod = 'UPI';

  bool loading = false;

  final Map<String, Map<String, dynamic>> plans = {
    'prime': {
      'name': 'Prime',
      'amount': 149,
      'validity': 365,
      'discount': 10,
      'minimumSubtotal': 200,
      'exclusiveMinimum': false,
    },
    'prime_plus': {
      'name': 'Prime Plus',
      'amount': 199,
      'validity': 365,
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

  Future<void> submitRequest() async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('पहले Customer Login करें।');
      return;
    }

    final utr = utrController.text.trim();

    if (paymentMethod == 'UPI' && utr.isEmpty) {
      showMessage('UPI Transaction ID / UTR भरें।');
      return;
    }

    setState(() => loading = true);

    try {
      final firestore = FirebaseFirestore.instance;

      final pendingRequest = await firestore
          .collection('subscription_requests')
          .where('customerId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'PENDING')
          .limit(1)
          .get();

      if (pendingRequest.docs.isNotEmpty) {
        showMessage(
          'आपकी एक Membership Request पहले से Pending है। Owner के Verification का इंतजार करें।',
        );
        return;
      }

      final plan = plans[selectedPlan]!;

      final requestRef =
          firestore.collection('subscription_requests').doc();

      await requestRef.set({
        'customerId': user.uid,
        'customerEmail': user.email ?? '',
        'planId': selectedPlan,
        'planName': plan['name'],
        'amount': plan['amount'],
        'paymentMethod': paymentMethod,
        'transactionId': paymentMethod == 'UPI' ? utr : '',
        'utr': paymentMethod == 'UPI' ? utr : '',
        'status': 'PENDING',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      utrController.clear();

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Request Submitted'),
          content: const Text(
            'आपकी Membership Request भेज दी गई है।\n\n'
            'Owner वास्तविक Payment जाँचकर Approve करेंगे।\n'
            'Approval से पहले Membership Active नहीं होगी।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } on FirebaseException catch (e) {
      showMessage(
        e.code == 'permission-denied'
            ? 'Firebase Permission नहीं मिली।'
            : 'Request भेजने में समस्या हुई।',
      );
    } catch (e) {
      showMessage('Membership Request भेजने में गलती हुई।');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return 'Date not available';
  }

  Widget planCard({
    required String planId,
    required String title,
    required int price,
    required String description,
    required bool selected,
  }) {
    return InkWell(
      onTap: loading
          ? null
          : () {
              setState(() {
                selectedPlan = planId;
              });
            },
      child: Card(
        elevation: selected ? 5 : 2,
        color: selected ? Colors.red.shade50 : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? Colors.red : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: selected ? Colors.red : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(description),
                    const SizedBox(height: 5),
                    Text(
                      'Validity: 365 Days',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Text(
                '₹$price',
                style: const TextStyle(
                  fontSize: 22,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    utrController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Membership'),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('पहले Customer Login करें।'),
        ),
      );
    }

    final selected = plans[selectedPlan]!;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Prime Membership'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('subscriptions')
            .doc(user.uid)
            .snapshots(),
        builder: (context, subscriptionSnapshot) {
          final subscription = subscriptionSnapshot.data?.data();

          final expiry = subscription?['expiresAt'];
          final active = subscription?['active'] == true &&
              expiry is Timestamp &&
              expiry.toDate().isAfter(DateTime.now());

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('subscription_requests')
                .where('customerId', isEqualTo: user.uid)
                .where('status', isEqualTo: 'PENDING')
                .limit(1)
                .snapshots(),
            builder: (context, requestSnapshot) {
              final hasPending =
                  requestSnapshot.data?.docs.isNotEmpty ?? false;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (active) ...[
                      Card(
                        color: Colors.green.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.verified,
                                    color: Colors.green,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Membership Active',
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Plan: ${subscription?['planName'] ?? subscription?['planId'] ?? ''}',
                              ),
                              Text('Valid Until: ${formatDate(expiry)}'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (hasPending) ...[
                      Card(
                        color: Colors.orange.shade50,
                        child: const Padding(
                          padding: EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Icon(
                                Icons.hourglass_top,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'आपकी Membership Request Pending है। Owner Verification का इंतजार करें।',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    const Text(
                      'Choose Your Membership',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    planCard(
                      planId: 'prime',
                      title: 'Prime',
                      price: 149,
                      description:
                          '₹200 या अधिक Food Subtotal पर ₹10 की छूट और Free Home Delivery।',
                      selected: selectedPlan == 'prime',
                    ),

                    planCard(
                      planId: 'prime_plus',
                      title: 'Prime Plus',
                      price: 199,
                      description:
                          '₹100 से अधिक Food Subtotal पर ₹20 की छूट और Free Home Delivery।',
                      selected: selectedPlan == 'prime_plus',
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Payment Details',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Selected Plan: ${selected['name']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      'Membership Amount: ₹${selected['amount']}',
                      style: const TextStyle(
                        fontSize: 20,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    RadioListTile<String>(
                      title: const Text('UPI Payment'),
                      value: 'UPI',
                      groupValue: paymentMethod,
                      onChanged: loading || hasPending || active
                          ? null
                          : (value) {
                              setState(() {
                                paymentMethod = value!;
                              });
                            },
                    ),

                    RadioListTile<String>(
                      title: const Text('Cash Payment'),
                      value: 'CASH',
                      groupValue: paymentMethod,
                      onChanged: loading || hasPending || active
                          ? null
                          : (value) {
                              setState(() {
                                paymentMethod = value!;
                              });
                            },
                    ),

                    if (paymentMethod == 'UPI') ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        'UPI ID: $upiId',
                        style: const TextStyle(
                          fontSize: 17,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'UPI Payment करने के बाद Transaction ID / UTR भरें।',
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: utrController,
                        enabled: !loading && !hasPending && !active,
                        decoration: const InputDecoration(
                          labelText: 'Transaction ID / UTR',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: loading || hasPending || active
                            ? null
                            : submitRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          loading
                              ? 'SENDING REQUEST...'
                              : hasPending
                                  ? 'REQUEST PENDING'
                                  : active
                                      ? 'MEMBERSHIP ACTIVE'
                                      : 'SUBMIT MEMBERSHIP REQUEST',
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'महत्वपूर्ण: UTR या Payment Screenshot अपने आप Payment का प्रमाण नहीं है। Owner UPI/PhonePe या Cash Receipt जाँचकर Membership Activate करेंगे।',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
