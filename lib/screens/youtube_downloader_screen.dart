import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/app_models.dart';
import '../services/app_storage.dart';
import '../services/pipeline_service.dart';
import '../theme/app_theme.dart';
import 'pipeline_screen.dart';

class YouTubeDownloaderScreen extends StatefulWidget {
  final AppStorage storage;
  const YouTubeDownloaderScreen({super.key, required this.storage});

  @override
  State<YouTubeDownloaderScreen> createState() => _YouTubeDownloaderScreenState();
}

class _YouTubeDownloaderScreenState extends State<YouTubeDownloaderScreen> {
  final _urlCtrl = TextEditingController();
  final _yt = YoutubeExplode();
  late final PipelineService _pipeline;

  Video? _videoInfo;
  bool _fetching = false;
  bool _downloading = false;
  double _progress = 0.0;
  String _status = '';
  String? _downloadedPath;
  bool _audioOnly = false;

  @override
  void initState() {
    super.initState();
    _pipeline = PipelineService(widget.storage);
  }

  @override
  void dispose() {
    _yt.close();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchInfo() async {
    final raw = _urlCtrl.text.trim();
    if (raw.isEmpty) return;
    setState(() {
      _fetching = true;
      _videoInfo = null;
      _downloadedPath = null;
      _status = 'YouTube ဗီဒီယို အချက်အလက် ရှာနေသည်...';
    });
    try {
      final info = await _yt.videos.get(raw);
      if (mounted) {
        setState(() {
          _videoInfo = info;
          _status = 'တွေ့ရှိပြီးပါပြီ';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'Link မမှန်ပါ (သို့) ရှာမတွေ့ပါ: $e');
      }
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  Future<void> _download() async {
    if (_videoInfo == null) return;
    setState(() {
      _downloading = true;
      _progress = 0.0;
      _status = 'Stream ရယူနေသည်...';
    });
    try {
      final manifest = await _yt.videos.streamsClient.getManifest(_videoInfo!.id);
      final StreamInfo streamInfo = _audioOnly
          ? manifest.audioOnly.withHighestBitrate()
          : manifest.muxed.withHighestBitrate();

      final dir = await widget.storage.getRenderDir();
      final safeName = _videoInfo!.title
          .replaceAll(RegExp(r'[^a-zA-Z0-9\u1000-\u109F\s_-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');
      final ext = _audioOnly ? 'm4a' : 'mp4';
      final fileName = '${safeName.isEmpty ? _videoInfo!.id.value : safeName}.$ext';
      final outFile = File('${dir.path}/$fileName');

      final stream = _yt.videos.streamsClient.get(streamInfo);
      final sink = outFile.openWrite();
      final totalBytes = streamInfo.size.totalBytes;
      int received = 0;

      await for (final chunk in stream) {
        received += chunk.length;
        sink.add(chunk);
        if (totalBytes > 0 && mounted) {
          setState(() {
            _progress = (received / totalBytes).clamp(0.0, 1.0);
            _status = 'Downloading... ${(_progress * 100).round()}%';
          });
        }
      }
      await sink.flush();
      await sink.close();

      if (mounted) {
        setState(() {
          _downloadedPath = outFile.path;
          _progress = 1.0;
          _status = 'Download ပြီးဆုံးပါပြီ!';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = 'Download အမှား: $e');
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _sendToDubbing() async {
    if (_downloadedPath == null || _videoInfo == null) return;
    final meta = await _pipeline.probeVideo(_downloadedPath!);
    final proj = DubbingProject(
      id: const Uuid().v4(),
      name: _videoInfo!.title,
      videoPath: _downloadedPath!,
      durationSec: meta['duration'],
      resolution: meta['resolution'],
      hasAudio: meta['hasAudio'],
      importStatus: StepStatus.completed,
      transcriptionStatus: StepStatus.inProgress,
    );
    await widget.storage.saveProject(proj);
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PipelineScreen(project: proj, storage: widget.storage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('YouTube Downloader',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('YOUTUBE LINK',
              style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlCtrl,
                  decoration: InputDecoration(
                    hintText: 'https://youtu.be/...',
                    filled: true,
                    fillColor: AppColors.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _fetching ? null : _fetchInfo,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _fetching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Fetch',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'မှတ်ချက် — ကိုယ်ပိုင်ဗီဒီယို သို့မဟုတ် ခွင့်ပြုချက်/Creative Commons ရှိသော ဗီဒီယိုများအတွက်သာ အသုံးပြုပါ။',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          if (_videoInfo != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _videoInfo!.thumbnails.highResUrl,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(_videoInfo!.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    '${_videoInfo!.author} · ${_videoInfo!.duration?.toString().split('.').first ?? ''}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Audio Only (အသံဖိုင်သီးသန့်)'),
                    value: _audioOnly,
                    activeColor: AppColors.orangeAccent,
                    onChanged: (v) => setState(() => _audioOnly = v),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _downloading ? null : _download,
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          _downloading ? 'Downloading...' : 'Download Now',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_status.isNotEmpty) ...[
            const SizedBox(height: 14),
            if (_downloading)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 7,
                  backgroundColor: Colors.white12,
                  color: AppColors.orangeAccent,
                ),
              ),
            const SizedBox(height: 8),
            Text(_status, style: const TextStyle(color: AppColors.orangeAccent, fontSize: 13)),
          ],
          if (_downloadedPath != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                if (!_audioOnly)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sendToDubbing,
                      icon: const Icon(Icons.graphic_eq_rounded),
                      label: const Text('Dubbing ဆက်လုပ်မည်'),
                    ),
                  ),
                if (!_audioOnly) const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Share.shareXFiles([XFile(_downloadedPath!)]),
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
