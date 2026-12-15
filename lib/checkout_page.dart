
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CheckoutPage extends StatefulWidget {
  final int totalItems;
  final int totalPrice;
  final List<Map<String, dynamic>> items;

  const CheckoutPage({
    super.key,
    required this.totalItems,
    required this.totalPrice,
    required this.items,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final addressController = TextEditingController();
  final timeController = TextEditingController();

  String orderType = 'Pickup';
  String paymentMethod = 'Cash on Pickup';

  File? paymentScreenshot;
  bool loading = false;

  final String upiId = '6372892830-3@ybl';

  Future<void> chooseScreenshot() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        setState(() {
          paymentScreenshot = File(image.path);
        });
      }
    } catch (e) {
      showMessage('Screenshot नहीं चुना जा सका।');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> confirmOrder() async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('पहले Customer Login करें।');
      return;
    }

    final name = nameController.text.trim();
    final mobile = mobileController.text.trim();
    final address = addressController.text.trim();

    if (name.isEmpty || mobile.isEmpty) {
      showMessage('नाम और मोबाइल नंबर भरें।');
      return;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
      showMessage('10 अंकों का सही मोबाइल नंबर भरें।');
      return;
    }

    if (widget.items.isEmpty || widget.totalPrice <= 0) {
      showMessage('आपका Cart खाली है।');
      return;
    }

    if (orderType == 'Home Delivery' && address.isEmpty) {
      showMessage('पूरा Delivery Address भरें।');
      return;
    }

    if (paymentMethod == 'Online Payment' &&
        paymentScreenshot == null) {
      showMessage('Payment Screenshot चुनें।');
      return;
    }

    setState(() => loading = true);

    try {
      final orderData = {
        'customerId': user.uid,
        'customerEmail': user.email ?? '',
        'customerName': name,
        'mobile': mobile,
        'address': orderType == 'Home Delivery' ? address : '',
        'orderType': orderType,
        'orderTime': timeController.text.trim(),
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentMethod == 'Online Payment'
            ? 'PENDING_VERIFICATION'
            : 'PENDING',
        'paymentScreenshotUploaded': false,
        'items': widget.items,
        'totalItems': widget.totalItems,
        'totalPrice': widget.totalPrice,
        'status': 'NEW',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final firestore = FirebaseFirestore.instance;

final counterRef = firestore
    .collection('counters')
    .doc('orders');

final orderRef = firestore
    .collection('orders')
    .doc();

late String orderNumber;

await firestore.runTransaction((transaction) async {
  final counterSnapshot = await transaction.get(counterRef);

  if (!counterSnapshot.exists) {
    throw Exception('Order counter नहीं मिला।');
  }

  final currentNumber =
      (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0;

  final nextNumber = currentNumber + 1;

  orderNumber = 'ITI-${nextNumber.toString().padLeft(3, '0')}';

  transaction.update(counterRef, {
    'lastNumber': nextNumber,
  });

  transaction.set(orderRef, {
    ...orderData,
    'orderNumber': orderNumber,
    'orderSequence': nextNumber,
  });
});
      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Order सफलतापूर्वक भेजा गया!'),
          content: const Text(
            'आपका Order दुकान पर पहुँच गया है। '
            'Owner से Payment और Order की पुष्टि कर लें।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      showMessage(
        e.code == 'permission-denied'
            ? 'Firebase Permission नहीं मिली। Rules जाँचें।'
            : 'Order सेव नहीं हुआ। इंटरनेट जाँचें।',
      );
    } catch (e) {
      showMessage('Order भेजने में गलती हुई। दोबारा कोशिश करें।');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paymentOptions = orderType == 'Pickup'
        ? ['Cash on Pickup', 'Online Payment']
        : ['Cash on Delivery', 'Online Payment'];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Summary',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            ...widget.items.map((item) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  '${item['name']} x ${item['quantity']}'
                  '  =  ₹${(item['price'] as int) * (item['quantity'] as int)}',
                ),
              );
            }),

            const Divider(height: 25),

            Text('Total Items: ${widget.totalItems}'),
            Text(
              'Total Amount: ₹${widget.totalPrice}',
              style: const TextStyle(
                fontSize: 20,
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),

            const Divider(height: 30),

            const Text(
              'Customer Details',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Customer Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: '10 Digit Mobile Number',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Order Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            RadioListTile<String>(
              title: const Text('Pickup'),
              value: 'Pickup',
              groupValue: orderType,
              onChanged: loading
                  ? null
                  : (value) {
                      setState(() {
                        orderType = value!;
                        paymentMethod = 'Cash on Pickup';
                      });
                    },
            ),

            RadioListTile<String>(
              title: const Text('Home Delivery'),
              value: 'Home Delivery',
              groupValue: orderType,
              onChanged: loading
                  ? null
                  : (value) {
                      setState(() {
                        orderType = value!;
                        paymentMethod = 'Cash on Delivery';
                      });
                    },
            ),

            if (orderType == 'Home Delivery') ...[
              TextField(
                controller: addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Full Delivery Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              controller: timeController,
              decoration: const InputDecoration(
                labelText: 'Preferred Order Time',
                hintText: 'Example: 5:00 PM',
                border: OutlineInputBorder(),
              ),
            ),

            const Divider(height: 30),

            const Text(
              'Payment Method',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            ...paymentOptions.map((option) {
              return RadioListTile<String>(
                title: Text(option),
                value: option,
                groupValue: paymentMethod,
                onChanged: loading
                    ? null
                    : (value) {
                        setState(() {
                          paymentMethod = value!;
                        });
                      },
              );
            }),

            if (paymentMethod == 'Online Payment') ...[
              const SizedBox(height: 10),

              const Text(
                'UPI Payment',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              SelectableText(
                'UPI ID: $upiId',
                style: const TextStyle(
                  fontSize: 17,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Payment करने के बाद Screenshot चुनें:',
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: loading ? null : chooseScreenshot,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Choose Payment Screenshot'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),

              if (paymentScreenshot != null) ...[
                const SizedBox(height: 12),

                const Text(
                  'Selected Screenshot (इस मोबाइल पर):',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Image.file(
                  paymentScreenshot!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),

                TextButton.icon(
                  onPressed: loading
                      ? null
                      : () {
                          setState(() {
                            paymentScreenshot = null;
                          });
                        },
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text(
                    'Remove Screenshot',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ],

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : confirmOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  loading ? 'SENDING ORDER...' : 'CONFIRM ORDER',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
