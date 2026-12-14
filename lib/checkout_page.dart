
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  String paymentMethod = 'Online Payment';
  File? paymentScreenshot;

  final String upiId = '6372892830-3@ybl';

  Future<void> chooseScreenshot() async {
    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      setState(() {
        paymentScreenshot = File(image.path);
      });
    }
  }

  void confirmOrder() {
    if (nameController.text.trim().isEmpty ||
        mobileController.text.trim().isEmpty) {
      showMessage('नाम और मोबाइल नंबर भरें।');
      return;
    }

    if (orderType == 'Home Delivery' &&
        addressController.text.trim().isEmpty) {
      showMessage('पूरा Delivery Address भरें।');
      return;
    }

    if (paymentMethod == 'Online Payment' &&
        paymentScreenshot == null) {
      showMessage('Payment Screenshot चुनें।');
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Order Details'),
        content: const Text(
          'Checkout Demo पूरा हुआ। अभी Order Server पर नहीं भेजा गया है।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
            const SizedBox(height: 10),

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
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Order Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            RadioListTile<String>(
              title: const Text('Pickup'),
              value: 'Pickup',
              groupValue: orderType,
              onChanged: (value) {
                setState(() => orderType = value!);
              },
            ),

            RadioListTile<String>(
              title: const Text('Home Delivery'),
              value: 'Home Delivery',
              groupValue: orderType,
              onChanged: (value) {
                setState(() => orderType = value!);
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
                labelText: 'Order Time',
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

            RadioListTile<String>(
              title: const Text('Online Payment'),
              value: 'Online Payment',
              groupValue: paymentMethod,
              onChanged: (value) {
                setState(() => paymentMethod = value!);
              },
            ),

            RadioListTile<String>(
              title: const Text('Cash on Pickup'),
              value: 'Cash on Pickup',
              groupValue: paymentMethod,
              onChanged: (value) {
                setState(() => paymentMethod = value!);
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

              const SizedBox(height: 12),

              const Text(
                'Payment करने के बाद Screenshot चुनें:',
              ),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: chooseScreenshot,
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
                  'Selected Screenshot:',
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
                  onPressed: () {
                    setState(() => paymentScreenshot = null);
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
