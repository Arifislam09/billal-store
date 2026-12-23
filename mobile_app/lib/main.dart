import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/customer_portal_screen.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/store_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => StoreProvider()..initialize(),
      child: const BillalStoreApp(),
    ),
  );
}

class BillalStoreApp extends StatelessWidget {
  const BillalStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final themeChoice = provider.themeChoice;

    return MaterialApp(
      title: 'বিল্লাল স্টোর',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: themeChoice.primary,
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        appBarTheme: AppBarTheme(
          backgroundColor: themeChoice.primary,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: !provider.initialized
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : !provider.isLoggedIn
              ? const LoginScreen()
              : provider.role == 'customer'
                  ? const CustomerPortalScreen()
                  : const HomeShell(),
    );
  }
}
