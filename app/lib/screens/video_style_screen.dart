import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';

class VideoStyleScreen extends StatefulWidget {
  const VideoStyleScreen({super.key});

  @override
  State<VideoStyleScreen> createState() => _VideoStyleScreenState();
}

class _VideoStyleScreenState extends State<VideoStyleScreen> {
  String _videoType = 'Faceless';
  String _voiceType = 'AI Voice';
  String _length = '30 sec';
  String _language = 'Roman Urdu';
  String? _voiceSampleName;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await ApiClient.db.from('brand_settings').select('style').maybeSingle();
      final s = (row?['style'] as Map?)?.cast<String, dynamic>() ?? {};
      if (s['video_type'] != null) _videoType = '${s['video_type']}';
      if (s['voice_type'] != null) _voiceType = '${s['voice_type']}';
      if (s['length'] != null) _length = '${s['length']}';
      if (s['language'] != null) _language = '${s['language']}';
      if (s['voice_sample_name'] != null) _voiceSampleName = '${s['voice_sample_name']}';
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickVoiceSample() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (res != null && res.files.isNotEmpty) {
      setState(() => _voiceSampleName = res.files.first.name);
      ApiClient.toast(context, 'Selected 30-sec sample: ${res.files.first.name}');
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.db.from('brand_settings').upsert({
        'user_id': ApiClient.userId,
        'style': {
          'video_type': _videoType,
          'voice_type': _voiceType,
          'length': _length,
          'language': _language,
          'voice_sample_name': _voiceSampleName,
        },
      }, onConflict: 'user_id');
      ApiClient.toast(context, 'Video style saved!');
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _chipGroup(String title, List<String> options, String selected, ValueChanged<String> onSelect) {
    return Card3D(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final active = opt == selected;
              return ChoiceChip(
                label: Text(opt),
                selected: active,
                selectedColor: AppTheme.purple.withOpacity(0.6),
                onSelected: (_) => onSelect(opt),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Video Style Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _chipGroup('Video Type', AppConstants.videoTypes, _videoType, (v) => setState(() => _videoType = v)),
                _chipGroup('Voice Type', AppConstants.voiceTypes, _voiceType, (v) => setState(() => _voiceType = v)),
                if (_voiceType == 'My Clone Voice')
                  Card3D(
                    borderColor: AppTheme.cyan.withOpacity(0.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Upload 30-sec Voice Sample (Once)', style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(
                          _voiceSampleName == null
                              ? 'Abhi koi voice sample select nahi hua.'
                              : 'Saved sample: $_voiceSampleName',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _pickVoiceSample,
                          icon: const Icon(Icons.mic_rounded),
                          label: const Text('Choose Audio File (MP3/WAV/M4A)'),
                        ),
                      ],
                    ),
                  ),
                _chipGroup('Video Length', AppConstants.videoLengths, _length, (v) => setState(() => _length = v)),
                _chipGroup('Language', AppConstants.languages, _language, (v) => setState(() => _language = v)),
                const SizedBox(height: 8),
                GlowButton(label: 'Save Video Style', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
