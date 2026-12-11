import 'dart:io';
import 'dart:ui' as ui;
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../services/app_storage.dart';
import '../theme/app_theme.dart';

class ThumbnailMakerScreen extends StatefulWidget {
  final AppStorage storage;
  const ThumbnailMakerScreen({super.key, required this.storage});

  @override
  State<ThumbnailMakerScreen> createState() => _ThumbnailMakerScreenState();
}

class _ThumbnailMakerScreenState extends State<ThumbnailMakerScreen> {
  final _canvasKey = GlobalKey();
  final _titleCtrl = TextEditingController(text: 'ဇာတ်ကားအကျဉ်းချုပ်');
  final _badgeCtrl = TextEditingController(text: 'PART 1');

  String? _bgImagePath;
  bool _is16x9 = true;
  double _fontSize = 30;
  Color _titleColor = Colors.amberAccent;
  bool _saving = false;
  String? _savedPngPath;

  Future<void> _pickImage() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    if (res != null && res.files.single.path != null) {
      setState(() => _bgImagePath = res.files.single.path);
    }
  }

  Future<void> _grabFrameFromVideo() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.video);
    if (res == null || res.files.single.path == null) return;
    final videoPath = res.files.single.path!;
    final cacheDir = await widget.storage.getCacheDir();
    final framePath = '${cacheDir.path}/thumb_frame_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final cmd = '-y -ss 00:00:05 -i "$videoPath" -vframes 1 -q:v 2 "$framePath"';
    final session = await FFmpegKit.execute(cmd);
    if (ReturnCode.isSuccess(await session.getReturnCode()) && await File(framePath).exists()) {
      setState(() => _bgImagePath = framePath);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ဗီဒီယိုမှ ပုံထုတ်ယူမရပါ')),
      );
    }
  }

  Future<void> _exportThumbnail() async {
    setState(() => _saving = true);
    try {
      final boundary =
          _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final renderDir = await widget.storage.getRenderDir();
      final outPath = '${renderDir.path}/thumbnail_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(outPath).writeAsBytes(byteData.buffer.asUint8List());
      setState(() => _savedPngPath = outPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thumbnail PNG သိမ်းဆည်းပြီးပါပြီ!')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Thumbnail Maker',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Live Thumbnail Canvas Preview
          Center(
            child: RepaintBoundary(
              key: _canvasKey,
              child: AspectRatio(
                aspectRatio: _is16x9 ? 16 / 9 : 9 / 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A22),
                    borderRadius: BorderRadius.circular(14),
                    image: _bgImagePath != null
                        ? DecorationImage(
                            image: FileImage(File(_bgImagePath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: Stack(
                    children: [
                      // Cinematic bottom dark gradient
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.82),
                              ],
                              stops: const [0.35, 1.0],
                            ),
                          ),
                        ),
                      ),
                      if (_badgeCtrl.text.trim().isNotEmpty)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _badgeCtrl.text.trim(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 14,
                        right: 14,
                        bottom: 16,
                        child: Text(
                          _titleCtrl.text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: _fontSize,
                            fontWeight: FontWeight.w900,
                            color: _titleColor,
                            shadows: const [
                              Shadow(blurRadius: 8, color: Colors.black, offset: Offset(0, 3)),
                              Shadow(blurRadius: 2, color: Colors.black, offset: Offset(2, 2)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image),
                  label: const Text('ပုံရွေးရန်'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _grabFrameFromVideo,
                  icon: const Icon(Icons.video_library),
                  label: const Text('ဗီဒီယိုမှ ပုံယူရန်'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('16:9 YouTube')),
              ButtonSegment(value: false, label: Text('9:16 TikTok')),
            ],
            selected: {_is16x9},
            onSelectionChanged: (s) => setState(() => _is16x9 = s.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'ခေါင်းစဉ်စာသား (မြန်မာ/English)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _badgeCtrl,
            decoration: const InputDecoration(
              labelText: 'ထောင့်စွန်း Badge (ဥပမာ PART 1 / RECAP)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('စာလုံးအရွယ်:'),
              Expanded(
                child: Slider(
                  min: 18,
                  max: 48,
                  value: _fontSize,
                  activeColor: AppColors.orangeAccent,
                  onChanged: (v) => setState(() => _fontSize = v),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Text('စာသားအရောင်: '),
              const SizedBox(width: 8),
              ...[Colors.amberAccent, Colors.white, Colors.redAccent, Colors.cyanAccent].map(
                (c) => GestureDetector(
                  onTap: () => setState(() => _titleColor = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _titleColor == c ? Colors.white : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _saving ? null : _exportThumbnail,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  _saving ? 'Saving...' : 'Save Thumbnail PNG',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ),
          if (_savedPngPath != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Share.shareXFiles([XFile(_savedPngPath!)]),
              icon: const Icon(Icons.share, color: AppColors.orangeAccent),
              label: const Text('Share Thumbnail'),
            ),
          ],
        ],
      ),
    );
  }
}
