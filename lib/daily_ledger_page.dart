
import 'package:flutter/material.dart';

class DailyLedgerPage extends StatefulWidget {
  const DailyLedgerPage({super.key});

  @override
  State<DailyLedgerPage> createState() => _DailyLedgerPageState();
}

class _DailyLedgerPageState extends State<DailyLedgerPage> {
  final shopOpenerController = TextEditingController();
  final entryPersonController = TextEditingController();

  final cashIncomeController = TextEditingController();
  final phonePeIncomeController = TextEditingController();
  final cashExpenseController = TextEditingController();
  final phonePeExpenseController = TextEditingController();

  double openingCash = 0;
  double openingPhonePe = 0;

  double get cashIncome =>
      double.tryParse(cashIncomeController.text) ?? 0;

  double get phonePeIncome =>
      double.tryParse(phonePeIncomeController.text) ?? 0;

  double get cashExpense =>
      double.tryParse(cashExpenseController.text) ?? 0;

  double get phonePeExpense =>
      double.tryParse(phonePeExpenseController.text) ?? 0;

  double get closingCash =>
      openingCash + cashIncome - cashExpense;

  double get closingPhonePe =>
      openingPhonePe + phonePeIncome - phonePeExpense;

  final List<Map<String, dynamic>> history = [];

  void saveDailyAccount() {
    if (shopOpenerController.text.trim().isEmpty ||
        entryPersonController.text.trim().isEmpty) {
      showMessage('दोनों नाम भरना जरूरी है।');
      return;
    }

    if (cashIncome < 0 ||
        phonePeIncome < 0 ||
        cashExpense < 0 ||
        phonePeExpense < 0) {
      showMessage('रकम गलत है।');
      return;
    }

    if (closingCash < 0 || closingPhonePe < 0) {
      showMessage('Closing Balance शून्य से कम नहीं हो सकता।');
      return;
    }

    final now = DateTime.now();

    setState(() {
      history.insert(0, {
        'date': now,
        'opener': shopOpenerController.text.trim(),
        'entryPerson': entryPersonController.text.trim(),
        'openingCash': openingCash,
        'openingPhonePe': openingPhonePe,
        'cashIncome': cashIncome,
        'phonePeIncome': phonePeIncome,
        'cashExpense': cashExpense,
        'phonePeExpense': phonePeExpense,
        'closingCash': closingCash,
        'closingPhonePe': closingPhonePe,
      });

      openingCash = closingCash;
      openingPhonePe = closingPhonePe;

      cashIncomeController.clear();
      phonePeIncomeController.clear();
      cashExpenseController.clear();
      phonePeExpenseController.clear();
      shopOpenerController.clear();
      entryPersonController.clear();
    });

    showMessage('आज का हिसाब Demo में सेव हुआ।');
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget moneyField(
    String label,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: label,
          prefixText: '₹ ',
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget balanceCard(String title, double amount) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: Text(
          '₹${amount.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    shopOpenerController.dispose();
    entryPersonController.dispose();
    cashIncomeController.dispose();
    phonePeIncomeController.dispose();
    cashExpenseController.dispose();
    phonePeExpenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Daily Cash / PhonePe हिसाब'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'आज की जानकारी',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: shopOpenerController,
              decoration: const InputDecoration(
                labelText: 'दुकान खोलने वाले का नाम',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: entryPersonController,
              decoration: const InputDecoration(
                labelText: 'हिसाब दर्ज करने वाले का नाम',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Opening Balance',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            balanceCard('Opening Cash', openingCash),
            balanceCard('Opening PhonePe', openingPhonePe),

            const SizedBox(height: 16),
            const Text(
              'आज की कमाई (Owner खुद लिखेगा)',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            moneyField('Cash से कमाई', cashIncomeController),
            moneyField('PhonePe से कमाई', phonePeIncomeController),

            const SizedBox(height: 8),
            const Text(
              'आज का खर्च (Owner खुद लिखेगा)',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            moneyField('Cash से खर्च', cashExpenseController),
            moneyField('PhonePe से खर्च', phonePeExpenseController),

            const SizedBox(height: 16),
            const Text(
              'आज का Closing Balance',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            balanceCard('Closing Cash', closingCash),
            balanceCard('Closing PhonePe', closingPhonePe),
            balanceCard(
              'कुल Closing Balance',
              closingCash + closingPhonePe,
            ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: saveDailyAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'SAVE TODAY ACCOUNT',
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ),

            const SizedBox(height: 25),
            const Text(
              'Daily हिसाब History',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            if (history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(15),
                child: Text('अभी कोई हिसाब सेव नहीं हुआ।'),
              ),

            ...history.map((entry) {
              final date = entry['date'] as DateTime;

              return Card(
                child: ExpansionTile(
                  title: Text(
                    '${date.day}-${date.month}-${date.year}',
                  ),
                  subtitle: Text(
                    'दुकान खोली: ${entry['opener']} | '
                    'हिसाब दर्ज: ${entry['entryPerson']}',
                  ),
                  children: [
                    ListTile(
                      title: const Text('Opening Cash'),
                      trailing: Text('₹${entry['openingCash']}'),
                    ),
                    ListTile(
                      title: const Text('Opening PhonePe'),
                      trailing: Text('₹${entry['openingPhonePe']}'),
                    ),
                    ListTile(
                      title: const Text('Cash कमाई'),
                      trailing: Text('₹${entry['cashIncome']}'),
                    ),
                    ListTile(
                      title: const Text('PhonePe कमाई'),
                      trailing: Text('₹${entry['phonePeIncome']}'),
                    ),
                    ListTile(
                      title: const Text('Cash खर्च'),
                      trailing: Text('₹${entry['cashExpense']}'),
                    ),
                    ListTile(
                      title: const Text('PhonePe खर्च'),
                      trailing: Text('₹${entry['phonePeExpense']}'),
                    ),
                    ListTile(
                      title: const Text('Closing Cash'),
                      trailing: Text('₹${entry['closingCash']}'),
                    ),
                    ListTile(
                      title: const Text('Closing PhonePe'),
                      trailing: Text('₹${entry['closingPhonePe']}'),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    ),
  }
}
