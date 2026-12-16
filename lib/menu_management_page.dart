
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class MenuManagementPage extends StatefulWidget {
  const MenuManagementPage({super.key});

  @override
  State<MenuManagementPage> createState() =>
      _MenuManagementPageState();
}

class _MenuManagementPageState extends State<MenuManagementPage> {
  static const String ownerUid =
      'ew8DK3B6dEhvwZXnkDTKrroducx1';

  final CollectionReference menuRef =
      FirebaseFirestore.instance.collection('menu_items');

  bool get isOwner =>
      FirebaseAuth.instance.currentUser?.uid == ownerUid;

  Future<void> showFoodDialog({DocumentSnapshot? item}) async {
    final data = item?.data() as Map<String, dynamic>?;

    final nameController = TextEditingController(
      text: data?['name']?.toString() ?? '',
    );
    final descriptionController = TextEditingController(
      text: data?['description']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: data?['price']?.toString() ?? '',
    );

    Uint8List? selectedImage;
    String savedImage = data?['imageBase64']?.toString() ?? '';
    bool available = data?['isAvailable'] != false;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickImage() async {
              try {
                final picked = await ImagePicker().pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 55,
                  maxWidth: 600,
                  maxHeight: 600,
                );

                if (picked == null) return;

                final bytes = await picked.readAsBytes();

                if (bytes.length > 450 * 1024) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'फोटो बहुत बड़ी है। छोटी फोटो चुनें।',
                      ),
                    ),
                  );
                  return;
                }

                setDialogState(() {
                  selectedImage = bytes;
                });
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('फोटो नहीं खुली: $e')),
                );
              }
            }

            Future<void> saveFood() async {
              final name = nameController.text.trim();
              final description =
                  descriptionController.text.trim();
              final priceText = priceController.text.trim();
              final price = double.tryParse(priceText);

              if (name.isEmpty ||
                  price == null ||
                  price <= 0) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Food का नाम और सही कीमत डालें।',
                    ),
                  ),
                );
                return;
              }

              setDialogState(() {
                saving = true;
              });

              try {
                final imageBase64 = selectedImage != null
                    ? base64Encode(selectedImage!)
                    : savedImage;

                final foodData = <String, dynamic>{
                  'name': name,
                  'description': description,
                  'price': price,
                  'imageBase64': imageBase64,
                  'isAvailable': available,
                  'updatedAt': FieldValue.serverTimestamp(),
                };

                if (item == null) {
                  foodData['createdAt'] =
                      FieldValue.serverTimestamp();
                  await menuRef.add(foodData);
                } else {
                  await menuRef.doc(item.id).update(foodData);
                }

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('Food Item सफलतापूर्वक Save हुआ।'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                setDialogState(() {
                  saving = false;
                });

                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text('Save नहीं हुआ: $e'),
                  ),
                );
              }
            }

            Widget imagePreview() {
              if (selectedImage != null) {
                return Image.memory(
                  selectedImage!,
                  height: 140,
                  width: 140,
                  fit: BoxFit.cover,
                );
              }

              if (savedImage.isNotEmpty) {
                try {
                  return Image.memory(
                    base64Decode(savedImage),
                    height: 140,
                    width: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.fastfood, size: 80),
                  );
                } catch (_) {
                  return const Icon(Icons.fastfood, size: 80);
                }
              }

              return const Icon(
                Icons.add_photo_alternate,
                size: 80,
                color: Colors.grey,
              );
            }

            return AlertDialog(
              title: Text(
                item == null ? 'नया Food Item जोड़ें' : 'Food Edit करें',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    imagePreview(),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: saving ? null : pickImage,
                      icon: const Icon(Icons.photo),
                      label: const Text('फोटो चुनें'),
                    ),
                    if (savedImage.isNotEmpty ||
                        selectedImage != null)
                      TextButton(
                        onPressed: saving
                            ? null
                            : () {
                                setDialogState(() {
                                  selectedImage = null;
                                  savedImage = '';
                                });
                              },
                        child: const Text(
                          'फोटो हटाएँ',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Food का नाम',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'कीमत ₹',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available'),
                      value: available,
                      onChanged: saving
                          ? null
                          : (value) {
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
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving ? null : saveFood,
                  child: Text(
                    saving ? 'Saving...' : 'SAVE',
                  ),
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

  Future<void> toggleAvailability(
    DocumentSnapshot item,
    bool available,
  ) async {
    try {
      await menuRef.doc(item.id).update({
        'isAvailable': available,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update नहीं हुआ: $e')),
      );
    }
  }

  Future<void> deleteFood(DocumentSnapshot item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Food Item हटाएँ?'),
        content: Text(
          '${(item.data() as Map<String, dynamic>)['name']} को हटाना चाहते हैं?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('नहीं'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('हाँ, हटाएँ'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await menuRef.doc(item.id).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food Item हटा दिया गया।')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete नहीं हुआ: $e')),
      );
    }
  }

  Widget foodImage(Map<String, dynamic> data) {
    final encoded = data['imageBase64']?.toString() ?? '';

    if (encoded.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(encoded),
          width: 75,
          height: 75,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.fastfood, size: 45),
        );
      } catch (_) {
        return const Icon(Icons.fastfood, size: 45);
      }
    }

    return const Icon(
      Icons.fastfood,
      size: 45,
      color: Colors.grey,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isOwner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menu Management')),
        body: const Center(
          child: Text('केवल Owner इस पेज को खोल सकता है।'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Management'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showFoodDialog(),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Food'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: menuRef.orderBy('createdAt').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final items = snapshot.data?.docs ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Text('अभी कोई Food Item नहीं है।'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final data = item.data() as Map<String, dynamic>;
              final name = data['name']?.toString() ?? 'Food';
              final price = data['price'] ?? 0;
              final available = data['isAvailable'] != false;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 75,
                          height: 75,
                          child: foodImage(data),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text('₹$price'),
                            Text(
                              available
                                  ? 'Available'
                                  : 'Unavailable',
                              style: TextStyle(
                                color: available
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                            Row(
                              children: [
                                const Text(
                                  'ON/OFF',
                                  style: TextStyle(fontSize: 12),
                                ),
                                Switch(
                                  value: available,
                                  activeColor: Colors.green,
                                  onChanged: (value) =>
                                      toggleAvailability(item, value),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: () =>
                                showFoodDialog(item: item),
                            icon: const Icon(
                              Icons.edit,
                              color: Colors.blue,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => deleteFood(item),
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                          ),
                        ],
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
