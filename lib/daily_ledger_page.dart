
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DailyLedgerPage extends StatefulWidget {
  const DailyLedgerPage({super.key});

  @override
  State<DailyLedgerPage> createState() => _DailyLedgerPageState();
}

class _DailyLedgerPageState extends State<DailyLedgerPage> {
  final openerController = TextEditingController();
  final entryPersonController = TextEditingController();

  final openingBalanceController = TextEditingController();
  final cashIncomeController = TextEditingController();
  final phonePeIncomeController = TextEditingController();
  final cashExpenseController = TextEditingController();
  final phonePeExpenseController = TextEditingController();

  bool saving = false;

  double number(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  double get totalIncome =>
      number(cashIncomeController) + number(phonePeIncomeController);

  double get totalExpense =>
      number(cashExpenseController) + number(phonePeExpenseController);

  double get closingBalance =>
      number(openingBalanceController) + totalIncome - totalExpense;

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> saveLedger() async {
    if (saving) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('पहले Owner Login करें।');
      return;
    }

    if (user.uid != 'ew8DK3B6dEhvwZXnkDTKrroducx1') {
      showMessage('यह सुविधा केवल Owner के लिए है।');
      return;
    }

    final opener = openerController.text.trim();
    final entryPerson = entryPersonController.text.trim();

    if (opener.isEmpty || entryPerson.isEmpty) {
      showMessage('दुकान खोलने वाले और हिसाब लिखने वाले का नाम भरें।');
      return;
    }

    final controllers = [
      openingBalanceController,
      cashIncomeController,
      phonePeIncomeController,
      cashExpenseController,
      phonePeExpenseController,
    ];

    for (final controller in controllers) {
      final value = double.tryParse(controller.text.trim());

      if (value == null || value < 0) {
        showMessage('सभी रकम सही और शून्य से अधिक या बराबर भरें।');
        return;
      }
    }

    setState(() => saving = true);

    try {
      final now = DateTime.now();

      final dateKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final docId = '${dateKey}_${user.uid}';

      await FirebaseFirestore.instance
          .collection('daily_ledger')
          .doc(docId)
          .set({
        'date': dateKey,
        'openerName': opener,
        'entryPersonName': entryPerson,
        'openingBalance': number(openingBalanceController),
        'cashIncome': number(cashIncomeController),
        'phonePeIncome': number(phonePeIncomeController),
        'cashExpense': number(cashExpenseController),
        'phonePeExpense': number(phonePeExpenseController),
        'totalIncome': totalIncome,
        'totalExpense': totalExpense,
        'closingBalance': closingBalance,
        'createdBy': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      showMessage('आज का हिसाब Firestore में सेव हो गया।');
    } catch (e) {
      showMessage('हिसाब सेव नहीं हुआ: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  String money(dynamic value) {
    final amount = value is num ? value.toDouble() : 0.0;
    return '₹${amount.toStringAsFixed(2)}';
  }

  String dateText(dynamic value) {
    if (value is String) return value;

    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }

    return 'Date unavailable';
  }

  Widget amountField(
    String label,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          prefixText: '₹ ',
        ),
        onChanged: (_) {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget summaryRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    openerController.dispose();
    entryPersonController.dispose();
    openingBalanceController.dispose();
    cashIncomeController.dispose();
    phonePeIncomeController.dispose();
    cashExpenseController.dispose();
    phonePeExpenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null ||
        user.uid != 'ew8DK3B6dEhvwZXnkDTKrroducx1') {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Daily Ledger'),
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('यह पेज केवल Owner के लिए है।'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Cash / PhonePe Ledger'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'आज का हिसाब',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: openerController,
              decoration: const InputDecoration(
                labelText: 'दुकान किसने खोली?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: entryPersonController,
              decoration: const InputDecoration(
                labelText: 'हिसाब किसने लिखा?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Opening Balance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            amountField('शुरुआती Balance', openingBalanceController),

            const Text(
              'Income / आमदनी',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            amountField('Cash Income', cashIncomeController),
            amountField('PhonePe Income', phonePeIncomeController),

            const Text(
              'Expense / खर्च',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            amountField('Cash Expense', cashExpenseController),
            amountField('PhonePe Expense', phonePeExpenseController),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    summaryRow('Total Income', totalIncome),
                    summaryRow('Total Expense', totalExpense),
                    const Divider(),
                    summaryRow('Closing Balance', closingBalance),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: saving ? null : saveLedger,
                icon: const Icon(Icons.save),
                label: Text(
                  saving ? 'Saving...' : 'Save Today Ledger',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Daily Ledger History',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('daily_ledger')
                  .where('createdBy', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('History लोड नहीं हो सकी।'),
                  );
                }

                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final records = snapshot.data?.docs ?? [];

                records.sort((a, b) {
                  final aDate = a.data()['date']?.toString() ?? '';
                  final bDate = b.data()['date']?.toString() ?? '';
                  return bDate.compareTo(aDate);
                });

                if (records.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('अभी कोई हिसाब सेव नहीं है।'),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final data = records[index].data();

                    return Card(
                      child: ExpansionTile(
                        title: Text(
                          dateText(data['date']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          'दुकान खोली: ${data['openerName'] ?? ''}\n'
                          'हिसाब लिखा: ${data['entryPersonName'] ?? ''}',
                        ),
                        childrenPadding: const EdgeInsets.all(14),
                        children: [
                          summaryRow(
                            'Opening Balance',
                            (data['openingBalance'] as num? ?? 0).toDouble(),
                          ),
                          summaryRow(
                            'Cash Income',
                            (data['cashIncome'] as num? ?? 0).toDouble(),
                          ),
                          summaryRow(
                            'PhonePe Income',
                            (data['phonePeIncome'] as num? ?? 0).toDouble(),
                          ),
                          summaryRow(
                            'Cash Expense',
                            (data['cashExpense'] as num? ?? 0).toDouble(),
                          ),
                          summaryRow(
                            'PhonePe Expense',
                            (data['phonePeExpense'] as num? ?? 0).toDouble(),
                          ),
                          const Divider(),
                          Text(
                            'Total Income: ${money(data['totalIncome'])}',
                          ),
                          Text(
                            'Total Expense: ${money(data['totalExpense'])}',
                          ),
                          Text(
                            'Closing Balance: ${money(data['closingBalance'])}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
