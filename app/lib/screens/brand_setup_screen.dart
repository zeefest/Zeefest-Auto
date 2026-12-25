import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class BrandSetupScreen extends StatefulWidget {
  const BrandSetupScreen({super.key});

  @override
  State<BrandSetupScreen> createState() => _BrandSetupScreenState();
}

class _BrandSetupScreenState extends State<BrandSetupScreen> {
  final _brand = TextEditingController();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _niche = TextEditingController();
  final _audience = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _instagram = TextEditingController();
  Set<String> _topics = {'Student Help', 'Tech Tips'};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_brand, _name, _bio, _niche, _audience, _whatsapp, _email, _instagram]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final row = await ApiClient.db.from('brand_settings').select('data').maybeSingle();
      final d = (row?['data'] as Map?)?.cast<String, dynamic>() ?? {};
      _brand.text = '${d['brand_name'] ?? 'Zeefest Analytics'}';
      _name.text = '${d['user_name'] ?? ''}';
      _bio.text = '${d['bio'] ?? 'Student Problem Solver • Tech & Analytics Tips'}';
      _niche.text = '${d['niche'] ?? 'Student Problem Solver, Data Analytics, Tech'}';
      _audience.text = '${d['audience'] ?? 'Students, Freelancers & Business Owners'}';
      _whatsapp.text = '${d['whatsapp'] ?? ''}';
      _email.text = '${d['email'] ?? ''}';
      _instagram.text = '${d['instagram'] ?? ''}';
      final t = d['topics'];
      if (t is List && t.isNotEmpty) {
        _topics = t.map((e) => '$e').toSet();
      }
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.db.from('brand_settings').upsert({
        'user_id': ApiClient.userId,
        'data': {
          'brand_name': _brand.text.trim(),
          'user_name': _name.text.trim(),
          'bio': _bio.text.trim(),
          'niche': _niche.text.trim(),
          'audience': _audience.text.trim(),
          'whatsapp': _whatsapp.text.trim(),
          'email': _email.text.trim(),
          'instagram': _instagram.text.trim(),
          'topics': _topics.toList(),
        },
      }, onConflict: 'user_id');
      ApiClient.toast(context, 'Brand profile saved!');
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Brand Setup Wizard')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card3D(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Personal Brand', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 12),
                      TextField(controller: _brand, decoration: const InputDecoration(labelText: 'Personal Brand Name (e.g. Zeefest Analytics)')),
                      const SizedBox(height: 10),
                      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Your Name')),
                      const SizedBox(height: 10),
                      TextField(controller: _bio, maxLines: 2, decoration: const InputDecoration(labelText: 'Short Bio')),
                      const SizedBox(height: 10),
                      TextField(controller: _niche, decoration: const InputDecoration(labelText: 'Niche')),
                      const SizedBox(height: 10),
                      TextField(controller: _audience, decoration: const InputDecoration(labelText: 'Target Audience')),
                    ],
                  ),
                ),
                Card3D(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Video Topics (Multi-Select)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppConstants.videoTopics.map((topic) {
                          final selected = _topics.contains(topic);
                          return FilterChip(
                            label: Text(topic),
                            selected: selected,
                            selectedColor: AppTheme.purple.withOpacity(0.55),
                            onSelected: (v) {
                              setState(() {
                                if (v) {
                                  _topics.add(topic);
                                } else {
                                  _topics.remove(topic);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                Card3D(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Contacts', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 12),
                      TextField(controller: _whatsapp, decoration: const InputDecoration(labelText: 'WhatsApp Number')),
                      const SizedBox(height: 10),
                      TextField(controller: _email, decoration: const InputDecoration(labelText: 'Contact Email')),
                      const SizedBox(height: 10),
                      TextField(controller: _instagram, decoration: const InputDecoration(labelText: 'Instagram Handle (@...)')),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                GlowButton(label: 'Save Brand Profile', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
