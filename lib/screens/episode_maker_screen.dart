import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/app_storage.dart';
import '../services/pipeline_service.dart';
import '../theme/app_theme.dart';

class EpisodeMakerScreen extends StatefulWidget {
  final AppStorage storage;
  const EpisodeMakerScreen({super.key, required this.storage});

  @override
  State<EpisodeMakerScreen> createState() => _EpisodeMakerScreenState();
}

class _EpisodeMakerScreenState extends State<EpisodeMakerScreen> {
  late final PipelineService _pipeline;
  String? _videoPath;
  int _seconds = 60;
  bool _splitting = false;
  List<String> _outputs = [];

  @override
  void initState() {
    super.initState();
    _pipeline = PipelineService(widget.storage);
  }

  Future<void> _runSplit() async {
    if (_videoPath == null) return;
    setState(() => _splitting = true);
    try {
      final res = await _pipeline.splitIntoEpisodes(
        videoPath: _videoPath!,
        segmentSeconds: _seconds,
      );
      setState(() => _outputs = res);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _splitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Episode Maker',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final res = await FilePicker.platform.pickFiles(type: FileType.video);
              if (res != null && res.files.single.path != null) {
                setState(() => _videoPath = res.files.single.path);
              }
            },
            icon: const Icon(Icons.video_file, color: AppColors.orangeAccent),
            label: Text(_videoPath == null ? 'ဗီဒီယိုရှည် ရွေးချယ်ရန်' : _videoPath!.split('/').last),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            value: _seconds,
            dropdownColor: AppColors.card,
            decoration: const InputDecoration(
                labelText: 'တစ်ပိုင်းလျှင် ကြာချိန်', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 60, child: Text('၁ မိနစ် (TikTok Part)')),
              DropdownMenuItem(value: 180, child: Text('၃ မိနစ်')),
              DropdownMenuItem(value: 300, child: Text('၅ မိနစ်')),
              DropdownMenuItem(value: 600, child: Text('၁၀ မိနစ်')),
            ],
            onChanged: (v) => setState(() => _seconds = v ?? 60),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: (_videoPath == null || _splitting) ? null : _runSplit,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: _videoPath == null ? null : AppColors.primaryGradient,
                color: _videoPath == null ? AppColors.card : null,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(_splitting ? 'Splitting...' : 'Split into Episodes',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          ..._outputs.map(
            (p) => ListTile(
              title: Text(p.split('/').last),
              trailing: IconButton(
                icon: const Icon(Icons.share, color: AppColors.orangeAccent),
                onPressed: () => Share.shareXFiles([XFile(p)]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
