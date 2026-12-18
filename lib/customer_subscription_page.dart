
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
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final TextEditingController utrController = TextEditingController();

  String selectedPlan = 'prime';
  String paymentMethod = 'UPI';
  bool loading = false;

  String upiId = 'Owner से UPI ID लें';

  @override
  void initState() {
    super.initState();
    _loadUpi();
  }

  Future<void> _loadUpi() async {
    try {
      final doc = await db.collection('shop_config').doc('settings').get();
      final value = doc.data()?['upiId'];
      if (value is String && value.trim().isNotEmpty && mounted) {
        setState(() => upiId = value.trim());
      }
    } catch (_) {}
  }

  int get price => selectedPlan == 'prime_plus' ? 199 : 149;

  String get planName =>
      selectedPlan == 'prime_plus' ? 'Prime Plus' : 'Prime';

  Future<void> submitRequest() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('पहले Login करें।')),
      );
      return;
    }

    final utr = utrController.text.trim();

    if (paymentMethod == 'UPI' && utr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('UPI Transaction ID डालें।'),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final existing = await db
          .collection('subscription_requests')
          .where('customerId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'PENDING')
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        throw Exception(
          'आपकी एक Membership Request पहले से Pending है।',
        );
      }

      await db.collection('subscription_requests').add({
        'customerId': user.uid,
        'planId': selectedPlan,
        'planName': planName,
        'amount': price,
        'paymentMethod': paymentMethod,
        'transactionId': paymentMethod == 'UPI' ? utr : '',
        'utr': paymentMethod == 'UPI' ? utr : '',
        'status': 'PENDING',
        'createdAt': FieldValue.serverTimestamp(),
      });

      utrController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Membership Request जमा हो गई। Owner Verification का इंतजार करें।',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request जमा नहीं हुई: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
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
        appBar: AppBar(title: const Text('Membership')),
        body: const Center(
          child: Text('Membership के लिए पहले Login करें।'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Prime Membership'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'अपनी Membership चुनें',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),

          RadioListTile<String>(
            value: 'prime',
            groupValue: selectedPlan,
            activeColor: Colors.red,
            title: const Text(
              'Prime - ₹149',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              '₹200 या ज्यादा के Food Bill पर ₹10 छूट।',
            ),
            onChanged: (value) {
              setState(() => selectedPlan = value!);
            },
          ),

          RadioListTile<String>(
            value: 'prime_plus',
            groupValue: selectedPlan,
            activeColor: Colors.red,
            title: const Text(
              'Prime Plus - ₹199',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              '₹100 से ज्यादा के Food Bill पर ₹20 छूट।',
            ),
            onChanged: (value) {
              setState(() => selectedPlan = value!);
            },
          ),

          const Divider(height: 25),

          Text(
            'Membership Price: ₹$price',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),

          const SizedBox(height: 8),
          const Text('Membership Validity: 365 दिन'),

          const SizedBox(height: 20),

          const Text(
            'Payment Method चुनें',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          RadioListTile<String>(
            value: 'UPI',
            groupValue: paymentMethod,
            activeColor: Colors.red,
            title: const Text('UPI Payment'),
            subtitle: const Text('PhonePe / Google Pay / अन्य UPI'),
            onChanged: (value) {
              setState(() => paymentMethod = value!);
            },
          ),

          RadioListTile<String>(
            value: 'Cash',
            groupValue: paymentMethod,
            activeColor: Colors.red,
            title: const Text('Cash Payment'),
            subtitle: const Text('Owner को Cash देकर Request भेजें।'),
            onChanged: (value) {
              setState(() => paymentMethod = value!);
            },
          ),

          if (paymentMethod == 'UPI') ...[
            const SizedBox(height: 12),
            const Text(
              'इस UPI ID पर भुगतान करें:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(
              upiId,
              style: const TextStyle(
                fontSize: 19,
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: utrController,
              decoration: const InputDecoration(
                labelText: 'UPI Transaction ID / UTR',
                hintText: 'भुगतान के बाद Transaction ID डालें',
                border: OutlineInputBorder(),
              ),
            ),
          ],

          const SizedBox(height: 20),

          const Text(
            'ध्यान दें: Request भेजने के बाद Owner आपके भुगतान को खुद Verify करेंगे। Verification होने तक Membership Active नहीं होगी।',
            style: TextStyle(color: Colors.black87),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: loading ? null : submitRequest,
              child: loading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      'Submit Membership Request',
                      style: TextStyle(fontSize: 16),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
