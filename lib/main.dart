import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MikrotikVoucherApp());
}

class MikrotikVoucherApp extends StatelessWidget {
  const MikrotikVoucherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MikroTik Vouchers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const VoucherHomePage(),
    );
  }
}

class VoucherHomePage extends StatefulWidget {
  const VoucherHomePage({super.key});

  @override
  State<VoucherHomePage> createState() => _VoucherHomePageState();
}

class _VoucherHomePageState extends State<VoucherHomePage> {
  final TextEditingController _serverController =
      TextEditingController(text: 'http://192.168.88.1:8000');
  final TextEditingController _profileController =
      TextEditingController(text: 'default');

  String _status = 'جاهز للاتصال';
  String? _voucherCode;
  bool _loading = false;

  Future<void> _generateVoucher() async {
    final baseUrl = _serverController.text.trim().replaceAll(RegExp(r'/+$'), '');
    final profile = _profileController.text.trim();

    if (baseUrl.isEmpty) {
      setState(() => _status = 'أدخل رابط الخادم أولاً');
      return;
    }

    setState(() {
      _loading = true;
      _status = 'جاري إنشاء الكرت...';
    });

    try {
      final uri = Uri.parse('$baseUrl/vouchers/generate');
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'profile': profile}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        final code = data is Map
            ? (data['code'] ?? data['voucher'] ?? response.body).toString()
            : response.body;
        setState(() {
          _voucherCode = code;
          _status = 'تم إنشاء الكرت بنجاح';
        });
      } else {
        setState(() {
          _status = 'فشل الطلب (${response.statusCode})';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'تعذر الاتصال: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  void dispose() {
    _serverController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MikroTik Vouchers')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _serverController,
              decoration: const InputDecoration(
                labelText: 'رابط الخادم (API URL)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _profileController,
              decoration: const InputDecoration(
                labelText: 'الباقة (Profile)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _generateVoucher,
              child: Text(_loading ? 'جاري التنفيذ...' : 'إنشاء كرت'),
            ),
            const SizedBox(height: 20),
            Text('الحالة: $_status'),
            if (_voucherCode != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                'الكرت: $_voucherCode',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
