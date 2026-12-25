import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  List<Map<String, dynamic>> _items = [];
  String _filter = 'all';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final dms = await ApiClient.db.from('dms').select().order('created_at', ascending: false).limit(20);
      final cmts = await ApiClient.db.from('comments').select().order('created_at', ascending: false).limit(20);
      final combined = <Map<String, dynamic>>[
        for (final r in List<Map<String, dynamic>>.from(dms)) {...r, '_kind': 'DM'},
        for (final r in List<Map<String, dynamic>>.from(cmts)) {...r, '_kind': 'Comment'},
      ];
      combined.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      if (mounted) setState(() => _items = combined);
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _analyzeNewMessage() async {
    final sender = TextEditingController();
    final msg = TextEditingController();
    String platform = 'instagram';
    String kind = 'dm';

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Smart Auto-Reply & Client/Offer Check'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: platform,
                  decoration: const InputDecoration(labelText: 'Platform'),
                  items: const [
                    DropdownMenuItem(value: 'instagram', child: Text('Instagram')),
                    DropdownMenuItem(value: 'facebook', child: Text('Facebook')),
                    DropdownMenuItem(value: 'tiktok', child: Text('TikTok')),
                    DropdownMenuItem(value: 'linkedin', child: Text('LinkedIn')),
                  ],
                  onChanged: (v) => setD(() => platform = v ?? 'instagram'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: kind,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'dm', child: Text('DM')),
                    DropdownMenuItem(value: 'comment', child: Text('Comment')),
                  ],
                  onChanged: (v) => setD(() => kind = v ?? 'dm'),
                ),
                const SizedBox(height: 8),
                TextField(controller: sender, decoration: const InputDecoration(labelText: 'Sender Name / Handle')),
                const SizedBox(height: 8),
                TextField(
                  controller: msg,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Message (paste DM/comment here)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Analyze & Reply')),
          ],
        ),
      ),
    );

    if (ok == true && msg.text.trim().isNotEmpty) {
      setState(() => _busy = true);
      try {
        final res = await ApiClient.post('engagement/analyze', {
          'platform': platform,
          'kind': kind,
          'sender': sender.text.trim().isEmpty ? 'Student User' : sender.text.trim(),
          'text': msg.text.trim(),
        });
        final tag = '${res['analysis']?['tag'] ?? 'general'}';
        if (tag == 'offer') {
          ApiClient.toast(context, 'OFFER AAYI HAI! Urgent Telegram alert bhej diya gaya.');
        } else if (tag == 'client') {
          ApiClient.toast(context, 'CLIENT DETECTED! Red badge lag gaya + Telegram alert.');
        } else {
          ApiClient.toast(context, 'Auto-reply draft generated!');
        }
        await _load();
      } catch (e) {
        ApiClient.toast(context, e, isError: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    sender.dispose();
    msg.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((x) => _filter == 'all' || x['tag'] == _filter).toList();
    final hasOffer = _items.any((x) => x['tag'] == 'offer');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox & Leads'),
        actions: [
          IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _analyzeNewMessage,
        icon: const Icon(Icons.smart_toy_rounded),
        label: const Text('Analyze DM / Comment'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (hasOffer)
            const Card3D(
              borderColor: AppTheme.amber,
              gradient: LinearGradient(colors: [Color(0xFF6B3F00), Color(0xFF3E1F00)]),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department_rounded, color: AppTheme.amber, size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Offer Aayi Hai, Check Karo! Niche filter me "Offers" dekhein aur reply final karein. Offer banau?',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final (id, label) in [('all', 'All'), ('client', 'Clients'), ('offer', 'Offers'), ('general', 'General')])
                ChoiceChip(
                  label: Text(label),
                  selected: _filter == id,
                  selectedColor: id == 'client'
                      ? AppTheme.red.withOpacity(0.55)
                      : (id == 'offer' ? AppTheme.amber.withOpacity(0.55) : AppTheme.purple.withOpacity(0.55)),
                  onSelected: (_) => setState(() => _filter = id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          if (!_busy && filtered.isEmpty)
            const Card3D(
              child: Text(
                'Is filter me koi message nahi hai. Niche button dabakar koi bhi DM ya Comment analyze + auto-reply test karein.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          for (final item in filtered) _buildInboxCard(item),
          const SizedBox(height: 70),
        ],
      ),
    );
  }

  Widget _buildInboxCard(Map<String, dynamic> item) {
    final tag = '${item['tag'] ?? 'general'}';
    final isClient = tag == 'client';
    final isOffer = tag == 'offer';
    final sender = '${item['sender_name'] ?? item['author_name'] ?? 'User'}';
    final text = '${item['message_text'] ?? item['comment_text'] ?? ''}';
    final reply = '${item['reply_text'] ?? ''}';

    return Card3D(
      borderColor: isClient ? AppTheme.red : (isOffer ? AppTheme.amber : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${item['_kind']} • ${'${item['platform'] ?? 'ig'}'.toUpperCase()}',
                style: const TextStyle(fontSize: 11.5, color: Colors.white70, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (isClient)
                const StatusPill(label: 'CLIENT', color: AppTheme.red, icon: Icons.work_rounded)
              else if (isOffer)
                const StatusPill(label: 'OFFER', color: AppTheme.amber, icon: Icons.bolt_rounded)
              else
                const StatusPill(label: 'GENERAL', color: AppTheme.cyan),
            ],
          ),
          const SizedBox(height: 6),
          Text(sender, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(height: 1.35)),
          if (reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('AI Auto-Reply: $reply', style: const TextStyle(fontSize: 12.5, color: Color(0xFFD1C4FF))),
            ),
          ],
        ],
      ),
    );
  }
}
