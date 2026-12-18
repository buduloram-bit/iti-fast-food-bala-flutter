
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'owner_payment_settings_page.dart';
import 'daily_ledger_page.dart';
import 'orders_management_page.dart';
import 'subscription_management_page.dart';
import 'kitchen_display_page.dart';
import 'menu_management_page.dart';
import 'owner_tools_page.dart';
import 'notifications_page.dart';
import 'backup_restore_page.dart';

const String defaultWelcomeMessage =
    'Electrician का हुनर और Fast Food का स्वाद he babal,,,\n'
    'ITI FAST FOOD BALA — दोनों में he kamal! ,,,\n'
    'करंट जैसी Speed, स्वाद का खजाना,\n'
    'Welcome है आपका ITI FAST FOOD BALA में bar bar Aana,';

class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  final String settingsCollection = 'shop_config';
  final String settingsDocument = 'settings';

  Future<void> _updateSetting(
    BuildContext context,
    String field,
    bool value,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection(settingsCollection)
          .doc(settingsDocument)
          .set({
        field: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            field == 'shopOpen'
                ? (value ? 'Shop OPEN कर दी गई।' : 'Shop CLOSED कर दी गई।')
                : (value
                    ? 'Home Delivery ON कर दी गई।'
                    : 'Home Delivery OFF कर दी गई।'),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Setting Save नहीं हुई: $e')),
      );
    }
  }

  Future<void> _editWelcomeMessage(
    BuildContext context,
    String currentMessage,
  ) async {
    final controller = TextEditingController(
      text: currentMessage,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Welcome Message बदलें'),
        content: TextField(
          controller: controller,
          maxLines: 6,
          maxLength: 500,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'अपना Welcome Message लिखें',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && controller.text.trim().isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection(settingsCollection)
            .doc(settingsDocument)
            .set({
          'welcomeMessage': controller.text.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Welcome Message Save हो गया।'),
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save नहीं हुआ: $e')),
        );
      }
    }

    controller.dispose();
  }

  Widget _pageTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget page,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.red, size: 35),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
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
        stream: FirebaseFirestore.instance
            .collection(settingsCollection)
            .doc(settingsDocument)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};

          final shopOpen = data['shopOpen'] is bool
              ? data['shopOpen'] as bool
              : true;

          final deliveryEnabled =
              data['homeDeliveryEnabled'] is bool
                  ? data['homeDeliveryEnabled'] as bool
                  : true;

          final savedWelcome = data['welcomeMessage'];
          final welcomeMessage =
              savedWelcome is String &&
                      savedWelcome.trim().isNotEmpty
                  ? savedWelcome
                  : defaultWelcomeMessage;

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
                      : (value) => _updateSetting(
                            context,
                            'shopOpen',
                            value,
                          ),
                ),
              ),

              const SizedBox(height: 10),

              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    Icons.delivery_dining,
                    color: deliveryEnabled
                        ? Colors.green
                        : Colors.red,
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
                      : (value) => _updateSetting(
                            context,
                            'homeDeliveryEnabled',
                            value,
                          ),
                ),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.restaurant_menu,
                title: 'Menu Management',
                subtitle:
                    'Food जोड़ें, Edit करें, Delete करें और Availability बदलें',
                page: const MenuManagementPage(),
              ),

              const SizedBox(height: 10),

              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.edit_note,
                    color: Colors.red,
                    size: 35,
                  ),
                  title: const Text(
                    'Welcome Message बदलें',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Customer Home Screen का संदेश बदलें',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _editWelcomeMessage(
                    context,
                    welcomeMessage,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.notifications_active,
                title: 'Notification Center',
                subtitle: 'सभी ग्राहकों या एक ग्राहक को संदेश भेजें',
                page: const OwnerNotificationsPage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.receipt_long,
                title: 'Orders Management',
                subtitle: 'ग्राहकों के ऑर्डर देखें और Status बदलें',
                page: const OrdersManagementPage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.workspace_premium,
                title: 'Membership Management',
                subtitle:
                    'Prime और Prime Plus Requests Verify और Activate करें',
                page: const SubscriptionManagementPage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.kitchen,
                title: 'Kitchen Display',
                subtitle: 'नए Orders और Kitchen Status देखें',
                page: const KitchenDisplayPage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.qr_code_2,
                title: 'Payment QR & UPI Management',
                subtitle: 'अपना QR Code और UPI ID सेट करें',
                page: const OwnerPaymentSettingsPage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.account_balance_wallet,
                title: 'Daily Cash / PhonePe हिसाब',
                subtitle: 'आज की कमाई, खर्च और Closing Balance',
                page: const DailyLedgerPage(),
              ),

              const SizedBox(height: 10),
              _pageTile(
                context,
                icon: Icons.backup,
                title: 'Backup & Restore',
                subtitle: 'Firestore का Backup बनाएँ और JSON से Restore करें',
                page: const BackupRestorePage(),
              ),

              const SizedBox(height: 10),

              _pageTile(
                context,
                icon: Icons.business_center,
                title: 'All Business Tools',
                subtitle: 'Offline Billing, Voice, Udhaar, Stock, Reports, Ranking, Staff, Printer और Feedback',
                page: const OwnerToolsPage(),
              ),
            ],
          );
        },
      ),
    );
  }
}
