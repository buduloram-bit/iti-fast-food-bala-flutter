
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'owner_tools_page.dart';

class KitchenDisplayPage extends StatefulWidget {
  const KitchenDisplayPage({super.key});

  @override
  State<KitchenDisplayPage> createState() =>
      _KitchenDisplayPageState();
}

class _KitchenDisplayPageState extends State<KitchenDisplayPage>
    with WidgetsBindingObserver {
  static const String ownerUid =
      'ew8DK3B6dEhvwZXnkDTKrroducx1';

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
  bool _isLeaving = false;

  Map<String, dynamic> _safeData(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  bool _isOnlinePayment(Object? data) {
    final method = (_safeData(data)['paymentMethod'] ?? '')
        .toString()
        .toLowerCase();

    return method.contains('upi') ||
        method.contains('online');
  }

  bool _isEligibleForKitchen(Object? data) {
    final safeData = _safeData(data);

    // Customer-submitted orders stay out of Kitchen until Owner confirms them.
    final status = (safeData['status'] ?? '')
        .toString()
        .toUpperCase();
    if (status == 'PENDING_CONFIRMATION' ||
        status == 'CANCELLED') {
      return false;
    }

    // Online/UPI orders additionally require manual payment verification.
    if (_isOnlinePayment(safeData)) {
      return (safeData['paymentStatus'] ?? '')
              .toString()
              .toUpperCase() ==
          'VERIFIED';
    }

    return status == 'NEW' ||
        status == 'PREPARING' ||
        status == 'READY' ||
        status == 'COMPLETED';
  }

  String _getStatus(Object? data) {
    return (_safeData(data)['status'] ?? 'NEW')
        .toString()
        .toUpperCase();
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
    try {
      await _flutterTts.setLanguage('en-IN');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _flutterTts.setErrorHandler((message) {
        _isSpeaking = false;
      });
    } catch (e) {
      _isSpeaking = false;
    }
  }

  void _listenForNewOrders() {
    _orderSubscription = FirebaseFirestore.instance
        .collection('orders')
        .snapshots()
        .listen(
      (snapshot) {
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
            final data = doc.data();
            unawaited(printOrderReceipt(data));
          }
        }
      },
      onError: (error) {
        debugPrint('Kitchen order listener error: $error');
      },
    );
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
    if (!mounted) return;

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
    String currentStatus,
    String newStatus,
  ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != ownerUid) {
      _showMessage(context, 'केवल Owner Order Update कर सकता है।');
      return;
    }

    try {
      final orderRef = FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId);

      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final orderSnapshot =
              await transaction.get(orderRef);

          if (!orderSnapshot.exists) {
            throw Exception('Order नहीं मिला।');
          }

          final data = orderSnapshot.data() ?? {};

          final actualStatus = _getStatus(data);

          if (actualStatus != currentStatus) {
            throw Exception(
              'Order Status बदल चुका है। दोबारा जाँचें।',
            );
          }

          if (!_isEligibleForKitchen(data)) {
            throw Exception(
              'UPI Payment अभी Verify नहीं हुआ है।',
            );
          }

          transaction.update(orderRef, {
            'status': newStatus,
            'updatedAt': FieldValue.serverTimestamp(),
            'statusUpdatedBy': user.uid,
          });
        },
      );

      if (context.mounted) {
        _showMessage(context, 'Order Status: $newStatus');
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(
          context,
          'Status Update नहीं हुआ: $e',
        );
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
            status,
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

  Future<void> _goBack() async {
    if (_isLeaving || !mounted) return;

    _isLeaving = true;

    await _flutterTts.stop();
    _isSpeaking = false;

    await _restoreScreenMode();

    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      _isLeaving = false;
    }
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
        leading: IconButton(
          tooltip: 'Back to Owner Dashboard',
          onPressed: _goBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'ITI FAST FOOD BALA - KITCHEN',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: statuses.map((status) {
                    final list = kitchenOrders.where((doc) {
                      return _getStatus(doc.data()) == status;
                    }).toList();

                    list.sort((a, b) {
                      final aTime = a.data()['createdAt'];
                      final bTime = b.data()['createdAt'];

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
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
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
                                      itemBuilder: (context, index) {
                                        final doc = list[index];
                                        final data = _safeData(doc.data());

                                        final items = data['items'];

                                        final orderNumber =
                                            data['orderNumber']
                                                    ?.toString() ??
                                                'पुराना Order';

                                        return Card(
                                          margin: const EdgeInsets.all(8),
                                          child: Padding(
                                            padding: const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  orderNumber,
                                                  style: const TextStyle(
                                                    fontSize: 25,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                                const Divider(),
                                                Text(
                                                  'Customer: ${data['customerName'] ?? '-'}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  'Mobile: ${data['mobile'] ?? '-'}',
                                                ),
                                                const SizedBox(height: 8),
                                                const Text(
                                                  'FOOD ITEMS:',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                if (items is List)
                                                  ...items.map((item) {
                                                    if (item is Map) {
                                                      return Text(
                                                        '${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}',
                                                      );
                                                    }

                                                    return const Text('Item');
                                                  }),
                                                const SizedBox(height: 8),
                                                Text(
                                                  'Type: ${data['orderType'] ?? '-'}',
                                                ),
                                                if (data['deliveryAddress'] != null)
                                                  Text(
                                                    'Address: ${data['deliveryAddress']}',
                                                  ),
                                                Text(
                                                  'Total: ₹${data['grandTotal'] ?? data['totalPrice'] ?? 0}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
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
