import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/store_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _loginRole = 'owner'; // 'owner' or 'customer'
  bool _ownerOtpMode = false;
  bool _otpSent = false;
  bool _busy = false;
  bool _showServerSettings = false;
  String? _debugOtpHint;

  final _ownerPhoneCtrl = TextEditingController();
  final _ownerPinCtrl = TextEditingController();
  final _ownerOtpCtrl = TextEditingController();
  final _ownerNewPinCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'বিল্লাল');
  final _storeCtrl = TextEditingController(text: 'বিল্লাল স্টোর');

  final _custPhoneCtrl = TextEditingController();
  final _custPinCtrl = TextEditingController();
  late final TextEditingController _serverCtrl;

  @override
  void initState() {
    super.initState();
    _serverCtrl = TextEditingController(
      text: context.read<StoreProvider>().serverUrl,
    );
  }

  @override
  void dispose() {
    _ownerPhoneCtrl.dispose();
    _ownerPinCtrl.dispose();
    _ownerOtpCtrl.dispose();
    _ownerNewPinCtrl.dispose();
    _nameCtrl.dispose();
    _storeCtrl.dispose();
    _custPhoneCtrl.dispose();
    _custPinCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _ownerLoginWithPin() async {
    setState(() => _busy = true);
    try {
      await context.read<StoreProvider>().ownerLoginWithPin(
            rawPhone: _ownerPhoneCtrl.text.trim(),
            pin: _ownerPinCtrl.text.trim(),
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

  Future<void> _sendOtp() async {
    setState(() => _busy = true);
    try {
      final debugOtp = await context
          .read<StoreProvider>()
          .requestOtp(_ownerPhoneCtrl.text.trim());
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _debugOtpHint = debugOtp;
        if (debugOtp != null && debugOtp.isNotEmpty) {
          _ownerOtpCtrl.text = debugOtp;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyAndSetPin() async {
    setState(() => _busy = true);
    try {
      await context.read<StoreProvider>().verifyOtp(
            rawPhone: _ownerPhoneCtrl.text.trim(),
            otp: _ownerOtpCtrl.text.trim(),
            pin: _ownerNewPinCtrl.text.trim(),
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

  Future<void> _customerLogin() async {
    setState(() => _busy = true);
    try {
      await context.read<StoreProvider>().customerLogin(
            rawPhone: _custPhoneCtrl.text.trim(),
            pin: _custPinCtrl.text.trim(),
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
    final themeChoice = provider.themeChoice;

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
                        colors: [themeChoice.primary, themeChoice.dark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          size: 52,
                          color: Colors.white,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'বিল্লাল স্টোর',
                          style: TextStyle(
                            fontSize: 27,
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
                  const SizedBox(height: 16),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'owner',
                        icon: Icon(Icons.store),
                        label: Text('দোকানদার (বিল্লাল)'),
                      ),
                      ButtonSegment(
                        value: 'customer',
                        icon: Icon(Icons.person),
                        label: Text('কাস্টমার লগইন'),
                      ),
                    ],
                    selected: {_loginRole},
                    onSelectionChanged: (val) =>
                        setState(() => _loginRole = val.first),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: _loginRole == 'owner'
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'বিল্লাল-এর PIN দিয়ে লগইন',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'PIN ছাড়া দোকানদারের অ্যাকাউন্টে কেউ ঢুকতে পারবে না। একবার লগইন করলেই হবে।',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _ownerPhoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'মোবাইল নম্বর',
                                    hintText: '017XXXXXXXX',
                                    prefixIcon: Icon(Icons.phone_android),
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (!_ownerOtpMode) ...[
                                  TextField(
                                    controller: _ownerPinCtrl,
                                    obscureText: true,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'গোপন PIN',
                                      hintText: '৪-৮ সংখ্যার PIN',
                                      prefixIcon: Icon(Icons.lock),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    onPressed:
                                        _busy ? null : _ownerLoginWithPin,
                                    icon: const Icon(Icons.login),
                                    label: const Text('PIN দিয়ে প্রবেশ করুন'),
                                  ),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => setState(() {
                                              _ownerOtpMode = true;
                                              _otpSent = false;
                                            }),
                                    child: const Text(
                                      'প্রথমবার PIN সেট / PIN ভুলে গেছেন?',
                                    ),
                                  ),
                                ] else ...[
                                  if (_otpSent) ...[
                                    TextField(
                                      controller: _ownerOtpCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: 'OTP কোড',
                                        helperText: _debugOtpHint != null
                                            ? 'কোড: $_debugOtpHint'
                                            : null,
                                        border: const OutlineInputBorder(),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: _ownerNewPinCtrl,
                                      obscureText: true,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'নতুন গোপন PIN সেট করুন',
                                        hintText: '৪-৮ সংখ্যার PIN',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: _nameCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'দোকানদারের নাম',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: _storeCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'দোকানের নাম',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      onPressed:
                                          _busy ? null : _verifyAndSetPin,
                                      child: const Text(
                                        'PIN সেট করে প্রবেশ করুন',
                                      ),
                                    ),
                                  ] else
                                    FilledButton(
                                      onPressed: _busy ? null : _sendOtp,
                                      child: const Text('OTP পাঠান'),
                                    ),
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => setState(
                                            () => _ownerOtpMode = false),
                                    child: const Text('PIN লগইনে ফিরে যান'),
                                  ),
                                ],
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'কাস্টমার লগইন',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'আপনার WhatsApp/Telegram নম্বর ও প্রাপ্ত ৪ সংখ্যার PIN দিয়ে একবার লগইন করুন।',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _custPhoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'WhatsApp / Telegram নম্বর',
                                    hintText: '01XXXXXXXXX',
                                    prefixIcon: Icon(Icons.phone),
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _custPinCtrl,
                                  obscureText: true,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'কাস্টমার PIN',
                                    hintText: '৪ সংখ্যার PIN',
                                    prefixIcon: Icon(Icons.pin),
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                FilledButton.icon(
                                  onPressed: _busy ? null : _customerLogin,
                                  icon: const Icon(Icons.verified_user),
                                  label: const Text('হিসাব দেখুন'),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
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
                                'সার্ভার ছাড়াই ফোনে ডেটা সেভ রাখুন (OTP: 1234)',
                              ),
                              value: provider.offlineMode,
                              onChanged: (val) async {
                                await provider.updateServerSettings(
                                  url: _serverCtrl.text,
                                  offline: val,
                                );
                              },
                            ),
                            TextField(
                              controller: _serverCtrl,
                              enabled: !provider.offlineMode,
                              decoration: const InputDecoration(
                                labelText: 'ক্লাউড সার্ভার URL',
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
