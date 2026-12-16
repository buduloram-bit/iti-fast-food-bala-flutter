
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'owner_payment_settings_page.dart';
import 'daily_ledger_page.dart';
import 'orders_management_page.dart';
import 'subscription_management_page.dart';
import 'kitchen_display_page.dart';
class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  Future<void> _updateSetting(
    BuildContext context,
    String field,
    bool value,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('settings')
          .doc('shop_config')
          .set({
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              field == 'shopOpen'
                  ? (value
                      ? 'Shop OPEN कर दी गई।'
                      : 'Shop CLOSED कर दी गई।')
                  : (value
                      ? 'Home Delivery ON कर दी गई।'
                      : 'Home Delivery OFF कर दी गई।'),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Setting Save नहीं हुई: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Owner Dashboard'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('settings')
            .doc('shop_config')
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};

          final shopOpen = data['shopOpen'] == true;
          final deliveryEnabled =
              data['homeDeliveryEnabled'] == true;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'ITI FAST FOOD BALA',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Welcome, Owner!'),
              const SizedBox(height: 20),

              if (snapshot.hasError)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Firebase Settings लोड नहीं हो पाईं।',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),

              // Shop OPEN / CLOSED
              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    Icons.store,
                    color: shopOpen ? Colors.green : Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Shop OPEN / CLOSED',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    shopOpen ? 'दुकान चालू है' : 'दुकान बंद है',
                  ),
                  value: shopOpen,
                  activeThumbColor: Colors.green,
                  onChanged: snapshot.hasError
                      ? null
                      : (value) {
                          _updateSetting(context, 'shopOpen', value);
                        },
                ),
              ),

              const SizedBox(height: 10),

              // Home Delivery ON / OFF
              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    Icons.delivery_dining,
                    color: deliveryEnabled ? Colors.green : Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Home Delivery ON / OFF',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    deliveryEnabled
                        ? 'Home Delivery चालू है'
                        : 'Home Delivery बंद है',
                  ),
                  value: deliveryEnabled,
                  activeThumbColor: Colors.green,
                  onChanged: snapshot.hasError
                      ? null
                      : (value) {
                          _updateSetting(
                            context,
                            'homeDeliveryEnabled',
                            value,
                          );
                        },
                ),
              ),

              const SizedBox(height: 10),

              // Orders Management
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.receipt_long,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Orders Management',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'ग्राहकों के ऑर्डर देखें और Status बदलें',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const OrdersManagementPage(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Membership Management
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.workspace_premium,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Membership Management',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Prime और Prime Plus Requests Verify, Reject और Activate करें',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const SubscriptionManagementPage(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),
                            // Kitchen Display
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.kitchen,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Kitchen Display',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'नए Orders और Kitchen Status देखें',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const KitchenDisplayPage(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),
              // Payment Settings
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.qr_code_2,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Payment QR & UPI Management',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'अपना QR Code और UPI ID सेट करें',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const OwnerPaymentSettingsPage(),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Daily Ledger
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Daily Cash / PhonePe हिसाब',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'आज की कमाई, खर्च और Closing Balance',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const DailyLedgerPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
