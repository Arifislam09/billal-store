import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/store_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'বিল্লাল');
  final _storeCtrl = TextEditingController(text: 'বিল্লাল স্টোর');
  late final TextEditingController _serverCtrl;

  bool _otpSent = false;
  bool _busy = false;
  bool _showServerSettings = false;
  String? _debugOtpHint;

  @override
  void initState() {
    super.initState();
    final provider = context.read<StoreProvider>();
    _serverCtrl = TextEditingController(text: provider.serverUrl);
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
    _storeCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _busy = true);
    try {
      final provider = context.read<StoreProvider>();
      final debugOtp = await provider.requestOtp(_phoneCtrl.text.trim());
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _debugOtpHint = debugOtp;
        if (debugOtp != null && debugOtp.isNotEmpty) {
          _otpCtrl.text = debugOtp;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            debugOtp != null
                ? 'OTP পাঠানো হয়েছে (কোড: $debugOtp)'
                : 'আপনার মোবাইলে OTP পাঠানো হয়েছে',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyAndLogin() async {
    setState(() => _busy = true);
    try {
      await context.read<StoreProvider>().verifyOtp(
            rawPhone: _phoneCtrl.text.trim(),
            otp: _otpCtrl.text.trim(),
            name: _nameCtrl.text.trim(),
            storeName: _storeCtrl.text.trim(),
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StoreProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          provider.themeChoice.primary,
                          provider.themeChoice.dark,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          size: 56,
                          color: Colors.white,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'বিল্লাল স্টোর',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'চা, বিড়ি, সিগারেট, পান ও বিস্কুটের বাকির খাতা',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'মোবাইল নম্বর দিয়ে লগইন করুন',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            enabled: !_otpSent,
                            decoration: const InputDecoration(
                              labelText: 'মোবাইল নম্বর',
                              hintText: '017XXXXXXXX',
                              prefixIcon: Icon(Icons.phone_android),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'OTP কোড',
                                hintText: '৪ সংখ্যার কোড',
                                helperText: _debugOtpHint != null
                                    ? 'টেস্ট/ডেমো OTP: $_debugOtpHint'
                                    : null,
                                prefixIcon: const Icon(Icons.lock_outline),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'দোকানদারের নাম',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _storeCtrl,
                              decoration: const InputDecoration(
                                labelText: 'দোকানের নাম',
                                prefixIcon: Icon(Icons.store_outlined),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : (_otpSent ? _verifyAndLogin : _sendOtp),
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    _otpSent
                                        ? Icons.verified_user
                                        : Icons.sms_outlined,
                                  ),
                            label: Text(
                              _otpSent ? 'যাচাই করে প্রবেশ করুন' : 'OTP পাঠান',
                              style: const TextStyle(fontSize: 16),
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                          if (_otpSent)
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() => _otpSent = false),
                              child: const Text('নম্বর পরিবর্তন করুন'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _showServerSettings = !_showServerSettings,
                    ),
                    icon: const Icon(Icons.settings_ethernet),
                    label: Text(
                      _showServerSettings
                          ? 'সার্ভার সেটিংস লুকান'
                          : 'সার্ভার URL / অফলাইন মোড সেটিংস',
                    ),
                  ),
                  if (_showServerSettings)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('অফলাইন / ডেমো মোড'),
                              subtitle: const Text(
                                'সার্ভার ছাড়াই ফোনে সব ডেটা সেভ রাখুন (OTP: 1234)',
                              ),
                              value: provider.offlineMode,
                              onChanged: (val) async {
                                await provider.updateServerSettings(
                                  url: _serverCtrl.text,
                                  offline: val,
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _serverCtrl,
                              enabled: !provider.offlineMode,
                              decoration: const InputDecoration(
                                labelText: 'ক্লাউড সার্ভার URL',
                                hintText: 'https://your-server.com',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: () async {
                                await provider.updateServerSettings(
                                  url: _serverCtrl.text,
                                  offline: provider.offlineMode,
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('সার্ভার সেটিংস সেভ হয়েছে'),
                                  ),
                                );
                              },
                              child: const Text('সার্ভার URL সেভ করুন'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
