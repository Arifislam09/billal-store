import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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

    return MaterialApp(
      title: 'বিল্লাল স্টোর',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F766E),
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: !provider.initialized
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : provider.isLoggedIn
              ? const HomeShell()
              : const LoginScreen(),
    );
  }
}
