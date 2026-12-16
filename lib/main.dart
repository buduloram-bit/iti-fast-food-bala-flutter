
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'data/menu.dart';
import 'checkout_page.dart';
import 'owner_dashboard_page.dart';
import 'customer_subscription_page.dart';
import 'customer_orders_page.dart';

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
      debugShowCheckedModeBanner: false,
      title: 'ITI FAST FOOD BALA',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red,
          primary: Colors.red,
        ),
      ),
      home: const LoginPage(),
    );
  }
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

String firebaseErrorMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'user-not-found':
    case 'invalid-credential':
      return 'ईमेल या पासवर्ड गलत है।';
    case 'wrong-password':
      return 'पासवर्ड गलत है।';
    case 'email-already-in-use':
      return 'इस ईमेल से अकाउंट पहले से बना है।';
    case 'weak-password':
      return 'पासवर्ड कम से कम 6 अक्षर का रखें।';
    case 'invalid-email':
      return 'सही ईमेल लिखें।';
    case 'network-request-failed':
      return 'इंटरनेट कनेक्शन जाँचें।';
    case 'too-many-requests':
      return 'बहुत बार कोशिश हुई है। थोड़ी देर बाद प्रयास करें।';
    default:
      return e.message ?? 'कुछ गलती हुई। दोबारा कोशिश करें।';
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showAppMessage(context, 'Email और Password भरें।');
      return;
    }

    setState(() => loading = true);

    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (!mounted) return;

      if (doc.data()?['role'] != 'customer') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          showAppMessage(context, 'यह Customer अकाउंट नहीं है।');
        }
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, firebaseErrorMessage(e));
    } catch (e) {
      if (mounted) {
        showAppMessage(context, 'Login नहीं हो पाया। इंटरनेट जाँचें।');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showAppMessage(context, 'पहले अपना Email लिखें।');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        showAppMessage(context, 'Password Reset का ईमेल भेज दिया गया है।');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, firebaseErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/owner-photo.jpg',
                        width: 90,
                        height: 90,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'ITI FAST FOOD BALA',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        defaultWelcomeMessage,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 30),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: loading ? null : login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(
                            loading ? 'PLEASE WAIT...' : 'CUSTOMER LOGIN',
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const OwnerLoginPage(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.admin_panel_settings),
                          label: const Text('OWNER LOGIN'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RegisterPage(),
                            ),
                          );
                        },
                        child: const Text(
                          'नया Customer? Create Account',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                      TextButton(
                        onPressed: forgotPassword,
                        child: const Text('Forgot Password?'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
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
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showAppMessage(context, 'Email और Password भरें।');
      return;
    }

    if (password.length < 6) {
      showAppMessage(context, 'Password कम से कम 6 अक्षर का रखें।');
      return;
    }

    setState(() => loading = true);

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'email': email,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, firebaseErrorMessage(e));
    } catch (e) {
      if (mounted) {
        await FirebaseAuth.instance.signOut();
        showAppMessage(
          context,
          'Account बन गया, लेकिन प्रोफाइल सेव नहीं हुई। सहायता लें।',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Customer Account'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (कम से कम 6 अक्षर)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  loading ? 'PLEASE WAIT...' : 'CREATE ACCOUNT',
                ),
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
  final emailController = TextEditingController(text: ownerEmail);
  final passwordController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> ownerLogin() async {
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;

    if (email != ownerEmail) {
      showAppMessage(context, 'यह Owner Email मान्य नहीं है।');
      return;
    }

    if (password.isEmpty) {
      showAppMessage(context, 'Owner Password भरें।');
      return;
    }

    setState(() => loading = true);

    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (!mounted) return;

      if (doc.data()?['role'] != 'owner') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          showAppMessage(context, 'Owner की अनुमति नहीं मिली।');
        }
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerDashboardPage(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppMessage(context, firebaseErrorMessage(e));
    } catch (e) {
      if (mounted) {
        showAppMessage(context, 'Owner Login नहीं हो पाया।');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Login'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.admin_panel_settings,
              size: 75,
              color: Colors.red,
            ),
            const SizedBox(height: 25),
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
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Owner Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : ownerLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  loading ? 'PLEASE WAIT...' : 'OWNER LOGIN',
                ),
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

  int get totalItems =>
      cart.values.fold(0, (sum, quantity) => sum + quantity);

  int get totalPrice {
    int total = 0;
    for (final item in menuItems) {
      total += item.price * (cart[item.id] ?? 0);
    }
    return total;
  }

  void changeQuantity(String id, int change) {
    setState(() {
      final newQuantity = (cart[id] ?? 0) + change;
      if (newQuantity <= 0) {
        cart.remove(id);
      } else {
        cart[id] = newQuantity;
      }
    });
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  void showMessage(String message) {
    showAppMessage(context, message);
  }

  void openOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CustomerOrdersPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shop_config')
          .doc('settings')
          .snapshots(),
      builder: (context, configSnapshot) {
        final config = configSnapshot.data?.data() ?? {};

        final shopOpen = config['shopOpen'] is bool
            ? config['shopOpen'] as bool
            : true;

        final homeDeliveryEnabled =
            config['homeDeliveryEnabled'] is bool
                ? config['homeDeliveryEnabled'] as bool
                : true;

        final savedWelcome = config['welcomeMessage'];
        final welcomeMessage =
            savedWelcome is String && savedWelcome.trim().isNotEmpty
                ? savedWelcome.trim()
                : defaultWelcomeMessage;

        final availableItems =
            menuItems.where((item) => item.isAvailable).toList();

        final availableTotalItems = availableItems.fold<int>(
          0,
          (sum, item) => sum + (cart[item.id] ?? 0),
        );

        final availableTotalPrice = availableItems.fold<int>(
          0,
          (sum, item) =>
              sum + item.price * (cart[item.id] ?? 0),
        );

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 60,
            title: Row(
              children: [
                Image.asset(
                  'assets/images/owner-photo.jpg',
                  width: 42,
                  height: 42,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'ITI FAST FOOD BALA',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => showMessage('Notifications जल्द आएंगे'),
                icon: const Icon(Icons.notifications_none),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'Logout') {
                    await logout();
                  } else if (value == 'Prime' ||
                      value == 'Prime Plus') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CustomerSubscriptionPage(),
                      ),
                    );
                  } else if (value == 'My Order Status' ||
                      value == 'My Order History') {
                    openOrders();
                  } else if (value == 'Account Details') {
                    showMessage(
                      FirebaseAuth.instance.currentUser?.email ??
                          'Account जानकारी उपलब्ध नहीं है।',
                    );
                  } else {
                    showMessage('$value जल्द आएगा');
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'Account Details',
                    child: Text('Account Details'),
                  ),
                  PopupMenuItem(
                    value: 'My Order Status',
                    child: Text('My Order Status'),
                  ),
                  PopupMenuItem(
                    value: 'My Order History',
                    child: Text('My Order History'),
                  ),
                  PopupMenuItem(
                    value: 'Prime',
                    child: Text('Prime'),
                  ),
                  PopupMenuItem(
                    value: 'Prime Plus',
                    child: Text('Prime Plus'),
                  ),
                  PopupMenuItem(
                    value: 'Help & Support',
                    child: Text('Help & Support'),
                  ),
                  PopupMenuItem(
                    value: 'Logout',
                    child: Text('Logout'),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                color: Colors.red.shade50,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/hero-chef.png',
                        height: 145,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      welcomeMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          shopOpen ? Icons.check_circle : Icons.cancel,
                          color: shopOpen ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          shopOpen ? 'SHOP OPEN' : 'SHOP CLOSED',
                          style: TextStyle(
                            color: shopOpen ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Text('समय: शाम 4 बजे से रात 8 बजे तक'),
                    const SizedBox(height: 4),
                    Text(
                      homeDeliveryEnabled
                          ? 'Home Delivery उपलब्ध है'
                          : 'Home Delivery फिलहाल बंद है',
                      style: TextStyle(
                        color: homeDeliveryEnabled
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Our Food Menu',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: availableItems.isEmpty
                    ? const Center(
                        child: Text('अभी कोई Food Item उपलब्ध नहीं है।'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: availableItems.length,
                        itemBuilder: (context, index) {
                          final item = availableItems[index];
                          final quantity = cart[item.id] ?? 0;

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(9),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.asset(
                                      item.image,
                                      width: 88,
                                      height: 82,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '₹${item.price}',
                                          style: const TextStyle(
                                            color: Colors.red,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: quantity > 0
                                        ? () => changeQuantity(item.id, -1)
                                        : null,
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Text('$quantity'),
                                  IconButton(
                                    onPressed: () =>
                                        changeQuantity(item.id, 1),
                                    icon: const Icon(
                                      Icons.add_circle,
                                      color: Colors.red,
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
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: availableTotalItems > 0 && shopOpen
                      ? () {
                          final orderItems = availableItems
                              .where((item) => (cart[item.id] ?? 0) > 0)
                              .map(
                                (item) => {
                                  'id': item.id,
                                  'name': item.name,
                                  'price': item.price,
                                  'quantity': cart[item.id]!,
                                },
                              )
                              .toList();

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CheckoutPage(
                                totalItems: availableTotalItems,
                                totalPrice: availableTotalPrice,
                                items: orderItems,
                              ),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    !shopOpen
                        ? 'SHOP CLOSED'
                        : 'ORDER ($availableTotalItems Items) ₹$availableTotalPrice',
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
