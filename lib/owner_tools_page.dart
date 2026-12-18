import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:pos_universal_printer/blue_thermal_compat.dart' as bt;

final _db = FirebaseFirestore.instance;
bool printerReady = false;
final bt.BlueThermalCompatPrinter _receiptPrinter = bt.BlueThermalCompatPrinter();
Future<void> printOrderReceipt(Map<String, dynamic> data) async {
  if (!printerReady) return;
  try {
    final p = _receiptPrinter;
    await p.printNewLine();
    await p.printCustom('ITI FAST FOOD BALA', bt.Size.large, bt.Align.center, bold: true);
    await p.printCustom((data['orderNumber'] ?? 'ORDER').toString(), bt.Size.medium, bt.Align.center);
    await p.printCustom((data['customerName'] ?? 'Customer').toString(), bt.Size.small, bt.Align.left);
    final raw = data['items'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          await p.printCustom('${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}', bt.Size.small, bt.Align.left);
        }
      }
    }
    await p.printCustom('Subtotal: Rs. ${data['foodSubtotal'] ?? 0}', bt.Size.small, bt.Align.left);
    await p.printCustom('Discount: Rs. ${data['membershipDiscount'] ?? 0}', bt.Size.small, bt.Align.left);
    await p.printCustom('Delivery: Rs. ${data['deliveryCharge'] ?? 0}', bt.Size.small, bt.Align.left);
    await p.printCustom('TOTAL: Rs. ${data['grandTotal'] ?? data['totalPrice'] ?? 0}', bt.Size.medium, bt.Align.right, bold: true);
    await p.printCustom('Payment: ${data['paymentMethod'] ?? '-'}', bt.Size.small, bt.Align.left);
    await p.printNewLine();
    await p.paperCut();
  } catch (e) {
    debugPrint('Thermal receipt print failed: $e');
  }
}

class OwnerToolsPage extends StatelessWidget {
  const OwnerToolsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Owner Business Tools')),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      _tile(context, Icons.receipt_long, 'Offline / Voice Billing', 'Manual bill, voice dictation and receipt print', const OfflineBillingPage()),
      _tile(context, Icons.account_balance_wallet, 'Udhaar Ledger', 'Customer credit, received payment and balance', const UdhaarPage()),
      _tile(context, Icons.inventory, 'Stock Management', 'Purchase, stock quantity and low-stock status', const StockPage()),
      _tile(context, Icons.analytics, 'Sales Reports', 'Daily and monthly order totals', const SalesReportsPage()),
      _tile(context, Icons.emoji_events, 'Monthly Customer Ranking', 'Eligible verified online order totals', const RankingAdminPage()),
      _tile(context, Icons.badge, 'Staff / Shop Opening Register', 'Who opened the shop and entered accounts', const StaffRegisterPage()),
      _tile(context, Icons.fact_check, 'Staff Attendance', 'Daily staff check-in and check-out register', const StaffAttendancePage()),
      _tile(context, Icons.bluetooth, 'Bluetooth Printer', 'Pair/connect MPrinter MPT-II and print test', const PrinterPage()),
      _tile(context, Icons.feedback, 'Customer Feedback', 'Read customer feedback and ratings', const FeedbackAdminPage()),
    ]),
  );
  Widget _tile(BuildContext c, IconData i, String t, String s, Widget p) => Card(child: ListTile(leading: Icon(i, color: Colors.deepOrange, size: 30), title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text(s), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => p))));
}

class OfflineBillingPage extends StatefulWidget { const OfflineBillingPage({super.key}); @override State<OfflineBillingPage> createState()=>_OfflineBillingPageState(); }
class _OfflineBillingPageState extends State<OfflineBillingPage> {
  final name=TextEditingController(); final phone=TextEditingController(); final note=TextEditingController(); final amount=TextEditingController(); final items=TextEditingController();
  final speech=stt.SpeechToText(); bool listening=false; String method='Cash';
  Future<void> listen() async { final ok=await speech.initialize(); if(!ok){_msg('इस फोन में Speech Recognition उपलब्ध नहीं है');return;} setState(()=>listening=true); speech.listen(localeId:'hi_IN', onResult:(r){setState(()=>items.text=r.recognizedWords);}); }
  Future<void> save() async { final v=int.tryParse(amount.text.trim()); if(name.text.trim().isEmpty||items.text.trim().isEmpty||v==null||v<=0){_msg('ग्राहक, आइटम और सही कुल राशि भरें');return;} final uid=FirebaseAuth.instance.currentUser?.uid; await _db.collection('offline_bills').add({'customerName':name.text.trim(),'mobile':phone.text.trim(),'itemsText':items.text.trim(),'total':v,'paymentMethod':method,'note':note.text.trim(),'createdBy':uid,'createdAt':FieldValue.serverTimestamp(),'billType':'OFFLINE'}); if(method=='Udhaar'){await _db.collection('udhaar_entries').add({'customerName':name.text.trim(),'mobile':phone.text.trim(),'totalAmount':v,'paidAmount':0,'balance':v,'source':'offline_bill','createdAt':FieldValue.serverTimestamp(),'createdBy':uid});} if(printerReady){final p=_receiptPrinter;await p.printNewLine();await p.printCustom('ITI FAST FOOD BALA',bt.Size.large,bt.Align.center,bold:true);await p.printCustom('OFFLINE BILL',bt.Size.medium,bt.Align.center);await p.printCustom(name.text.trim(),bt.Size.small,bt.Align.left);await p.printCustom(items.text.trim(),bt.Size.small,bt.Align.left);await p.printCustom('TOTAL: Rs. $v',bt.Size.medium,bt.Align.right,bold:true);await p.printCustom('Payment: $method',bt.Size.small,bt.Align.left);await p.printNewLine();await p.paperCut();} _msg(printerReady?'Bill सेव और प्रिंट हो गया':'Bill सेव हो गया; Printer connect नहीं है'); }
  void _msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Offline / Voice Billing')),body:ListView(padding:const EdgeInsets.all(16),children:[_field(name,'Customer Name'),_field(phone,'Mobile Number',type:TextInputType.phone),TextField(controller:items,maxLines:4,decoration:const InputDecoration(labelText:'Items / Quantity / Details',border:OutlineInputBorder())),const SizedBox(height:8),OutlinedButton.icon(onPressed:listening?()=>speech.stop():listen,icon:Icon(listening?Icons.mic_off:Icons.mic),label:Text(listening?'Stop Voice':'बोलकर Items लिखें')), _field(amount,'Final Bill Amount',type:TextInputType.number),DropdownButtonFormField<String>(value:method,items:['Cash','UPI','Udhaar'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setState(()=>method=v??'Cash'),decoration:const InputDecoration(labelText:'Payment Method')), _field(note,'Note (optional)'),const SizedBox(height:12),FilledButton(onPressed:save,child:const Text('Save Offline Bill')),const SizedBox(height:12),const Text('Printer पहले connect होगा तो बिल Save होते ही 58mm receipt अपने आप print होगी।') ]));
}

class UdhaarPage extends StatefulWidget { const UdhaarPage({super.key}); @override State<UdhaarPage> createState()=>_UdhaarPageState(); }
class _UdhaarPageState extends State<UdhaarPage>{ final name=TextEditingController(),phone=TextEditingController(),amount=TextEditingController(),paid=TextEditingController();
 Future<void> add()async{final a=int.tryParse(amount.text)??0,p=int.tryParse(paid.text)??0;if(name.text.trim().isEmpty||a<=0||p<0||p>a){_msg('सही नाम और राशि भरें');return;}await _db.collection('udhaar_entries').add({'customerName':name.text.trim(),'mobile':phone.text.trim(),'totalAmount':a,'paidAmount':p,'balance':a-p,'createdAt':FieldValue.serverTimestamp(),'createdBy':FirebaseAuth.instance.currentUser?.uid});name.clear();phone.clear();amount.clear();paid.clear();_msg('Udhaar Entry सेव हुई');}
 Future<void> receive(DocumentSnapshot<Map<String,dynamic>> d)async{final c=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(x)=>AlertDialog(title:const Text('Payment Received'),content:TextField(controller:c,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Received amount')),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Save'))]));if(ok==true){final n=int.tryParse(c.text)??0;final data=d.data()!;final bal=(data['balance'] as num?)?.toInt()??0;if(n>0&&n<=bal){final batch=_db.batch();batch.update(d.reference,{'paidAmount':(data['paidAmount'] as num? ?? 0)+n,'balance':bal-n,'lastPaymentAt':FieldValue.serverTimestamp()});final paymentRef=_db.collection('udhaar_payments').doc();batch.set(paymentRef,{'udhaarId':d.id,'customerName':data['customerName']??'','mobile':data['mobile']??'','amount':n,'createdAt':FieldValue.serverTimestamp(),'createdBy':FirebaseAuth.instance.currentUser?.uid});await batch.commit();}}}
 void _msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Udhaar Ledger')),body:Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(children:[_field(name,'Customer Name'),_field(phone,'Mobile',type:TextInputType.phone),Row(children:[Expanded(child:_field(amount,'Total Udhaar',type:TextInputType.number)),const SizedBox(width:8),Expanded(child:_field(paid,'Already Paid',type:TextInputType.number))]),FilledButton(onPressed:add,child:const Text('Add Udhaar'))])),Expanded(child:StreamBuilder(stream:_db.collection('udhaar_entries').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());return ListView(children:s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['customerName']} • ₹${x['balance']} बाकी'),subtitle:Text('${x['mobile']??''} | कुल ₹${x['totalAmount']} | जमा ₹${x['paidAmount']}'),trailing:Wrap(spacing:4,children:[TextButton(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>UdhaarHistoryPage(udhaarId:d.id,customerName:(x['customerName']??'').toString()))),child:const Text('History')),TextButton(onPressed:()=>receive(d),child:const Text('जमा करें'))])));}).toList());}))]));
}

class UdhaarHistoryPage extends StatelessWidget {
  final String udhaarId;
  final String customerName;
  const UdhaarHistoryPage({super.key, required this.udhaarId, required this.customerName});
  @override
  Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: Text('$customerName - Payment History')),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: _db.collection('udhaar_payments').where('udhaarId', isEqualTo: udhaarId).snapshots(),
      builder: (c,s) {
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final rows=s.data!.docs.toList()..sort((a,b) {
          final x=a.data()['createdAt']; final y=b.data()['createdAt'];
          return (y is Timestamp ? y.millisecondsSinceEpoch : 0).compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
        });
        if(rows.isEmpty)return const Center(child:Text('अभी कोई Payment Entry नहीं है।'));
        return ListView(children:rows.map((d)=>ListTile(
          leading:const Icon(Icons.payments), title:Text('₹${d.data()['amount']??0} जमा'),
          subtitle:Text('Customer: ${d.data()['customerName']??customerName}'),
        )).toList());
      }),
  );
}

class StockPage extends StatefulWidget { const StockPage({super.key}); @override State<StockPage> createState()=>_StockPageState(); }
class _StockPageState extends State<StockPage>{final n=TextEditingController(),q=TextEditingController(),unit=TextEditingController(text:'pcs');Future<void> add()async{final qty=double.tryParse(q.text)??-1;if(n.text.trim().isEmpty||qty<0)return;await _db.collection('inventory').add({'name':n.text.trim(),'quantity':qty,'unit':unit.text.trim(),'updatedAt':FieldValue.serverTimestamp()});n.clear();q.clear();}Future<void> change(DocumentSnapshot<Map<String,dynamic>> d,double delta)async{final x=d.data()!;final old=(x['quantity'] as num?)?.toDouble()??0;await d.reference.update({'quantity':(old+delta).clamp(0,double.infinity),'updatedAt':FieldValue.serverTimestamp()});}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Stock Management')),body:Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(children:[_field(n,'सामान का नाम'),Row(children:[Expanded(child:_field(q,'मात्रा',type:TextInputType.number)),const SizedBox(width:8),Expanded(child:_field(unit,'Unit (kg/pcs/litre)'))]),FilledButton(onPressed:add,child:const Text('Add / Stock In'))])),Expanded(child:StreamBuilder(stream:_db.collection('inventory').orderBy('name').snapshots(),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());return ListView(children:s.data!.docs.map((d){final x=d.data();final low=((x['quantity'] as num?)?.toDouble()??0)<=5;return Card(child:ListTile(title:Text(x['name']??''),subtitle:Text('मात्रा: ${x['quantity']} ${x['unit']}'),leading:Icon(Icons.inventory,color:low?Colors.red:Colors.green),trailing:Wrap(children:[IconButton(onPressed:()=>change(d,-1),icon:const Icon(Icons.remove_circle_outline)),IconButton(onPressed:()=>change(d,1),icon:const Icon(Icons.add_circle_outline))])));}).toList());}))]));
}

class SalesReportsPage extends StatelessWidget {
  const SalesReportsPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Sales Reports')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db.collection('orders').snapshots(),
      builder: (c, online) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db.collection('offline_bills').snapshots(),
        builder: (c, offline) {
          if (!online.hasData || !offline.hasData) return const Center(child: CircularProgressIndicator());
          final now = DateTime.now();
          bool isToday(dynamic value) => value is Timestamp && value.toDate().year == now.year && value.toDate().month == now.month && value.toDate().day == now.day;
          bool isThisMonth(dynamic value) => value is Timestamp && value.toDate().year == now.year && value.toDate().month == now.month;
          int onlineSales = 0, completed = 0, onlineCount = 0, onlineToday = 0, onlineMonth = 0;
          for (final d in online.data!.docs) {
            final x = d.data();
            if (x['paymentStatus'] == 'VERIFIED' || x['paymentStatus'] == 'PAID') {
              final amount = x['grandTotal'] ?? x['totalPrice'] ?? 0;
              if (amount is num) {
                onlineSales += amount.toInt(); onlineCount++;
                if (isToday(x['createdAt'])) onlineToday += amount.toInt();
                if (isThisMonth(x['createdAt'])) onlineMonth += amount.toInt();
              }
            }
            if (x['status'] == 'COMPLETED') completed++;
          }
          int offlineSales = 0, offlineToday = 0, offlineMonth = 0;
          for (final d in offline.data!.docs) {
            final x = d.data(); final amount = x['total'];
            if (amount is num) {
              offlineSales += amount.toInt();
              if (isToday(x['createdAt'])) offlineToday += amount.toInt();
              if (isThisMonth(x['createdAt'])) offlineMonth += amount.toInt();
            }
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            _stat('आज की Recorded Sales', '₹${onlineToday + offlineToday}'),
            _stat('इस महीने की Recorded Sales', '₹${onlineMonth + offlineMonth}'),
            _stat('Verified Online Sales (All Time)', '₹$onlineSales'),
            _stat('Offline / Manual Bills (All Time)', '₹$offlineSales'),
            _stat('Combined Recorded Sales (All Time)', '₹${onlineSales + offlineSales}'),
            _stat('Verified Online Orders', '$onlineCount'),
            _stat('Completed Online Orders', '$completed'),
            const Text('यह रिपोर्ट Firestore में दर्ज Verified Online Orders और Offline Bills पर आधारित है। Udhaar की वसूली को नई बिक्री नहीं माना गया है।'),
          ]);
        },
      ),
    ),
  );
}

class RankingAdminPage extends StatefulWidget { const RankingAdminPage({super.key}); @override State<RankingAdminPage> createState()=>_RankingAdminPageState(); }
class _RankingAdminPageState extends State<RankingAdminPage>{
  bool saving=false; String get month=>'${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}';
  Future<void> publish() async {setState(()=>saving=true);try{final snap=await _db.collection('orders').where('paymentStatus',whereIn:['VERIFIED','PAID']).get();final m=<String,Map<String,dynamic>>{};for(final d in snap.docs){final x=d.data();final method=(x['paymentMethod']??'').toString().toLowerCase();if(!method.contains('upi')&&!method.contains('online'))continue;final t=x['createdAt'];if(t is! Timestamp)continue;final date=t.toDate();final key='${date.year}-${date.month.toString().padLeft(2,'0')}';if(key!=month)continue;final uid=x['customerId']?.toString()??'';if(uid.isEmpty)continue;m.putIfAbsent(uid,()=>{'customerId':uid,'name':x['customerName']??'Customer','total':0});m[uid]!['total']=(m[uid]!['total'] as int)+((x['grandTotal'] as num? ?? 0).toInt());}final rows=m.values.toList()..sort((a,b)=>(b['total'] as int).compareTo(a['total'] as int));await _db.collection('monthly_rankings').doc(month).set({'month':month,'publishedAt':FieldValue.serverTimestamp(),'customers':rows.asMap().entries.map((e)=>{...e.value,'rank':e.key+1,'rewardLabel':e.key==0?'3 Food Items Free':(e.key==1||e.key==2?'Single Egg Pouch':'No Reward'),'rewardStatus':e.key<3?'PENDING':'NOT_ELIGIBLE'}).toList()});if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('इस महीने की Ranking Publish हो गई')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Ranking नहीं बनी: $e')));}finally{if(mounted)setState(()=>saving=false);}}
  Future<void> _markRewardGiven(Map<String,dynamic> target) async {final ref=_db.collection('monthly_rankings').doc(month);final snap=await ref.get();final rows=(snap.data()?['customers'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)).toList();for(final row in rows){if(row['customerId']==target['customerId']){row['rewardStatus']='GIVEN';row['rewardGivenAt']=Timestamp.now();}}await ref.update({'customers':rows});if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reward Given दर्ज हो गया।')));}
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Monthly Customer Ranking')),body:Column(children:[Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:saving?null:publish,icon:const Icon(Icons.publish),label:Text(saving?'Publishing...':'Current Month Ranking Calculate & Publish'))),Expanded(child:StreamBuilder(stream:_db.collection('monthly_rankings').doc(month).snapshots(),builder:(c,s){final rows=(s.data?.data()?['customers'] as List?)??[];if(rows.isEmpty)return const Center(child:Text('इस महीने की Ranking अभी Publish नहीं हुई।'));return ListView(children:rows.map((e){final x=Map<String,dynamic>.from(e as Map);final rank=(x['rank'] as num?)?.toInt()??99;final pending=x['rewardStatus']=='PENDING';return Card(child:ListTile(leading:CircleAvatar(child:Text('$rank')),title:Text('${x['name']}'),subtitle:Text('Customer ID: ${x['customerId']}\n${x['rewardLabel']??'No Reward'} • ${x['rewardStatus']??'-'}'),trailing:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('₹${x['total']}'),if(pending)TextButton(onPressed:()=>_markRewardGiven(x),child:const Text('Given'))])));}).toList());}))]));}
class StaffRegisterPage extends StatefulWidget { const StaffRegisterPage({super.key}); @override State<StaffRegisterPage> createState()=>_StaffRegisterPageState(); }
class _StaffRegisterPageState extends State<StaffRegisterPage>{final n=TextEditingController(),note=TextEditingController();Future<void> save()async{if(n.text.trim().isEmpty)return;await _db.collection('staff_opening_logs').add({'openedBy':n.text.trim(),'note':note.text.trim(),'dateKey':'${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}','createdAt':FieldValue.serverTimestamp(),'uid':FirebaseAuth.instance.currentUser?.uid});n.clear();note.clear();} @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Shop Opening Register')),body:Column(children:[Padding(padding:const EdgeInsets.all(12),child:Column(children:[_field(n,'दुकान किसने खोली?'),_field(note,'Note'),FilledButton(onPressed:save,child:const Text('Save Opening Entry'))])),Expanded(child:StreamBuilder(stream:_db.collection('staff_opening_logs').orderBy('createdAt',descending:true).snapshots(),builder:(c,s)=>!s.hasData?const Center(child:CircularProgressIndicator()):ListView(children:s.data!.docs.map((d)=>ListTile(title:Text(d['openedBy']??''),subtitle:Text(d['dateKey']??''))).toList()))) ]));}

class StaffAttendancePage extends StatefulWidget {
  const StaffAttendancePage({super.key});
  @override
  State<StaffAttendancePage> createState() => _StaffAttendancePageState();
}
class _StaffAttendancePageState extends State<StaffAttendancePage> {
  final name = TextEditingController();
  String action = 'CHECK_IN';
  Future<void> save() async {
    if (name.text.trim().isEmpty) { _msg('कर्मचारी का नाम भरें।'); return; }
    await _db.collection('staff_attendance').add({
      'staffName': name.text.trim(), 'action': action,
      'dateKey': '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}-${DateTime.now().day.toString().padLeft(2,'0')}',
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': FirebaseAuth.instance.currentUser?.uid,
    });
    name.clear(); _msg('Attendance दर्ज हो गई।');
  }
  void _msg(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  @override
  void dispose() { name.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: const Text('Staff Attendance')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: Column(children: [
        _field(name, 'कर्मचारी का नाम'),
        DropdownButtonFormField<String>(value: action, items: const [
          DropdownMenuItem(value: 'CHECK_IN', child: Text('Check In')),
          DropdownMenuItem(value: 'CHECK_OUT', child: Text('Check Out')),
        ], onChanged: (v) => setState(() => action = v ?? 'CHECK_IN')),
        const SizedBox(height: 8), FilledButton(onPressed: save, child: const Text('Save Attendance')),
      ])),
      Expanded(child: StreamBuilder(stream: _db.collection('staff_attendance').snapshots(), builder: (c,s) {
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final rows = s.data!.docs.toList()..sort((a,b) {
          final x=a.data()['createdAt']; final y=b.data()['createdAt'];
          return (y is Timestamp ? y.millisecondsSinceEpoch : 0).compareTo(x is Timestamp ? x.millisecondsSinceEpoch : 0);
        });
        return ListView(children: rows.map((d) => ListTile(
          leading: Icon(d.data()['action']=='CHECK_IN' ? Icons.login : Icons.logout),
          title: Text('${d.data()['staffName'] ?? ''}'),
          subtitle: Text('${d.data()['dateKey'] ?? ''} • ${d.data()['action'] ?? ''}'),
        )).toList());
      }))
    ]));
}

class PrinterPage extends StatefulWidget {
  const PrinterPage({super.key});
  @override
  State<PrinterPage> createState() => _PrinterPageState();
}

class _PrinterPageState extends State<PrinterPage> {
  final addressController = TextEditingController();
  bool connected = false;
  bool autoPrint = false;
  bool busy = false;
  String status = 'Printer disconnected';

  @override
  void initState() {
    super.initState();
    _loadAutoPrint();
  }

  @override
  void dispose() {
    addressController.dispose();
    super.dispose();
  }

  Future<void> _loadAutoPrint() async {
    try {
      final d = await _db.collection('shop_config').doc('settings').get();
      if (mounted) setState(() => autoPrint = d.data()?['autoPrintNewOrders'] == true);
    } catch (_) {}
  }

  Future<void> _setAutoPrint(bool value) async {
    try {
      await _db.collection('shop_config').doc('settings').set({
        'autoPrintNewOrders': value,
        'autoPrintEnabledAt': value ? FieldValue.serverTimestamp() : null,
      }, SetOptions(merge: true));
      if (mounted) setState(() => autoPrint = value);
    } catch (e) {
      if (mounted) setState(() => status = 'Auto Print setting save नहीं हुई: $e');
    }
  }

  Future<void> connect() async {
    final address = addressController.text.trim();
    if (address.isEmpty) {
      setState(() => status = 'Android Bluetooth Settings से Printer का MAC address भरें');
      return;
    }
    setState(() => busy = true);
    try {
      await _receiptPrinter.connectBluetooth(address);
      printerReady = true;
      if (mounted) setState(() { connected = true; status = 'Printer connected: $address'; });
    } catch (e) {
      printerReady = false;
      if (mounted) setState(() { connected = false; status = 'Connect failed: $e'; });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> test() async {
    if (!connected || !printerReady) {
      setState(() => status = 'पहले Printer connect करें');
      return;
    }
    try {
      await _receiptPrinter.printNewLine();
      await _receiptPrinter.printCustom('ITI FAST FOOD BALA', bt.Size.large, bt.Align.center, bold: true);
      await _receiptPrinter.printCustom('Printer Test Successful', bt.Size.small, bt.Align.center);
      await _receiptPrinter.printNewLine();
      await _receiptPrinter.paperCut();
      if (mounted) setState(() => status = 'Test receipt sent');
    } catch (e) {
      if (mounted) setState(() => status = 'Print failed: $e');
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Bluetooth Printer')),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(children: [
        Text(status),
        SwitchListTile(
          title: const Text('New Verified Orders Auto Print'),
          subtitle: const Text('केवल setting ON करने के बाद आने वाले और verified online orders print होंगे'),
          value: autoPrint,
          onChanged: _setAutoPrint,
        ),
        const SizedBox(height: 12),
        const Text('पहले Android Bluetooth Settings में MPrinter MPT-II pair करें। Paired devices में Printer का MAC address देखें और नीचे भरें।'),
        const SizedBox(height: 8),
        TextField(
          controller: addressController,
          decoration: const InputDecoration(
            labelText: 'Printer Bluetooth MAC Address',
            hintText: 'उदाहरण: 00:11:22:33:44:55',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : connect,
          child: Text(busy ? 'Connecting...' : 'Connect Printer'),
        ),
        OutlinedButton(onPressed: test, child: const Text('Print Test Receipt')),
      ]),
    ),
  );
}

class FeedbackAdminPage extends StatelessWidget { const FeedbackAdminPage({super.key}); @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Customer Feedback')),body:StreamBuilder(stream:_db.collection('customer_feedback').orderBy('createdAt',descending:true).snapshots(),builder:(c,s)=>!s.hasData?const Center(child:CircularProgressIndicator()):ListView(children:s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['customerName']??'Customer'} • ${x['rating']??'-'}★'),subtitle:Text(x['message']??'')));}).toList())));}

class CustomerExtrasPage extends StatefulWidget { const CustomerExtrasPage({super.key}); @override State<CustomerExtrasPage> createState()=>_CustomerExtrasPageState(); }
class _CustomerExtrasPageState extends State<CustomerExtrasPage>{final msg=TextEditingController();int rating=5;Future<void> submit()async{if(msg.text.trim().isEmpty)return;final u=FirebaseAuth.instance.currentUser!;await _db.collection('customer_feedback').add({'customerId':u.uid,'customerName':u.displayName??u.email??'Customer','rating':rating,'message':msg.text.trim(),'createdAt':FieldValue.serverTimestamp()});if(mounted){msg.clear();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Feedback भेज दिया गया')));}}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Feedback & Rewards')),body:ListView(padding:const EdgeInsets.all(16),children:[const Text('अपना अनुभव बताएं',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_db.collection('monthly_rankings').doc('${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}').snapshots(),builder:(c,s){final list=(s.data?.data()?['customers'] as List?)??[];final uid=FirebaseAuth.instance.currentUser?.uid;final own=list.where((e)=>(e as Map)['customerId']==uid).toList();if(own.isEmpty)return const Card(child:ListTile(title:Text('इस महीने आपकी Ranking अभी उपलब्ध नहीं है')));final x=Map<String,dynamic>.from(own.first as Map);return Card(child:ListTile(leading:const Icon(Icons.emoji_events),title:Text('आपकी Monthly Rank: #${x['rank']}'),subtitle:Text('Verified Online Sales: ₹${x['total']}')));}),StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:_db.collection('monthly_rankings').doc('${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}').snapshots(),builder:(c,s){final list=(s.data?.data()?['customers'] as List?)??[];final uid=FirebaseAuth.instance.currentUser?.uid;final own=list.where((e)=>(e as Map)['customerId']==uid).toList();if(own.isEmpty)return const SizedBox.shrink();final x=Map<String,dynamic>.from(own.first as Map);return Card(child:ListTile(leading:const Icon(Icons.card_giftcard),title:Text('आपका Reward: ${x['rewardLabel']??'नहीं'}'),subtitle:Text('Reward Status: ${x['rewardStatus']??'-'}')));}),DropdownButtonFormField<int>(value:rating,items:[1,2,3,4,5].map((x)=>DropdownMenuItem(value:x,child:Text('$x Stars'))).toList(),onChanged:(v)=>setState(()=>rating=v??5)),TextField(controller:msg,maxLines:4,decoration:const InputDecoration(labelText:'Feedback',border:OutlineInputBorder())),const SizedBox(height:12),FilledButton(onPressed:submit,child:const Text('Submit Feedback')),const SizedBox(height:20),const Text('मासिक Ranking में Verified Online Orders की गिनती होती है। Rank 1 को 3 eligible food items और Rank 2/3 को Single Egg Pouch Reward दिया जाता है। Reward Owner द्वारा verify किया जाएगा।') ]));}

Widget _field(TextEditingController c,String label,{TextInputType type=TextInputType.text})=>Padding(padding:const EdgeInsets.only(bottom:8),child:TextField(controller:c,keyboardType:type,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder())));
Widget _stat(String a,String b)=>Card(child:ListTile(title:Text(a),trailing:Text(b,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))));
