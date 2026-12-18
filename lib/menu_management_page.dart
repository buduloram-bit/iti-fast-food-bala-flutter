
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'data/menu.dart';

class MenuManagementPage extends StatefulWidget {
  const MenuManagementPage({super.key});

  @override
  State<MenuManagementPage> createState() => _MenuManagementPageState();
}

class _MenuManagementPageState extends State<MenuManagementPage> {
  static const String ownerUid = 'ew8DK3B6dEhvwZXnkDTKrroducx1';

  final FirebaseFirestore db = FirebaseFirestore.instance;
  final ImagePicker picker = ImagePicker();

  CollectionReference<Map<String, dynamic>> get menuRef =>
      db.collection('menu_items');

  bool seeding = false;

  @override
  void initState() {
    super.initState();
    _seedDefaultMenu();
  }

  Future<void> _seedDefaultMenu() async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) return;

    if (seeding) return;
    seeding = true;

    try {
      final settingsRef = db.collection('shop_config').doc('settings');
      final settings = await settingsRef.get();
      final batch = db.batch();
      final counterRef = db.collection('counters').doc('orders');
      final counterSnapshot = await counterRef.get();
      if (!counterSnapshot.exists) {
        batch.set(counterRef, {'lastNumber': 0});
      }
      if (settings.data()?['defaultMenuSeeded'] == true) {
        if (!counterSnapshot.exists) await batch.commit();
        return;
      }

      for (final item in menuItems) {
        final docId = 'default_${item.id}';
        final itemRef = menuRef.doc(docId);
        final existing = await itemRef.get();

        if (!existing.exists) {
          batch.set(itemRef, {
            'name': item.name,
            'description': item.description,
            'price': item.price,
            'image': item.image,
            'imageBase64': '',
            'isAvailable': item.isAvailable,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      batch.set(
        settingsRef,
        {
          'defaultMenuSeeded': true,
          'defaultMenuSeededAt': FieldValue.serverTimestamp(),
          'shopOpen': settings.data()?['shopOpen'] ?? true,
          'homeDeliveryEnabled': settings.data()?['homeDeliveryEnabled'] ?? true,
        },
        SetOptions(merge: true),
      );

      await batch.commit();
    } catch (e) {
      debugPrint('Default menu seeding error: $e');
    } finally {
      seeding = false;
    }
  }

  Future<Uint8List?> _pickImage() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 70,
    );

    if (picked == null) return null;

    final bytes = await picked.readAsBytes();

    if (bytes.length > 450 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo 450 KB se chhoti honi chahiye.'),
          ),
        );
      }
      return null;
    }

    return bytes;
  }

  Future<void> _showItemDialog({
    String? documentId,
    Map<String, dynamic>? oldData,
  }) async {
    final nameController =
        TextEditingController(text: oldData?['name']?.toString() ?? '');
    final descriptionController =
        TextEditingController(text: oldData?['description']?.toString() ?? '');
    final priceController =
        TextEditingController(text: oldData?['price']?.toString() ?? '');

    Uint8List? selectedImage;
    bool available = oldData?['isAvailable'] != false;

    final isEditing = documentId != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Food Item' : 'Add Food Item'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Food Name',
                      ),
                    ),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Price (₹)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (selectedImage != null)
                      Image.memory(
                        selectedImage!,
                        height: 100,
                        width: 100,
                        fit: BoxFit.cover,
                      )
                    else if ((oldData?['imageBase64'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Image.memory(
                        base64Decode(oldData!['imageBase64']),
                        height: 100,
                        width: 100,
                        fit: BoxFit.cover,
                      )
                    else
                      const Text('No new photo selected'),
                    TextButton.icon(
                      onPressed: () async {
                        final image = await _pickImage();
                        if (image != null) {
                          setDialogState(() {
                            selectedImage = image;
                          });
                        }
                      },
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Choose Food Photo'),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available'),
                      value: available,
                      onChanged: (value) {
                        setDialogState(() {
                          available = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final description = descriptionController.text.trim();
                    final price = double.tryParse(priceController.text.trim());

                    if (name.isEmpty || price == null || price <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Name aur valid price bhariye.'),
                        ),
                      );
                      return;
                    }

                    try {
                      final data = <String, dynamic>{
                        'name': name,
                        'description': description,
                        'price': price,
                        'isAvailable': available,
                        'updatedAt': FieldValue.serverTimestamp(),
                      };

                      if (selectedImage != null) {
                        data['imageBase64'] = base64Encode(selectedImage!);
                      }

                      if (isEditing) {
                        await menuRef.doc(documentId).update(data);
                      } else {
                        data['image'] = '';
                        data['imageBase64'] ??= '';
                        data['createdAt'] = FieldValue.serverTimestamp();
                        await menuRef.add(data);
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Save nahi hua: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
  }

  Future<void> _deleteItem(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Food Item?'),
        content: const Text('Kya aap is item ko delete karna chahte hain?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await menuRef.doc(id).delete();
    }
  }

  Future<void> _toggleAvailability(
    String id,
    bool currentValue,
  ) async {
    await menuRef.doc(id).update({
      'isAvailable': !currentValue,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Widget _foodImage(Map<String, dynamic> data) {
    final encoded = (data['imageBase64'] ?? '').toString();
    final asset = (data['image'] ?? '').toString();

    if (encoded.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(encoded),
          width: 65,
          height: 65,
          fit: BoxFit.cover,
        );
      } catch (_) {}
    }

    if (asset.isNotEmpty) {
      return Image.asset(
        asset,
        width: 65,
        height: 65,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.fastfood, size: 45),
      );
    }

    return const Icon(Icons.fastfood, size: 45);
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menu Management')),
        body: const Center(
          child: Text('Only Owner can manage the menu.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Management'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Food'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: menuRef.orderBy('createdAt').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text('Abhi menu mein koi item nahi hai.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 90),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final available = data['isAvailable'] != false;

              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _foodImage(data),
                  ),
                  title: Text(
                    data['name']?.toString() ?? 'Food Item',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '₹${data['price'] ?? 0} • '
                    '${available ? 'Available' : 'Unavailable'}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showItemDialog(
                          documentId: doc.id,
                          oldData: data,
                        );
                      } else if (value == 'toggle') {
                        _toggleAvailability(doc.id, available);
                      } else if (value == 'delete') {
                        _deleteItem(doc.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          available ? 'Make Unavailable' : 'Make Available',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
