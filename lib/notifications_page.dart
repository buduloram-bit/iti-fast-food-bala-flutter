import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomerNotificationsPage extends StatelessWidget {
  const CustomerNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(appBar: AppBar(title: const Text('Notifications')),
        body: const Center(child: Text('पहले Login करें।')));
    }
    final query = FirebaseFirestore.instance.collection('notifications')
        .where('recipientId', whereIn: [user.uid, 'all']);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Notifications लोड नहीं हुईं।'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final at = a.data()['createdAt'];
              final bt = b.data()['createdAt'];
              final ad = at is Timestamp ? at.toDate() : DateTime(2000);
              final bd = bt is Timestamp ? bt.toDate() : DateTime(2000);
              return bd.compareTo(ad);
            });
          if (docs.isEmpty) return const Center(child: Text('अभी कोई Notification नहीं है।'));
          return ListView.builder(
            padding: const EdgeInsets.all(12), itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index]; final data = doc.data();
              final read = data['read'] == true;
              return Card(child: ListTile(
                leading: Icon(read ? Icons.notifications_none : Icons.notifications_active,
                    color: read ? Colors.grey : Colors.deepOrange),
                title: Text((data['title'] ?? 'ITI FAST FOOD BALA').toString(),
                    style: TextStyle(fontWeight: read ? FontWeight.normal : FontWeight.bold)),
                subtitle: Text((data['message'] ?? '').toString()),
                trailing: read ? const Icon(Icons.done, color: Colors.green) : const Text('NEW'),
                onTap: read ? null : () => doc.reference.update({
                  'read': true, 'readAt': FieldValue.serverTimestamp(),
                }),
              ));
            },
          );
        },
      ),
    );
  }
}

class OwnerNotificationsPage extends StatefulWidget {
  const OwnerNotificationsPage({super.key});
  @override
  State<OwnerNotificationsPage> createState() => _OwnerNotificationsPageState();
}

class _OwnerNotificationsPageState extends State<OwnerNotificationsPage> {
  final title = TextEditingController();
  final message = TextEditingController();
  final recipient = TextEditingController();
  bool sending = false;

  Future<void> send() async {
    final t = title.text.trim(); final m = message.text.trim();
    if (t.isEmpty || m.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title और Message भरें।')));
      return;
    }
    setState(() => sending = true);
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'title': t, 'message': m,
        'recipientId': recipient.text.trim().isEmpty ? 'all' : recipient.text.trim(),
        'createdAt': FieldValue.serverTimestamp(), 'read': false,
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
      });
      title.clear(); message.clear(); recipient.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification भेज दी गई।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('भेज नहीं पाए: $e')));
    } finally { if (mounted) setState(() => sending = false); }
  }

  @override
  void dispose() { title.dispose(); message.dispose(); recipient.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notification Center')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('सभी ग्राहकों को भेजने के लिए Customer UID खाली छोड़ें। किसी एक ग्राहक को भेजने के लिए उसका UID लिखें।'),
      const SizedBox(height: 12),
      TextField(controller: title, decoration: const InputDecoration(labelText: 'Notification Title', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: message, maxLines: 4, decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: recipient, decoration: const InputDecoration(labelText: 'Customer UID (optional)', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: sending ? null : send,
        icon: const Icon(Icons.send), label: Text(sending ? 'Sending...' : 'Send Notification')),
      const Divider(height: 30),
      const Text('हाल की Notifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('notifications').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
          final docs = snapshot.data!.docs.toList()
            ..sort((a,b) { final x=a.data()['createdAt']; final y=b.data()['createdAt'];
              return (y is Timestamp ? y.millisecondsSinceEpoch : 0).compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0); });
          return Column(children: docs.take(30).map((d) => ListTile(
            title: Text((d.data()['title'] ?? '').toString()),
            subtitle: Text('${d.data()['recipientId'] == 'all' ? 'सभी ग्राहक' : d.data()['recipientId']} • ${(d.data()['message'] ?? '').toString()}'),
          )).toList());
        },
      ),
    ]),
  );
}
