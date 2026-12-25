import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Map<String, dynamic>? _summary;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final res = await ApiClient.get('reports/summary');
      if (mounted) setState(() => _summary = res);
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = (_summary?['counts'] as Map?)?.cast<String, dynamic>() ?? {};
    final nextTip = '${_summary?['next_suggestion'] ?? 'Consistent reels + strong Roman Urdu hooks post karein.'}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Growth'),
        actions: [IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _kpi('Total Ideas', '${counts['ideas'] ?? 0}', Icons.lightbulb_rounded, AppTheme.cyan),
              _kpi('Approved', '${counts['approved_ideas'] ?? 0}', Icons.verified_rounded, AppTheme.green),
              _kpi('Videos Queued', '${counts['videos'] ?? 0}', Icons.video_collection_rounded, AppTheme.purple),
              _kpi('Posts Scheduled', '${counts['posts'] ?? 0}', Icons.schedule_send_rounded, AppTheme.blue),
              _kpi('Client Leads', '${counts['clients'] ?? 0}', Icons.work_rounded, AppTheme.red),
              _kpi('Offers Detected', '${counts['offers'] ?? 0}', Icons.local_fire_department_rounded, AppTheme.amber),
            ],
          ),
          const SizedBox(height: 16),
          Card3D(
            gradient: AppTheme.heroGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_graph_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('AI Next Suggestion', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(nextTip, style: const TextStyle(height: 1.4, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpi(String label, String value, IconData icon, Color color) {
    return Card3D(
      margin: EdgeInsets.zero,
      borderColor: color.withOpacity(0.45),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}
