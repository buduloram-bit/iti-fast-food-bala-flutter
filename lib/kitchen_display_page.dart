
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_tts/flutter_tts.dart';

class KitchenDisplayPage extends StatefulWidget {
  const KitchenDisplayPage({super.key});

  @override
  State<KitchenDisplayPage> createState() =>
      _KitchenDisplayPageState();
}

class _KitchenDisplayPageState extends State<KitchenDisplayPage>
    with WidgetsBindingObserver {
  final List<String> statuses = const [
    'NEW',
    'PREPARING',
    'READY',
  ];

  final FlutterTts _flutterTts = FlutterTts();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _orderSubscription;

  final Map<String, bool> _knownOrderEligibility = {};

  bool _firstSnapshotReceived = false;
  bool _voiceAlertOn = true;
  bool _isSpeaking = false;

  // Nullable data को सुरक्षित तरीके से संभालें।
  Map<String, dynamic> _safeData(
    Map<String, dynamic>? data,
  ) {
    return data ?? <String, dynamic>{};
  }

  bool _isOnlinePayment(Map<String, dynamic>? data) {
    final safeData = _safeData(data);

    final method = (safeData['paymentMethod'] ?? '')
        .toString()
        .toLowerCase();

    return method.contains('upi') ||
        method.contains('online');
  }

  bool _isEligibleForKitchen(Map<String, dynamic>? data) {
    final safeData = _safeData(data);

    if (!_isOnlinePayment(safeData)) {
      return true;
    }

    return (safeData['paymentStatus'] ?? '')
            .toString()
            .toUpperCase() ==
        'VERIFIED';
  }

  String _getStatus(Map<String, dynamic>? data) {
    final safeData = _safeData(data);
    return (safeData['status'] ?? 'NEW').toString();
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _enableKitchenMode();
    _initializeVoice();
    _listenForNewOrders();
  }

  Future<void> _enableKitchenMode() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  Future<void> _restoreScreenMode() async {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    await SystemChrome.setPreferredOrientations([]);
  }

  Future<void> _initializeVoice() async {
    await _flutterTts.setLanguage('en-IN');
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setVolume(1.0);

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
    });

    _flutterTts.setErrorHandler((message) {
      _isSpeaking = false;
    });
  }

  void _listenForNewOrders() {
    _orderSubscription = FirebaseFirestore.instance
        .collection('orders')
        .snapshots()
        .listen((snapshot) {
      if (!_firstSnapshotReceived) {
        for (final doc in snapshot.docs) {
          _knownOrderEligibility[doc.id] =
              _isEligibleForKitchen(doc.data());
        }

        _firstSnapshotReceived = true;
        return;
      }

      for (final change in snapshot.docChanges) {
        final doc = change.doc;

        final eligible =
            _isEligibleForKitchen(doc.data());

        final previouslyEligible =
            _knownOrderEligibility[doc.id] ?? false;

        _knownOrderEligibility[doc.id] = eligible;

        final status = _getStatus(doc.data());

        if (eligible &&
            status == 'NEW' &&
            !previouslyEligible) {
          _playNewOrderAlert();
        }
      }
    });
  }

  Future<void> _playNewOrderAlert() async {
    if (!_voiceAlertOn || !mounted || _isSpeaking) {
      return;
    }

    if (WidgetsBinding.instance.lifecycleState !=
        AppLifecycleState.resumed) {
      return;
    }

    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }

    _isSpeaking = true;

    try {
      await _flutterTts.speak(
        'Budul ji, new order hai!',
      );
    } catch (e) {
      _isSpeaking = false;
    }
  }

  Future<void> _toggleVoiceAlert(bool value) async {
    setState(() {
      _voiceAlertOn = value;
    });

    if (!value) {
      await _flutterTts.stop();
      _isSpeaking = false;
    } else {
      _isSpeaking = true;

      try {
        await _flutterTts.speak('Voice alert ON');
      } catch (e) {
        _isSpeaking = false;
      }
    }
  }

  Future<void> _updateOrderStatus(
    BuildContext context,
    String orderId,
    String newStatus,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order Status: $newStatus'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status Update नहीं हुआ: $e'),
          ),
        );
      }
    }
  }

  Widget _statusButton(
    BuildContext context,
    String orderId,
    String status,
  ) {
    String nextStatus;
    String buttonText;
    Color buttonColor;

    if (status == 'NEW') {
      nextStatus = 'PREPARING';
      buttonText = 'START PREPARING';
      buttonColor = Colors.orange;
    } else if (status == 'PREPARING') {
      nextStatus = 'READY';
      buttonText = 'MARK READY';
      buttonColor = Colors.green;
    } else {
      nextStatus = 'COMPLETED';
      buttonText = 'COMPLETE ORDER';
      buttonColor = Colors.blue;
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: () {
          _updateOrderStatus(
            context,
            orderId,
            nextStatus,
          );
        },
        child: Text(
          buttonText,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _flutterTts.stop();
      _isSpeaking = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orderSubscription?.cancel();
    _flutterTts.stop();
    _flutterTts.setCompletionHandler(() {});
    _flutterTts.setErrorHandler((message) {});
    _restoreScreenMode();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('ITI FAST FOOD BALA - KITCHEN'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          Row(
            children: [
              const Text(
                'VOICE ALERT',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Switch(
                value: _voiceAlertOn,
                activeColor: Colors.white,
                onChanged: _toggleVoiceAlert,
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Orders लोड नहीं हो पाए।'),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          // केवल योग्य भुगतान वाले ऑर्डर।
          final kitchenOrders = orders.where((doc) {
            return _isEligibleForKitchen(doc.data());
          }).toList();

          final pendingOrders = kitchenOrders.where((doc) {
            final status = _getStatus(doc.data());

            return status != 'COMPLETED' &&
                status != 'CANCELLED';
          }).toList();

          return Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.black,
                padding: const EdgeInsets.all(12),
                child: Text(
                  'TOTAL PENDING ORDERS: ${pendingOrders.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: statuses.map((status) {
                    final list = kitchenOrders.where((doc) {
                      return _getStatus(doc.data()) == status;
                    }).toList();

                    list.sort((a, b) {
                      final aTime =
                          _safeData(a.data())['createdAt'];
                      final bTime =
                          _safeData(b.data())['createdAt'];

                      if (aTime is Timestamp &&
                          bTime is Timestamp) {
                        return aTime.compareTo(bTime);
                      }

                      return 0;
                    });

                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.grey,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.all(12),
                              color: status == 'NEW'
                                  ? Colors.red
                                  : status == 'PREPARING'
                                      ? Colors.orange
                                      : Colors.green,
                              child: Text(
                                '$status (${list.length})',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            Expanded(
                              child: list.isEmpty
                                  ? const Center(
                                      child: Text('No Orders'),
                                    )
                                  : ListView.builder(
                                      itemCount: list.length,
                                      itemBuilder:
                                          (context, index) {
                                        final doc = list[index];

                                        final data =
                                            _safeData(doc.data());

                                        final items =
                                            data['items'] ?? [];

                                        final orderNumber =
                                            data['orderNumber']
                                                    ?.toString() ??
                                                'पुराना Order';

                                        return Card(
                                          margin:
                                              const EdgeInsets.all(8),
                                          child: Padding(
                                            padding:
                                                const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  orderNumber,
                                                  style:
                                                      const TextStyle(
                                                    fontSize: 25,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                                const Divider(),
                                                Text(
                                                  'Customer: ${data['customerName'] ?? '-'}',
                                                  style:
                                                      const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  'Mobile: ${data['mobile'] ?? '-'}',
                                                ),
                                                const SizedBox(height: 8),
                                                const Text(
                                                  'FOOD ITEMS:',
                                                  style:
                                                      TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),
                                                if (items is List)
                                                  ...items.map((item) {
                                                    if (item is Map) {
                                                      return Text(
                                                        '${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}',
                                                      );
                                                    }

                                                    return const Text(
                                                      'Item',
                                                    );
                                                  }),
                                                const SizedBox(height: 8),
                                                Text(
                                                  'Type: ${data['orderType'] ?? '-'}',
                                                ),
                                                Text(
                                                  'Total: ₹${data['grandTotal'] ?? data['totalPrice'] ?? 0}',
                                                  style:
                                                      const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                _statusButton(
                                                  context,
                                                  doc.id,
                                                  status,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
