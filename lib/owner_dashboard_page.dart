
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'owner_payment_settings_page.dart';
import 'daily_ledger_page.dart';
import 'orders_management_page.dart';
import 'subscription_management_page.dart';
import 'kitchen_display_page.dart';

const String ownerDefaultWelcomeMessage =
    'Electrician का हुनर और Fast Food का स्वाद he babal,,,\n'
    'ITI FAST FOOD BALA — दोनों में he kamal! ,,,\n'
    'करंट जैसी Speed, स्वाद का खजाना,\n'
    'Welcome है आपका ITI FAST FOOD BALA में bar bar Aana,';

class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  CollectionReference<Map<String, dynamic>> get _settings =>
      FirebaseFirestore.instance.collection('shop_config');

  DocumentReference<Map<String, dynamic>> get _settingsDocument =>
      _settings.doc('settings');

  Future<void> _updateSetting(
    BuildContext context,
    String field,
    bool value,
  ) async {
    try {
      await _settingsDocument.set({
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

  Future<void> _editWelcomeMessage(
    BuildContext context,
    String currentMessage,
  ) async {
    final controller = TextEditingController(
      text: currentMessage,
    );

    final formKey = GlobalKey<FormState>();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Welcome Message बदलें'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              maxLines: 6,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Customer Home Screen Message',
                hintText: 'अपना Welcome Message लिखें',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Welcome Message खाली नहीं हो सकता।';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save Message'),
            ),
          ],
        );
      },
    );

    if (shouldSave == true) {
      try {
        await _settingsDocument.set({
          'welcomeMessage': controller.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Welcome Message सफलतापूर्वक Save हो गया।',
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Welcome Message Save नहीं हुआ: $e'),
            ),
          );
        }
      }
    }

    controller.dispose();
  }

  Widget _dashboardButton({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(
          icon,
          color: Colors.red,
          size: 35,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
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
        stream: _settingsDocument.snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};

          final shopOpen = data['shopOpen'] is bool
              ? data['shopOpen'] as bool
              : true;

          final deliveryEnabled =
              data['homeDeliveryEnabled'] is bool
                  ? data['homeDeliveryEnabled'] as bool
                  : true;

          final savedMessage = data['welcomeMessage'];

          final welcomeMessage =
              savedMessage is String &&
                      savedMessage.trim().isNotEmpty
                  ? savedMessage
                  : ownerDefaultWelcomeMessage;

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

              // Welcome Message Management
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.edit_note,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Home Screen Welcome Message',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    welcomeMessage,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.edit),
                  onTap: snapshot.hasError
                      ? null
                      : () => _editWelcomeMessage(
                            context,
                            welcomeMessage,
                          ),
                ),
              ),

              const SizedBox(height: 10),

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
              _dashboardButton(
                context: context,
                icon: Icons.receipt_long,
                title: 'Orders Management',
                subtitle: 'ग्राहकों के ऑर्डर देखें और Status बदलें',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OrdersManagementPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Membership Management
              _dashboardButton(
                context: context,
                icon: Icons.workspace_premium,
                title: 'Membership Management',
                subtitle:
                    'Prime और Prime Plus Requests Verify, Reject और Activate करें',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const SubscriptionManagementPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Kitchen Display
              _dashboardButton(
                context: context,
                icon: Icons.kitchen,
                title: 'Kitchen Display',
                subtitle: 'नए Orders और Kitchen Status देखें',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const KitchenDisplayPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Payment Settings
              _dashboardButton(
                context: context,
                icon: Icons.qr_code_2,
                title: 'Payment QR & UPI Management',
                subtitle: 'अपना QR Code और UPI ID सेट करें',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const OwnerPaymentSettingsPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Daily Ledger
              _dashboardButton(
                context: context,
                icon: Icons.account_balance_wallet,
                title: 'Daily Cash / PhonePe हिसाब',
                subtitle: 'आज की कमाई, खर्च और Closing Balance',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DailyLedgerPage(),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
