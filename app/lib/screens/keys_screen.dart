import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class KeysScreen extends StatefulWidget {
  const KeysScreen({super.key});

  @override
  State<KeysScreen> createState() => _KeysScreenState();
}

class _KeysScreenState extends State<KeysScreen> {
  final Map<String, TextEditingController> _controllers = {
    for (final k in AppConstants.keyDefinitions) k['id']!: TextEditingController(),
  };
  Map<String, dynamic> _status = {};
  bool _checking = false;
  String? _savingKey;

  @override
  void initState() {
    super.initState();
    _checkAll();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _checkAll() async {
    setState(() => _checking = true);
    try {
      final res = await ApiClient.post('status');
      if (mounted) setState(() => _status = res);
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _saveOne(String name) async {
    final val = _controllers[name]!.text.trim();
    if (val.isEmpty) {
      ApiClient.toast(context, 'Pehle key paste karein.', isError: true);
      return;
    }
    setState(() => _savingKey = name);
    try {
      final res = await ApiClient.post('keys', {'name': name, 'value': val});
      final ok = res['connected'] == true;
      setState(() => _status[name] = ok);
      _controllers[name]!.clear();
      ApiClient.toast(context, ok ? '$name Connected (Encrypted)!' : '$name saved, status check Red.', isError: !ok);
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _savingKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Keys Vault'),
        actions: [
          IconButton(
            tooltip: 'Test all keys',
            onPressed: _checking ? null : _checkAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card3D(
            gradient: AppTheme.heroGradient,
            child: Row(
              children: [
                Icon(Icons.shield_rounded, color: Colors.white, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sab API keys encrypted hokar aapke apne Supabase database me save hoti hain. Green = Connected, Red = Not Connected.',
                    style: TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          if (_checking) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          for (final def in AppConstants.keyDefinitions)
            _buildKeyCard(def['id']!, def['label']!, def['hint']!),
        ],
      ),
    );
  }

  Widget _buildKeyCard(String id, String label, String hint) {
    final connected = _status[id] == true;
    final busy = _savingKey == id;
    return Card3D(
      borderColor: connected ? AppTheme.green.withOpacity(0.55) : AppTheme.red.withOpacity(0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
              StatusPill(
                label: connected ? 'Connected' : 'Not Connected',
                color: connected ? AppTheme.green : AppTheme.red,
                icon: connected ? Icons.check_circle : Icons.error_outline,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controllers[id],
                  obscureText: true,
                  decoration: InputDecoration(hintText: hint),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: busy ? null : () => _saveOne(id),
                icon: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
