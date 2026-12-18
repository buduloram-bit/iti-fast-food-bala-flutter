
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'data/menu.dart';
import 'checkout_page.dart';
import 'owner_dashboard_page.dart';
import 'customer_subscription_page.dart';
import 'customer_orders_page.dart';
import 'owner_tools_page.dart';
import 'notifications_page.dart';

const String ownerEmail = 'buduloram@gmail.com';

const String defaultWelcomeMessage =
    'Electrician का हुनर और Fast Food का स्वाद he babal,,,\n'
    'ITI FAST FOOD BALA — दोनों में he kamal! ,,,\n'
    'करंट जैसी Speed, स्वाद का खजाना,\n'
    'Welcome है आपका ITI FAST FOOD BALA में bar bar Aana,';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ITI FAST FOOD BALA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: const Color(0xFFFFF8F0),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'Email और Password भरें');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Login नहीं हुआ');
      }

      if (!mounted) return;

      if (user.email?.toLowerCase() == ownerEmail.toLowerCase()) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const OwnerDashboardPage(),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const HomePage(),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Login असफल हुआ');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'कुछ गलती हुई: $e');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/owner-photo.jpg',
                  height: 120,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.restaurant, size: 90),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ITI FAST FOOD BALA',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepOrange,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'स्वाद भी, भरोसा भी!',
                  style: TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => hidePassword = !hidePassword);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : login,
                    child: isLoading
                        ? const CircularProgressIndicator()
                        : const Text('LOGIN'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterPage(),
                      ),
                    );
                  },
                  child: const Text('नया Account बनाएँ / Register'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OwnerLoginPage(),
                      ),
                    );
                  },
                  child: const Text('Owner Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty) {
      showMessage(context, 'सभी जानकारी भरें');
      return;
    }

    if (password.length < 6) {
      showMessage(context, 'Password कम से कम 6 अक्षर का होना चाहिए');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
          'name': name,
          'email': email,
          'phone': phone,
          'role': 'customer',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      showMessage(context, 'Registration सफल हुआ। अब Login करें।');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Registration असफल हुआ');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'कुछ गलती हुई: $e');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'पूरा नाम',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: passwordController,
              obscureText: hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => hidePassword = !hidePassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : register,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('REGISTER'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OwnerLoginPage extends StatefulWidget {
  const OwnerLoginPage({super.key});

  @override
  State<OwnerLoginPage> createState() => _OwnerLoginPageState();
}

class _OwnerLoginPageState extends State<OwnerLoginPage> {
  final emailController = TextEditingController(
    text: ownerEmail,
  );
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;

  Future<void> ownerLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.toLowerCase() != ownerEmail.toLowerCase()) {
      showMessage(context, 'यह Owner Email नहीं है');
      return;
    }

    if (password.isEmpty) {
      showMessage(context, 'Password भरें');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user?.email?.toLowerCase() !=
          ownerEmail.toLowerCase()) {
        await FirebaseAuth.instance.signOut();
        throw Exception('Owner Login की अनुमति नहीं है');
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerDashboardPage(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        showMessage(context, e.message ?? 'Owner Login असफल हुआ');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Login में गलती हुई: $e');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Login')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.admin_panel_settings,
              size: 85,
              color: Colors.deepOrange,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Owner Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: passwordController,
              obscureText: hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => hidePassword = !hidePassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : ownerLogin,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('OWNER LOGIN'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Map<String, int> cart = {};

  bool shopOpen = true;
  bool homeDeliveryEnabled = true;

  int get totalItems =>
      cart.values.fold(0, (sum, quantity) => sum + quantity);

  void updateQuantity(String id, int change) {
    setState(() {
      final current = cart[id] ?? 0;
      final updated = current + change;

      if (updated <= 0) {
        cart.remove(id);
      } else {
        cart[id] = updated;
      }
    });
  }

  Future<void> loadShopSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('shop_config')
          .doc('settings')
          .get();

      if (!mounted || !doc.exists) return;

      final data = doc.data()!;

      setState(() {
        shopOpen = data['shopOpen'] as bool? ?? true;
        homeDeliveryEnabled =
            data['homeDeliveryEnabled'] as bool? ?? true;
      });
    } catch (_) {}
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> get welcomeStream {
    return FirebaseFirestore.instance
        .collection('shop_config')
        .doc('settings')
        .snapshots();
  }

  @override
  void initState() {
    super.initState();
    loadShopSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ITI FAST FOOD BALA',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerNotificationsPage()));
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'orders') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CustomerOrdersPage(),
                  ),
                );
              } else if (value == 'prime' || value == 'prime_plus') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CustomerSubscriptionPage(),
                  ),
                );
              } else if (value == 'feedback') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerExtrasPage()));
              } else if (value == 'account') {
                final user = FirebaseAuth.instance.currentUser;
                showMessage(
                  context,
                  'Login Email: ${user?.email ?? 'Unknown'}',
                );
              } else if (value == 'help') {
                showMessage(
                  context,
                  'Help & Support के लिए दुकान से संपर्क करें।',
                );
              } else if (value == 'logout') {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                  (route) => false,
                );
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'account',
                child: Text('Account Details'),
              ),
              PopupMenuItem(
                value: 'orders',
                child: Text('My Order Status / History'),
              ),
              PopupMenuItem(
                value: 'prime',
                child: Text('Prime Membership'),
              ),
              PopupMenuItem(
                value: 'prime_plus',
                child: Text('Prime Plus Membership'),
              ),
              PopupMenuItem(
                value: 'feedback',
                child: Text('Feedback & Rewards'),
              ),
              PopupMenuItem(
                value: 'help',
                child: Text('Help & Support'),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Logout'),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: welcomeStream,
        builder: (context, settingsSnapshot) {
          final settings = settingsSnapshot.data?.data() ?? {};

          final welcomeMessage =
              settings['welcomeMessage']?.toString().trim().isNotEmpty ==
                      true
                  ? settings['welcomeMessage'].toString()
                  : defaultWelcomeMessage;

          final isShopOpen =
              settings['shopOpen'] as bool? ?? shopOpen;

          final isDeliveryEnabled =
              settings['homeDeliveryEnabled'] as bool? ??
                  homeDeliveryEnabled;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.asset(
                          'assets/images/hero-chef.png',
                          height: 155,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(
                            height: 120,
                            color: Colors.orange.shade100,
                            child: const Icon(
                              Icons.restaurant,
                              size: 65,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          welcomeMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isShopOpen
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              isShopOpen ? 'SHOP OPEN' : 'SHOP CLOSED',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: isShopOpen
                                    ? Colors.green.shade900
                                    : Colors.red.shade900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'समय: शाम 4 बजे से रात 8 बजे तक',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isDeliveryEnabled
                                  ? 'Home Delivery उपलब्ध है'
                                  : 'Home Delivery अभी बंद है',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Our Food Menu',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('menu_items')
                            .orderBy('createdAt')
                            .snapshots(),
                        builder: (context, menuSnapshot) {
                          if (menuSnapshot.hasError) {
                            return const Text(
                              'Menu लोड नहीं हुआ। कृपया बाद में कोशिश करें।',
                            );
                          }

                          if (menuSnapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !menuSnapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final menuDocs = menuSnapshot.data?.docs ?? [];

                          final availableItems = menuDocs.where((doc) {
                            return doc.data()['isAvailable'] != false;
                          }).toList();

                          if (availableItems.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'अभी Menu में कोई Food Item उपलब्ध नहीं है।',
                                textAlign: TextAlign.center,
                              ),
                            );
                          }

                          return Column(
                            children: availableItems.map((doc) {
                              final data = doc.data();
                              final id = doc.id;
                              final name =
                                  data['name']?.toString() ?? 'Food Item';
                              final description =
                                  data['description']?.toString() ?? '';
                              final price =
                                  (data['price'] as num?)?.round() ?? 0;
                              final quantity = cart[id] ?? 0;
                              final imageBase64 =
                                  data['imageBase64']?.toString() ?? '';
                              final imagePath =
                                  data['image']?.toString() ?? '';

                              Widget foodImage;

                              if (imageBase64.isNotEmpty) {
                                try {
                                  foodImage = Image.memory(
                                    UriData.parse(
                                      'data:image/png;base64,$imageBase64',
                                    ).contentAsBytes(),
                                    width: 90,
                                    height: 90,
                                    fit: BoxFit.cover,
                                  );
                                } catch (_) {
                                  foodImage = const Icon(
                                    Icons.fastfood,
                                    size: 55,
                                  );
                                }
                              } else if (imagePath.startsWith('assets/')) {
                                foodImage = Image.asset(
                                  imagePath,
                                  width: 90,
                                  height: 90,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(
                                    Icons.fastfood,
                                    size: 55,
                                  ),
                                );
                              } else {
                                foodImage = const Icon(
                                  Icons.fastfood,
                                  size: 55,
                                );
                              }

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        child: SizedBox(
                                          width: 90,
                                          height: 90,
                                          child: foodImage,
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
                                                fontSize: 17,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            if (description.isNotEmpty)
                                              Text(description),
                                            const SizedBox(height: 5),
                                            Text(
                                              '₹$price',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                color: Colors.deepOrange,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        children: [
                                          IconButton(
                                            onPressed: quantity > 0
                                                ? () => updateQuantity(
                                                      id,
                                                      -1,
                                                    )
                                                : null,
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                            ),
                                          ),
                                          Text(
                                            '$quantity',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () =>
                                                updateQuantity(id, 1),
                                            icon: const Icon(
                                              Icons.add_circle,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),

              bottomNavigationBar: StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('menu_items')
                    .snapshots(),
                builder: (context, snapshot) {
                  int totalPrice = 0;

                  if (snapshot.hasData) {
                    final docs = snapshot.data!.docs;

                    for (final entry in cart.entries) {
                      for (final doc in docs) {
                        if (doc.id == entry.key &&
                            doc.data()['isAvailable'] != false) {
                          final price =
                              (doc.data()['price'] as num?)?.round() ?? 0;
                          totalPrice += price * entry.value;
                          break;
                        }
                      }
                    }
                  }

                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                             onPressed: !shopOpen ||
                                  totalItems == 0 ||
                                  totalPrice == 0
                              ? null
                              : () {
                                  final selectedItems = cart.entries
                                      .where((entry) => entry.value > 0)
                                      .map((entry) {
                                    return {
                                      'id': entry.key,
                                      'quantity': entry.value,
                                    };
                                  }).toList();

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CheckoutPage(
                                        totalItems: totalItems,
                                        totalPrice: totalPrice,
                                        items: selectedItems,
                                      ),
                                    ),
                                  );
                                },
                          child: Text(
                         !shopOpen
                                ? 'दुकान बंद है'
                                : totalItems == 0
                                    ? 'पहले Food चुनें'
                                    : 'Order करें • $totalItems Items • ₹$totalPrice',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
             ),
            );
  }
}

