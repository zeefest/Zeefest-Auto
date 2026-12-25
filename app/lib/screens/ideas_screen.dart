import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class IdeasScreen extends StatefulWidget {
  final VoidCallback? onQueuedVideo;
  const IdeasScreen({super.key, this.onQueuedVideo});

  @override
  State<IdeasScreen> createState() => _IdeasScreenState();
}

class _IdeasScreenState extends State<IdeasScreen> {
  List<Map<String, dynamic>> _ideas = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _busy = true);
    try {
      final rows = await ApiClient.db
          .from('ideas')
          .select()
          .neq('status', 'rejected')
          .order('created_at', ascending: false)
          .limit(6);
      if (mounted) {
        setState(() => _ideas = List<Map<String, dynamic>>.from(rows));
      }
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateIdeas() async {
    setState(() => _busy = true);
    try {
      await ApiClient.post('ideas');
      ApiClient.toast(context, '3 naye trending ideas ready hain!');
      await _refresh();
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approveAndQueue(Map<String, dynamic> idea) async {
    setState(() => _busy = true);
    try {
      await ApiClient.post('video/queue', {'idea_id': idea['id']});
      ApiClient.toast(context, 'Approved & sent to Video Review!');
      await _refresh();
      widget.onQueuedVideo?.call();
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(Map<String, dynamic> idea) async {
    try {
      await ApiClient.db.from('ideas').update({'status': 'rejected'}).eq('id', idea['id']);
      await _refresh();
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    }
  }

  Future<void> _editDialog(Map<String, dynamic> idea) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Aisa Aisa Karo (AI Edit)'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'e.g. Hook zyada funny karo aur length 30 sec rakho...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apply AI Edit')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() => _busy = true);
      try {
        await ApiClient.post('edit', {'id': idea['id'], 'note': ctrl.text.trim()});
        ApiClient.toast(context, 'Idea updated by AI!');
        await _refresh();
      } catch (e) {
        ApiClient.toast(context, e, isError: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today’s 3 Ideas'),
        actions: [
          IconButton(onPressed: _busy ? null : _refresh, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GlowButton(
            label: 'Get 3 New Trending Ideas',
            icon: Icons.auto_awesome_rounded,
            loading: _busy,
            onPressed: _generateIdeas,
          ),
          const SizedBox(height: 16),
          if (!_busy && _ideas.isEmpty)
            const Card3D(
              child: Text(
                'Pehle My Keys me apni FREE Gemini API Key save karein, phir upar button daba kar 3 trending ideas generate karein.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ),
          for (final item in _ideas) _buildIdeaCard(item),
        ],
      ),
    );
  }

  Widget _buildIdeaCard(Map<String, dynamic> item) {
    final data = (item['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final status = '${item['status'] ?? 'pending'}';
    final approved = status == 'approved';

    return Card3D(
      borderColor: approved ? AppTheme.green.withOpacity(0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${data['title'] ?? 'Untitled Idea'}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              StatusPill(
                label: status.toUpperCase(),
                color: approved ? AppTheme.green : AppTheme.amber,
              ),
            ],
          ),
          if (data['hook'] != null) ...[
            const SizedBox(height: 8),
            Text('Hook: ${data['hook']}', style: const TextStyle(color: AppTheme.cyan, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 8),
          SelectableText('${data['script'] ?? ''}', style: const TextStyle(height: 1.38)),
          const SizedBox(height: 10),
          Text('${data['caption'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Text('${data['hashtags'] ?? ''}', style: const TextStyle(color: Color(0xFFB5A8FF), fontSize: 12.5)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.green, foregroundColor: Colors.black),
                onPressed: _busy ? null : () => _approveAndQueue(item),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Approve & Queue'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _editDialog(item),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppTheme.red),
                onPressed: _busy ? null : () => _reject(item),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Reject'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
