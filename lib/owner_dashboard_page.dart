
import 'package:flutter/material.dart';
import 'owner_payment_settings_page.dart';
import 'daily_ledger_page.dart';

class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Owner Dashboard'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(height: 25),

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

            const SizedBox(height: 12),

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
        ),
      ),
    );

  }
}
