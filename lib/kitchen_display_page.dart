
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class KitchenDisplayPage extends StatelessWidget {
  const KitchenDisplayPage({super.key});

  final List<String> statuses = const [
    'NEW',
    'PREPARING',
    'READY',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('ITI FAST FOOD BALA - KITCHEN'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {},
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

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data?.docs ?? [];

          final pendingOrders = orders.where((doc) {
            final status = doc.data()['status'] ?? 'NEW';
            return status != 'COMPLETED' &&
                status != 'CANCELLED';
          }).toList();

          return Column(
            children: [
              Container(
                width: double.infinity,
                color: Colors.black,
                padding: const EdgeInsets.all(16),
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: statuses.map((status) {
                        final list = orders.where((doc) {
                          return (doc.data()['status'] ?? 'NEW') ==
                              status;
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
                                            final data = doc.data();
                                            final items =
                                                data['items'] ?? [];

                                            final orderNumber =
                                                data['orderNumber'] ??
                                                doc.id;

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
                                                      'Order #$orderNumber',
                                                      style: const TextStyle(
                                                        fontSize: 20,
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
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (items is List)
                                                      ...items.map((item) {
                                                        if (item
                                                            is Map) {
                                                          return Text(
                                                            '${item['name'] ?? 'Item'} x ${item['quantity'] ?? 1}',
                                                          );
                                                        }
                                                        return const Text(
                                                            'Item');
                                                      }),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      'Type: ${data['orderType'] ?? '-'}',
                                                    ),
                                                    Text(
                                                      'Total: ₹${data['totalPrice'] ?? 0}',
                                                      style:
                                                          const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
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
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
