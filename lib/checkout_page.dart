
import 'package:flutter/material.dart';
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
  final utrController = TextEditingController();

  String orderType = 'Pickup';
  String paymentMethod = 'Cash on Pickup';

  bool loading = false;
  DateTime? scheduledFor;

  String upiId = 'Owner से UPI ID लें';

  late Future<Map<String, dynamic>> membershipFuture;

  int get foodSubtotal => widget.totalPrice;

  @override
  void initState() {
    super.initState();
    membershipFuture = getMembership();
    loadPaymentSettings();
  }

  Future<void> loadPaymentSettings() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('shop_config').doc('settings').get();
      final saved = doc.data()?['upiId'];
      if (saved is String && saved.trim().isNotEmpty && mounted) setState(() => upiId = saved.trim());
    } catch (_) {}
  }

  Future<Map<String, dynamic>> getMembership() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('CUSTOMER_NOT_LOGGED_IN');
    }

    final doc = await FirebaseFirestore.instance
        .collection('subscriptions')
        .doc(user.uid)
        .get();

    if (!doc.exists) {
      return {
        'planId': 'none',
        'discount': 0,
        'deliveryFree': false,
      };
    }

    final data = doc.data()!;
    final expiry = data['expiresAt'];

    if (data['active'] != true ||
        expiry is! Timestamp ||
        !expiry.toDate().isAfter(DateTime.now())) {
      return {
        'planId': 'none',
        'discount': 0,
        'deliveryFree': false,
      };
    }

    final planId = data['planId'];

    if (planId == 'prime_plus') {
      return {
        'planId': 'prime_plus',
        'discount:': 0,
        'discount': foodSubtotal > 100 ? 20 : 0,
        'deliveryFree': true,
      };
    }

    if (planId == 'prime') {
      return {
        'planId': 'prime',
        'discount': foodSubtotal >= 200 ? 10 : 0,
        'deliveryFree': true,
      };
    }

    return {
      'planId': 'none',
      'discount': 0,
      'deliveryFree': false,
    };
  }

  int calculateDeliveryCharge(bool deliveryFree) {
    if (orderType != 'Home Delivery' || deliveryFree) {
      return 0;
    }

    return 20;
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> pickAdvanceOrder() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: scheduledFor ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 30)),
      helpText: 'Advance Order की तारीख चुनें',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: scheduledFor != null
          ? TimeOfDay.fromDateTime(scheduledFor!)
          : const TimeOfDay(hour: 16, minute: 0),
      helpText: 'दुकान का समय शाम 4 बजे से रात 8 बजे तक',
    );
    if (time == null || !mounted) return;
    final selected = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (time.hour < 16 || time.hour > 20 || (time.hour == 20 && time.minute > 0)) {
      showMessage('Advance Order का समय शाम 4:00 से रात 8:00 बजे के बीच रखें।');
      return;
    }
    if (!selected.isAfter(now)) {
      showMessage('Advance Order का समय भविष्य में होना चाहिए।');
      return;
    }
    setState(() => scheduledFor = selected);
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
    final utr = utrController.text.trim();

    if (name.isEmpty || mobile.isEmpty) {
      showMessage('नाम और मोबाइल नंबर भरें।');
      return;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
      showMessage('10 अंकों का सही मोबाइल नंबर भरें।');
      return;
    }

    if (widget.items.isEmpty || foodSubtotal <= 0) {
      showMessage('आपका Cart खाली है।');
      return;
    }

    // Cart की कीमत और Quantity जाँचें।
    int calculatedSubtotal = 0;
    int calculatedItems = 0;

    for (final item in widget.items) {
      final price = item['price'];
      final quantity = item['quantity'];

      if (price is! num ||
          quantity is! num ||
          price <= 0 ||
          quantity <= 0 ||
          quantity != quantity.toInt()) {
        showMessage('Cart में गलत Item जानकारी है।');
        return;
      }

      calculatedSubtotal += price.toInt() * quantity.toInt();
      calculatedItems += quantity.toInt();
    }

    if (calculatedSubtotal != foodSubtotal ||
        calculatedItems != widget.totalItems) {
      showMessage('Cart Total सही नहीं है। Cart दोबारा जाँचें।');
      return;
    }

    if (orderType == 'Home Delivery') {
      if (foodSubtotal <= 200) {
        showMessage(
          'Home Delivery के लिए Food Subtotal ₹200 से अधिक होना चाहिए।',
        );
        return;
      }

      if (address.isEmpty) {
        showMessage('पूरा Delivery Address भरें।');
        return;
      }

      if (paymentMethod != 'Online Payment') {
        showMessage('Home Delivery में UPI Online Payment जरूरी है।');
        return;
      }
    }

    if (paymentMethod == 'Online Payment' && utr.isEmpty) {
      showMessage('UPI Transaction ID / UTR भरें।');
      return;
    }

    setState(() => loading = true);

    try {
      final firestore = FirebaseFirestore.instance;

      // दुकान की स्थिति जाँचें।
      final shopDoc = await firestore
          .collection('shop_config')
          .doc('settings')
          .get();

      final shopData = shopDoc.data();

      if (shopData == null || (shopData['shopOpen'] != true && scheduledFor == null)) {
        throw Exception('SHOP_CLOSED');
      }

      // Home Delivery चालू है या नहीं।
      if (orderType == 'Home Delivery' &&
          shopData['homeDeliveryEnabled'] != true) {
        throw Exception('DELIVERY_DISABLED');
      }

      // Membership की ताजा जानकारी पढ़ें।
      final membership = await getMembership();

      final discount = membership['discount'] as int;
      final deliveryFree = membership['deliveryFree'] as bool;

      final deliveryCharge =
          calculateDeliveryCharge(deliveryFree);

      final grandTotal =
          foodSubtotal + deliveryCharge - discount;

      if (grandTotal < 0) {
        throw Exception('INVALID_TOTAL');
      }

      final paymentStatus =
          paymentMethod == 'Online Payment'
              ? 'PENDING_VERIFICATION'
              : 'PENDING';

      final orderData = {
        'customerId': user.uid,
        'customerEmail': user.email ?? '',
        'customerName': name,
        'mobile': mobile,
        'address':
            orderType == 'Home Delivery' ? address : '',
        'orderType': orderType,
        'orderTime': scheduledFor == null ? timeController.text.trim() : '${scheduledFor!.day.toString().padLeft(2, '0')}/${scheduledFor!.month.toString().padLeft(2, '0')}/${scheduledFor!.year} ${scheduledFor!.hour.toString().padLeft(2, '0')}:${scheduledFor!.minute.toString().padLeft(2, '0')}',
        'isAdvanceOrder': scheduledFor != null,
        'scheduledFor': scheduledFor == null ? null : Timestamp.fromDate(scheduledFor!),
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'transactionId':
            paymentMethod == 'Online Payment' ? utr : '',
        'utr': paymentMethod == 'Online Payment' ? utr : '',
        'items': widget.items,
        'totalItems': widget.totalItems,
        'foodSubtotal': foodSubtotal,
        'membershipPlan': membership['planId'],
        'membershipDiscount': discount,
        'deliveryCharge': deliveryCharge,
        'totalPrice': grandTotal,
        'grandTotal': grandTotal,
        'status': 'PENDING_CONFIRMATION',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final counterRef = firestore
          .collection('counters')
          .doc('orders');

      final orderRef = firestore
          .collection('orders')
          .doc();

      late String orderNumber;

      // एक Transaction में Counter और Order सेव करें।
      await firestore.runTransaction((transaction) async {
        final counterSnapshot =
            await transaction.get(counterRef);

        if (!counterSnapshot.exists) {
          throw Exception('ORDER_COUNTER_MISSING');
        }

        final currentNumber =
            (counterSnapshot.data()?['lastNumber'] as num?)
                    ?.toInt() ??
                0;

        final nextNumber = currentNumber + 1;

        orderNumber =
            'ITI-${nextNumber.toString().padLeft(3, '0')}';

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
          content: Text(
            'Order Number: $orderNumber\n\n'
            'Food Subtotal: ₹$foodSubtotal\n'
            'Membership Discount: ₹$discount\n'
            'Delivery Charge: ₹$deliveryCharge\n'
            'Grand Total: ₹$grandTotal\n\n'
            'Online Payment Owner द्वारा Verify होने के बाद Confirm होगा।',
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
      if (e.toString().contains('SHOP_CLOSED')) {
        showMessage('दुकान अभी बंद है। Order नहीं लिया जा सकता।');
      } else if (e.toString().contains('DELIVERY_DISABLED')) {
        showMessage('अभी Home Delivery बंद है। Pickup चुनें।');
      } else if (e.toString().contains('ORDER_COUNTER_MISSING')) {
        showMessage('Order Counter नहीं मिला। Owner से संपर्क करें।');
      } else if (e.toString().contains('INVALID_TOTAL')) {
        showMessage('Order का Total गलत है।');
      } else {
        showMessage('Order भेजने में गलती हुई। दोबारा कोशिश करें।');
      }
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
    utrController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<Map<String, dynamic>>(
          future: membershipFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Membership जानकारी लोड नहीं हुई। इंटरनेट जाँचें और दोबारा कोशिश करें।',
                  textAlign: TextAlign.center,
                ),
              );
            }

            final membership = snapshot.data!;

            final discount = membership['discount'] as int;
            final deliveryFree =
                membership['deliveryFree'] as bool;

            final deliveryCharge =
                calculateDeliveryCharge(deliveryFree);

            final grandTotal =
                foodSubtotal + deliveryCharge - discount;

            return Column(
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
                  final price = (item['price'] as num).toInt();
                  final quantity =
                      (item['quantity'] as num).toInt();

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${item['name']} x $quantity = ₹${price * quantity}',
                    ),
                  );
                }),

                const Divider(height: 25),

                Text('Total Items: ${widget.totalItems}'),
                Text('Food Subtotal: ₹$foodSubtotal'),

                Text('Membership: ${membership['planId']}'),

                Text(
                  'Membership Discount: -₹$discount',
                  style: const TextStyle(color: Colors.green),
                ),

                Text('Delivery Charge: ₹$deliveryCharge'),

                Text(
                  'Grand Total: ₹$grandTotal',
                  style: const TextStyle(
                    fontSize: 21,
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
                  title: Text(
                    'Home Delivery (Food Subtotal > ₹200)',
                    style: TextStyle(
                      color: foodSubtotal > 200
                          ? Colors.black
                          : Colors.grey,
                    ),
                  ),
                  value: 'Home Delivery',
                  groupValue: orderType,
                  onChanged: loading || foodSubtotal <= 200
                      ? null
                      : (value) {
                          setState(() {
                            orderType = value!;
                            paymentMethod = 'Online Payment';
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

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_available, color: Colors.deepOrange),
                    title: Text(scheduledFor == null ? 'Advance Order (वैकल्पिक)' : 'Advance Order चुना गया'),
                    subtitle: Text(scheduledFor == null
                        ? 'भविष्य की तारीख और समय चुनें (शाम 4–8 बजे)'
                        : '${scheduledFor!.day}/${scheduledFor!.month}/${scheduledFor!.year}  ${TimeOfDay.fromDateTime(scheduledFor!).format(context)}'),
                    trailing: Wrap(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(onPressed: loading ? null : pickAdvanceOrder, icon: const Icon(Icons.calendar_month)),
                      if (scheduledFor != null) IconButton(onPressed: loading ? null : () => setState(() => scheduledFor = null), icon: const Icon(Icons.close)),
                    ]),
                  ),
                ),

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

                if (orderType == 'Pickup') ...[
                  RadioListTile<String>(
                    title: const Text('Cash on Pickup'),
                    value: 'Cash on Pickup',
                    groupValue: paymentMethod,
                    onChanged: loading
                        ? null
                        : (value) {
                            setState(() {
                              paymentMethod = value!;
                            });
                          },
                  ),
                ],

                RadioListTile<String>(
                  title: const Text('UPI Online Payment'),
                  value: 'Online Payment',
                  groupValue: paymentMethod,
                  onChanged: loading
                      ? null
                      : (value) {
                          setState(() {
                            paymentMethod = value!;
                          });
                        },
                ),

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

                  const SizedBox(height: 10),

                  const Text(
                    'UPI से Payment करने के बाद Transaction ID / UTR भरें। Owner वास्तविक भुगतान जाँचकर Order Verify करेंगे।',
                  ),

                  const SizedBox(height: 10),

                  TextField(
                    controller: utrController,
                    decoration: const InputDecoration(
                      labelText: 'Transaction ID / UTR',
                      border: OutlineInputBorder(),
                    ),
                  ),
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
            );
          },
        ),
      ),
    );
  }
}
