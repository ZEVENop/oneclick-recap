import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_models.dart';
import '../services/app_storage.dart';
import '../services/pipeline_service.dart';
import '../theme/app_theme.dart';

class PipelineScreen extends StatefulWidget {
  final DubbingProject project;
  final AppStorage storage;
  const PipelineScreen({super.key, required this.project, required this.storage});

  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  late final PipelineService _pipeline;
  bool _busy = false;
  double _stepProgress = 0.0;
  String _stepLabel = '';

  @override
  void initState() {
    super.initState();
    _pipeline = PipelineService(widget.storage);
  }

  Future<void> _runStep2Transcription() async {
    setState(() {
      _busy = true;
      widget.project.transcriptionStatus = StepStatus.inProgress;
      _stepProgress = 0.1;
      _stepLabel = 'Extracting audio';
    });
    try {
      final text = await _pipeline.runTranscription(
        project: widget.project,
        onProgress: (p, l) => setState(() {
          _stepProgress = p;
          _stepLabel = l;
        }),
      );
      setState(() {
        widget.project.transcriptText = text;
        widget.project.transcriptionStatus = StepStatus.completed;
        widget.project.translationStatus = StepStatus.inProgress;
      });
      await widget.storage.saveProject(widget.project);
    } catch (e) {
      _showErr(e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _runStep3Translation() async {
    setState(() {
      _busy = true;
      _stepProgress = 0.2;
      _stepLabel = 'Translating with Gemini Key Pool...';
    });
    try {
      final script = await _pipeline.runTranslationWithKeyPool(
        transcript: widget.project.transcriptText,
        onProgress: (p, l) => setState(() {
          _stepProgress = p;
          _stepLabel = l;
        }),
      );
      setState(() {
        widget.project.translatedScript = script;
        widget.project.translationStatus = StepStatus.completed;
        widget.project.voiceOverStatus = StepStatus.inProgress;
      });
      await widget.storage.saveProject(widget.project);
    } catch (e) {
      _showErr(e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _runStep4VoiceOver() async {
    setState(() {
      _busy = true;
      _stepProgress = 0.2;
      _stepLabel = 'Generating Voice Over...';
    });
    try {
      final audioPath = await _pipeline.runVoiceOver(
        project: widget.project,
        onProgress: (p, l) => setState(() {
          _stepProgress = p;
          _stepLabel = l;
        }),
      );
      setState(() {
        widget.project.mergedAudioPath = audioPath;
        widget.project.voiceOverStatus = StepStatus.completed;
        widget.project.renderStatus = StepStatus.inProgress;
      });
      await widget.storage.saveProject(widget.project);
    } catch (e) {
      _showErr(e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _runStep5Render() async {
    setState(() {
      _busy = true;
      _stepProgress = 0.2;
      _stepLabel = 'Rendering on this device...';
    });
    try {
      final outPath = await _pipeline.runRender(
        project: widget.project,
        onProgress: (p, l) => setState(() {
          _stepProgress = p;
          _stepLabel = l;
        }),
      );
      setState(() {
        widget.project.renderedOutputs = [outPath];
        widget.project.renderStatus = StepStatus.completed;
      });
      await widget.storage.saveProject(widget.project);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ဗီဒီယို ထုတ်လုပ်မှု ပြီးဆုံးပါပြီ!')),
        );
      }
    } catch (e) {
      _showErr(e.toString());
    } finally {
      setState(() => _busy = false);
    }
  }

  void _showErr(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _statusPill(StepStatus status) {
    if (status == StepStatus.completed) {
      return _pill('Completed', const Color(0xFF0F291E), AppColors.greenReady);
    }
    if (status == StepStatus.inProgress) {
      return _pill('• In Progress', const Color(0xFF10223E), AppColors.blueProgress);
    }
    return _pill('Locked', Colors.white.withOpacity(0.06), AppColors.textMuted);
  }

  Widget _pill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _stepCard({
    required int stepNum,
    required String title,
    required StepStatus status,
    String? badge,
    Widget? extra,
    VoidCallback? onTap,
  }) {
    final isDone = status == StepStatus.completed;
    final isActive = status == StepStatus.inProgress;

    return GestureDetector(
      onTap: (_busy || status == StepStatus.locked) ? null : onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isActive ? AppColors.orangeAccent.withOpacity(0.55) : AppColors.cardBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isDone ? AppColors.primaryGradient : null,
                    color: isDone ? null : Colors.white.withOpacity(0.06),
                    border: isActive ? Border.all(color: AppColors.redAccent, width: 2.5) : null,
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check, color: Colors.white, size: 22)
                        : (isActive
                            ? Text('$stepNum',
                                style: const TextStyle(
                                    color: AppColors.redAccent, fontWeight: FontWeight.bold))
                            : const Icon(Icons.lock_outline, color: AppColors.textMuted, size: 18)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                if (badge != null) ...[
                  _pill(badge, AppColors.redAccent.withOpacity(0.18), AppColors.redAccent),
                  const SizedBox(width: 8),
                ],
                _statusPill(status),
              ],
            ),
            if (extra != null) ...[
              const SizedBox(height: 12),
              extra,
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    return AmbientScaffold(
      showBack: true,
      appBarTitle: Text(p.name,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _stepCard(
            stepNum: 1,
            title: 'Video Import',
            status: p.importStatus,
            extra: Wrap(
              spacing: 8,
              children: [
                _pill(p.formattedDuration, Colors.white.withOpacity(0.07), AppColors.textMuted),
                _pill(p.resolution, Colors.white.withOpacity(0.07), AppColors.textMuted),
                _pill(p.hasAudio ? 'Audio' : 'Silent', Colors.white.withOpacity(0.07), AppColors.textMuted),
              ],
            ),
          ),
          _stepCard(
            stepNum: 2,
            title: 'Transcription',
            status: p.transcriptionStatus,
            onTap: _runStep2Transcription,
            extra: p.transcriptionStatus == StepStatus.inProgress
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _busy ? _stepProgress : 0.0,
                          minHeight: 7,
                          backgroundColor: Colors.white12,
                          color: AppColors.orangeAccent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _busy ? _stepLabel : 'Tap here to start AssemblyAI transcription',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  )
                : null,
          ),
          _stepCard(
            stepNum: 3,
            title: 'Translation',
            status: p.translationStatus,
            onTap: _runStep3Translation,
            extra: p.translationStatus == StepStatus.inProgress
                ? const Text('Tap to translate & recap via Gemini Key Pool',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13))
                : null,
          ),
          _stepCard(
            stepNum: 4,
            title: 'Voice Over',
            status: p.voiceOverStatus,
            badge: '${VoiceOption.presets.length} voices',
            onTap: _runStep4VoiceOver,
            extra: p.voiceOverStatus != StepStatus.locked
                ? DropdownButtonFormField<String>(
                    value: p.selectedVoiceId,
                    dropdownColor: AppColors.card,
                    decoration: const InputDecoration(
                        labelText: 'Select Voice', border: OutlineInputBorder()),
                    items: VoiceOption.presets
                        .map((v) => DropdownMenuItem(value: v.id, child: Text(v.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => p.selectedVoiceId = v);
                    },
                  )
                : null,
          ),
          _stepCard(
            stepNum: 5,
            title: 'Render',
            status: p.renderStatus,
            onTap: _runStep5Render,
            extra: p.renderedOutputs.isNotEmpty
                ? OutlinedButton.icon(
                    onPressed: () => Share.shareXFiles([XFile(p.renderedOutputs.first)]),
                    icon: const Icon(Icons.share, color: AppColors.orangeAccent),
                    label: const Text('Share Rendered Video'),
                  )
                : (p.renderStatus == StepStatus.inProgress
                    ? const Text('Tap to render final video on this device',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13))
                    : null),
          ),
        ],
      ),
    );
  }
}
