import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});
  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  static const ownerUid = 'ew8DK3B6dEhvwZXnkDTKrroducx1';
  static const collections = [
    'users', 'menu_items', 'shop_config', 'counters', 'orders',
    'subscription_requests', 'subscriptions', 'daily_ledger',
    'offline_bills', 'udhaar_entries', 'udhaar_payments', 'inventory', 'staff_opening_logs',
    'customer_feedback', 'monthly_rankings', 'notifications', 'staff_attendance',
  ];
  final controller = TextEditingController();
  bool busy = false;
  String status = 'Backup में ग्राहक और दुकान का निजी डेटा शामिल हो सकता है। इसे सुरक्षित रखें।';

  dynamic encodeValue(dynamic value) {
    if (value is Timestamp) return {'__timestampMillis': value.millisecondsSinceEpoch};
    if (value is Map) return value.map((k, v) => MapEntry(k.toString(), encodeValue(v)));
    if (value is List) return value.map(encodeValue).toList();
    return value;
  }

  dynamic decodeValue(dynamic value) {
    if (value is Map) {
      if (value.length == 1 && value['__timestampMillis'] is num) {
        return Timestamp.fromMillisecondsSinceEpoch((value['__timestampMillis'] as num).toInt());
      }
      return value.map((k, v) => MapEntry(k.toString(), decodeValue(v)));
    }
    if (value is List) return value.map(decodeValue).toList();
    return value;
  }

  Future<void> createBackup() async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) return;
    setState(() { busy = true; status = 'Backup बनाया जा रहा है...'; });
    try {
      final output = <String, dynamic>{
        'schemaVersion': 1,
        'project': 'iti-fast-food-bala-9e52c',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'collections': <String, dynamic>{},
      };
      for (final name in collections) {
        final snapshot = await FirebaseFirestore.instance.collection(name).get();
        output['collections'][name] = snapshot.docs.map((d) => {
          'id': d.id, 'data': encodeValue(d.data()),
        }).toList();
      }
      final jsonText = const JsonEncoder.withIndent('  ').convert(output);
      controller.text = jsonText;
      await Clipboard.setData(ClipboardData(text: jsonText));
      status = 'Backup तैयार है और Clipboard में Copy हो गया। इसे फोन/कंप्यूटर में सुरक्षित .json फाइल के रूप में रखें।';
    } catch (e) { status = 'Backup असफल: $e'; }
    if (mounted) setState(() => busy = false);
  }

  Future<void> restoreBackup() async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) return;
    final confirm = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Restore की पुष्टि'),
      content: const Text('Restore मौजूदा दस्तावेज़ों को Backup के डेटा से Merge करेगा। गलत Backup से डेटा बदल सकता है। क्या जारी रखें?'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Restore'))],
    ));
    if (confirm != true) return;
    setState(() { busy = true; status = 'Restore चल रहा है...'; });
    try {
      final parsed = jsonDecode(controller.text) as Map<String, dynamic>;
      if (parsed['schemaVersion'] != 1 || parsed['project'] != 'iti-fast-food-bala-9e52c' || parsed['collections'] is! Map) {
        throw const FormatException('Backup format सही नहीं है।');
      }
      final source = Map<String, dynamic>.from(parsed['collections'] as Map);
      final db = FirebaseFirestore.instance;
      for (final entry in source.entries) {
        if (!collections.contains(entry.key) || entry.value is! List) continue;
        final rows = entry.value as List;
        for (var start = 0; start < rows.length; start += 400) {
          final batch = db.batch();
          for (final raw in rows.skip(start).take(400)) {
            final row = Map<String, dynamic>.from(raw as Map);
            final id = row['id']; final data = row['data'];
            if (id is! String || data is! Map) continue;
            batch.set(db.collection(entry.key).doc(id),
              Map<String, dynamic>.from(decodeValue(data) as Map), SetOptions(merge: true));
          }
          await batch.commit();
        }
      }
      status = 'Restore पूरा हुआ। डेटा Merge किया गया; पुराने अतिरिक्त दस्तावेज़ Delete नहीं किए गए।';
    } catch (e) { status = 'Restore असफल: $e'; }
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      return Scaffold(appBar: AppBar(title: const Text('Backup & Restore')),
        body: const Center(child: Text('केवल Owner उपयोग कर सकते हैं।')));
    }
    return Scaffold(appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(status), const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : createBackup,
          icon: const Icon(Icons.backup), label: const Text('Create Full Firestore Backup')),
        const SizedBox(height: 16),
        const Text('Restore के लिए Backup JSON यहाँ Paste करें:'),
        const SizedBox(height: 8),
        TextField(controller: controller, minLines: 8, maxLines: 18,
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Backup JSON यहाँ Paste करें')),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: busy ? null : () => Clipboard.setData(ClipboardData(text: controller.text)),
          icon: const Icon(Icons.copy), label: const Text('Copy JSON')),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(onPressed: busy ? null : restoreBackup,
          icon: const Icon(Icons.restore), label: const Text('Restore Backup')),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        const SizedBox(height: 12),
        const Text('ध्यान दें: Restore केवल मौजूद documents को Merge करता है। पहले नया Backup बनाएँ। बड़े Firestore डेटा पर पढ़ने/लिखने की लागत लग सकती है।', style: TextStyle(color: Colors.red)),
      ]));
  }
}
