import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class VideoReviewScreen extends StatefulWidget {
  const VideoReviewScreen({super.key});

  @override
  State<VideoReviewScreen> createState() => _VideoReviewScreenState();
}

class _VideoReviewScreenState extends State<VideoReviewScreen> {
  List<Map<String, dynamic>> _videos = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final rows = await ApiClient.db.from('videos').select().order('created_at', ascending: false).limit(10);
      if (mounted) setState(() => _videos = List<Map<String, dynamic>>.from(rows));
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finalApprove(Map<String, dynamic> video) async {
    setState(() => _busy = true);
    try {
      await ApiClient.db.from('videos').update({'status': 'final_approved'}).eq('id', video['id']);
      await ApiClient.post('post/schedule', {
        'video_id': video['id'],
        'platforms': ['instagram', 'facebook', 'tiktok', 'linkedin'],
      });
      ApiClient.toast(context, 'Final Approved & queued for posting window!');
      await _load();
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(Map<String, dynamic> video) async {
    await ApiClient.db.from('videos').update({'status': 'rejected'}).eq('id', video['id']);
    await _load();
  }

  Future<void> _getAiSuggestions(Map<String, dynamic> video) async {
    final data = (video['data'] as Map?)?.cast<String, dynamic>() ?? {};
    setState(() => _busy = true);
    try {
      final res = await ApiClient.post('video/suggest', {
        'caption': '${data['caption'] ?? ''}',
        'hashtags': '${data['hashtags'] ?? ''}',
      });
      await ApiClient.db
          .from('videos')
          .update({'ai_suggestions': res['suggestions'] ?? []})
          .eq('id', video['id']);
      ApiClient.toast(context, 'Fresh AI reach suggestions added!');
      await _load();
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Review'),
        actions: [IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (!_busy && _videos.isEmpty)
            const Card3D(
              child: Text(
                'Abhi koi video review queue me nahi hai. Ideas tab se kisi idea ko "Approve & Queue" karein.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          for (final v in _videos) _buildVideoCard(v),
        ],
      ),
    );
  }

  Widget _buildVideoCard(Map<String, dynamic> v) {
    final d = (v['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final suggestions = (v['ai_suggestions'] as List?) ?? [];
    final status = '${v['status'] ?? 'ready_for_review'}';
    final approved = status == 'final_approved';

    return Card3D(
      borderColor: approved ? AppTheme.green.withOpacity(0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview banner
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_circle_fill_rounded, size: 52, color: Colors.white),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${d['title'] ?? 'Untitled Reel'}',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                Text(
                  'Pexels: ${d['visual_query'] ?? 'vertical reel'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              StatusPill(
                label: status.replaceAll('_', ' ').toUpperCase(),
                color: approved ? AppTheme.green : (status == 'rejected' ? AppTheme.red : AppTheme.cyan),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _busy ? null : () => _getAiSuggestions(v),
                icon: const Icon(Icons.tips_and_updates_rounded, size: 16),
                label: const Text('AI Tips'),
              ),
            ],
          ),
          Text('${d['caption'] ?? ''}', style: const TextStyle(fontSize: 13.5)),
          const SizedBox(height: 6),
          Text('${d['hashtags'] ?? ''}', style: const TextStyle(color: Color(0xFFB5A8FF), fontSize: 12.5)),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.amber.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.amber.withOpacity(0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AI Reach Suggestions:', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.amber, fontSize: 12)),
                  const SizedBox(height: 4),
                  for (final s in suggestions) Text('• $s', style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppTheme.green, foregroundColor: Colors.black),
                  onPressed: _busy ? null : () => _finalApprove(v),
                  icon: const Icon(Icons.verified_rounded, size: 18),
                  label: const Text('Final Approve'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.red),
                onPressed: _busy ? null : () => _reject(v),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Reject'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
