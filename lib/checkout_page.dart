
import 'package:flutter/material.dart';

class CheckoutPage extends StatefulWidget {
  final int totalItems;
  final int totalPrice;

  const CheckoutPage({
    super.key,
    required this.totalItems,
    required this.totalPrice,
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

  @override
  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    timeController.dispose();
    super.dispose();
  }

  void confirmOrder() {
    if (nameController.text.trim().isEmpty ||
        mobileController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('नाम और मोबाइल नंबर भरें'),
        ),
      );
      return;
    }

    if (orderType == 'Home Delivery' &&
        addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Delivery Address भरें'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Order Details'),
        content: Text(
          'नाम: ${nameController.text}\n'
          'मोबाइल: ${mobileController.text}\n'
          'Order: $orderType\n'
          'Payment: $paymentMethod\n'
          'Items: ${widget.totalItems}\n'
          'Total: ₹${widget.totalPrice}\n\n'
          'यह अभी Demo Checkout है। ऑर्डर अभी सर्वर पर नहीं भेजा गया है।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ठीक है'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Checkout',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Customer Details',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Customer Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: mobileController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            const SizedBox(height: 22),

            const Text(
              'Order Type',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            RadioListTile<String>(
              title: const Text('Pickup'),
              value: 'Pickup',
              groupValue: orderType,
              activeColor: Colors.red,
              onChanged: (value) {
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
              activeColor: Colors.red,
              onChanged: (value) {
                setState(() {
                  orderType = value!;
                  paymentMethod = 'Online Payment';
                });
              },
            ),

            if (orderType == 'Home Delivery') ...[
              const SizedBox(height: 10),
              TextField(
                controller: addressController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Full Delivery Address',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
              ),
            ],

            const SizedBox(height: 22),

            const Text(
              'Order Time',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: timeController,
              decoration: const InputDecoration(
                labelText: 'Order Time (जैसे 5:30 PM)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.access_time),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Payment Method',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            RadioListTile<String>(
              title: const Text('Online Payment'),
              value: 'Online Payment',
              groupValue: paymentMethod,
              activeColor: Colors.red,
              onChanged: (value) {
                setState(() {
                  paymentMethod = value!;
                });
              },
            ),

            RadioListTile<String>(
              title: const Text('Cash on Pickup'),
              value: 'Cash on Pickup',
              groupValue: paymentMethod,
              activeColor: Colors.red,
              onChanged: orderType == 'Pickup'
                  ? (value) {
                      setState(() {
                        paymentMethod = value!;
                      });
                    }
                  : null,
            ),

            RadioListTile<String>(
              title: const Text('Cash on Delivery'),
              value: 'Cash on Delivery',
              groupValue: paymentMethod,
              activeColor: Colors.red,
              onChanged: (value) {
                setState(() {
                  paymentMethod = value!;
                });
              },
            ),

            const SizedBox(height: 20),

            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Total Items: ${widget.totalItems}'),
                    const SizedBox(height: 8),
                    Text(
                      'Food Total: ₹${widget.totalPrice}',
                      style: const TextStyle(
                        fontSize: 20,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: confirmOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'CONFIRM ORDER',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
