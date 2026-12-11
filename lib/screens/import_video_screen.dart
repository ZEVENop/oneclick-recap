import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/app_models.dart';
import '../services/app_storage.dart';
import '../services/pipeline_service.dart';
import '../theme/app_theme.dart';
import 'api_keys_screen.dart';
import 'pipeline_screen.dart';

class ImportVideoScreen extends StatefulWidget {
  final AppStorage storage;
  const ImportVideoScreen({super.key, required this.storage});

  @override
  State<ImportVideoScreen> createState() => _ImportVideoScreenState();
}

class _ImportVideoScreenState extends State<ImportVideoScreen> {
  final _nameCtrl = TextEditingController();
  late final PipelineService _pipeline;

  String? _videoPath;
  double _duration = 0;
  String _resolution = '';
  bool _hasAudio = true;
  bool _betterMode = false;
  bool _probing = false;

  @override
  void initState() {
    super.initState();
    _pipeline = PipelineService(widget.storage);
  }

  Future<void> _pickVideo() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.video);
    if (res == null || res.files.single.path == null) return;
    final path = res.files.single.path!;
    setState(() {
      _videoPath = path;
      _probing = true;
      if (_nameCtrl.text.isEmpty) {
        _nameCtrl.text = path.split('/').last.replaceAll(RegExp(r'\.[^.]+$'), '');
      }
    });
    final meta = await _pipeline.probeVideo(path);
    if (mounted) {
      setState(() {
        _duration = meta['duration'];
        _resolution = meta['resolution'];
        _hasAudio = meta['hasAudio'];
        _probing = false;
      });
    }
  }

  Future<void> _createProject() async {
    if (_videoPath == null) return;
    final proj = DubbingProject(
      id: const Uuid().v4(),
      name: _nameCtrl.text.trim().isEmpty ? 'Recap Project' : _nameCtrl.text.trim(),
      videoPath: _videoPath!,
      durationSec: _duration,
      resolution: _resolution.isEmpty ? '720 × 1280' : _resolution,
      hasAudio: _hasAudio,
      betterMode: _betterMode,
      importStatus: StepStatus.completed,
      transcriptionStatus: StepStatus.inProgress,
    );
    await widget.storage.saveProject(proj);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PipelineScreen(project: proj, storage: widget.storage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Import Video',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('VIDEO',
              style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _pickVideo,
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.orangeAccent.withOpacity(0.45), width: 1.2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.primaryGradient,
                    ),
                    child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _videoPath == null ? 'Select Video' : _videoPath!.split('/').last,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  const Text('MP4, MOV, MKV', style: TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _probing ? 'Reading...' : (_videoPath == null ? 'Waiting' : 'Ready'),
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _videoPath == null
                        ? 'Pick a video to see its details'
                        : '${(_duration ~/ 60)}:${(_duration.round() % 60).toString().padLeft(2, '0')} · $_resolution · ${_hasAudio ? "Audio" : "No Audio"}',
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('PROJECT NAME',
              style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              hintText: 'e.g. Action Movie Recap Ep 1',
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.redAccent.withOpacity(0.7)),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('⚡ Pro Mode (Auto AssemblyAI)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              value: _betterMode,
              activeColor: AppColors.orangeAccent,
              onChanged: (v) => setState(() => _betterMode = v),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('AssemblyAI key အရင်ထည့်ပါ · ',
                  style: TextStyle(color: AppColors.redAccent, fontSize: 13)),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ApiKeysScreen(storage: widget.storage)),
                ),
                child: const Text('Key ထည့်မယ် →',
                    style: TextStyle(
                        color: AppColors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _videoPath == null ? null : _createProject,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: _videoPath == null ? null : AppColors.primaryGradient,
                color: _videoPath == null ? AppColors.card : null,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  'Create Project',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _videoPath == null ? AppColors.textMuted : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
