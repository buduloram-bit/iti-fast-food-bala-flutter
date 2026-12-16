
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OwnerPaymentSettingsPage extends StatefulWidget {
  const OwnerPaymentSettingsPage({super.key});

  @override
  State<OwnerPaymentSettingsPage> createState() =>
      _OwnerPaymentSettingsPageState();
}

class _OwnerPaymentSettingsPageState
    extends State<OwnerPaymentSettingsPage> {
  final TextEditingController upiController =
      TextEditingController(text: '6372892830-3@ybl');

  File? qrImage;
  bool isLoading = true;
  bool isSaving = false;

  final CollectionReference settingsRef =
      FirebaseFirestore.instance.collection('shop_config');

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final doc = await settingsRef.doc('settings').get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        final savedUpi = data['upiId'];

        if (savedUpi is String && savedUpi.trim().isNotEmpty) {
          upiController.text = savedUpi;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Settings Load नहीं हुई: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> chooseQrImage() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (image != null && mounted) {
        setState(() {
          qrImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('QR Image नहीं खुली: $e')),
        );
      }
    }
  }

  Future<void> saveSettings() async {
    final upiId = upiController.text.trim();

    if (upiId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI ID डालें')),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await settingsRef.doc('settings').set({
        'upiId': upiId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('UPI Payment Settings सफलतापूर्वक Save हो गईं।'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Settings Save नहीं हुईं: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    upiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Payment QR & UPI'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Owner Payment Settings',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'यहाँ अपना UPI ID और Payment QR Code सेट करें।',
                    style: TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 25),

                  const Text(
                    'अपना UPI ID',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: upiController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'example@upi',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(
                        Icons.account_balance_wallet,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'अपना QR Code',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        if (qrImage != null)
                          Image.file(
                            qrImage!,
                            height: 220,
                            fit: BoxFit.contain,
                          )
                        else
                          const SizedBox(
                            height: 180,
                            child: Center(
                              child: Icon(
                                Icons.qr_code_2,
                                size: 100,
                                color: Colors.grey,
                              ),
                            ),
                          ),

                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: chooseQrImage,
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Upload QR Code'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),

                        if (qrImage != null)
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                qrImage = null;
                              });
                            },
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Remove QR Code',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),

                        const Text(
                          'नोट: QR फोटो अभी केवल इस फोन पर Preview होगी। '
                          'स्थायी QR सेव करने के लिए अलग Image Hosting चाहिए।',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: isSaving ? null : saveSettings,
                      icon: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        isSaving
                            ? 'SAVING...'
                            : 'SAVE PAYMENT SETTINGS',
                        style: const TextStyle(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
