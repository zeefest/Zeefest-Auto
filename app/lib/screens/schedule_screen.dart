import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../widgets/ui_3d.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  Map<String, String> _sched = Map<String, String>.from(AppConstants.defaultSchedule);
  bool _loading = true;
  bool _saving = false;

  static const _items = [
    ('research', 'Research Start Time', Icons.search_rounded),
    ('approval', 'Ideas Approval Time', Icons.thumb_up_alt_rounded),
    ('discussion', 'Final Discussion Time', Icons.chat_bubble_rounded),
    ('post_from', 'Auto Post Window Start', Icons.schedule_send_rounded),
    ('post_to', 'Auto Post Window End', Icons.nightlight_round),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await ApiClient.db.from('schedules').select('data').maybeSingle();
      final d = (row?['data'] as Map?)?.cast<String, dynamic>();
      if (d != null) {
        for (final k in _sched.keys) {
          if (d[k] != null) _sched[k] = '${d[k]}';
        }
      }
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickTime(String key) async {
    final parts = (_sched[key] ?? '16:00').split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 16,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() => _sched[key] = '$hh:$mm');
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.db.from('schedules').upsert({
        'user_id': ApiClient.userId,
        'data': _sched,
      }, onConflict: 'user_id');
      ApiClient.toast(context, 'Schedule saved (Asia/Karachi)!');
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card3D(
                  child: Row(
                    children: [
                      Icon(Icons.public_rounded),
                      SizedBox(width: 10),
                      Text('Timezone: Asia/Karachi (PKT)', style: TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                for (final (key, label, icon) in _items)
                  Card3D(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(icon, color: Colors.white),
                      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: ActionChip(
                        label: Text(_sched[key] ?? '00:00', style: const TextStyle(fontWeight: FontWeight.w800)),
                        onPressed: () => _pickTime(key),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                GlowButton(label: 'Save Schedule', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
              ],
            ),
    );
  }
}
