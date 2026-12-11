import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/io.dart';
import '../models/app_models.dart';
import 'app_storage.dart';

class PipelineService {
  final AppStorage storage;
  final _uuid = const Uuid();

  PipelineService(this.storage);

  /// Probe video metadata (duration, resolution, audio)
  Future<Map<String, dynamic>> probeVideo(String videoPath) async {
    final info = await FFprobeKit.getMediaInformation(videoPath);
    final media = info.getMediaInformation();
    final dur = double.tryParse(media?.getDuration() ?? '0') ?? 0.0;
    String res = '1080 × 1920';
    bool hasAudio = false;

    for (final s in media?.getStreams() ?? []) {
      if (s.getType() == 'video') {
        final w = s.getWidth();
        final h = s.getHeight();
        if (w != null && h != null) res = '$w × $h';
      } else if (s.getType() == 'audio') {
        hasAudio = true;
      }
    }
    return {'duration': dur, 'resolution': res, 'hasAudio': hasAudio};
  }

  /// STEP 2: Extract Audio with FFmpeg -> Upload & Transcribe with AssemblyAI
  Future<String> runTranscription({
    required DubbingProject project,
    required void Function(double progress, String label) onProgress,
  }) async {
    final apiKey = await storage.getAssemblyKey();
    if (apiKey.isEmpty) {
      throw Exception('API Keys ထဲမှာ AssemblyAI Key အရင်ထည့်ပါ။');
    }

    final cacheDir = await storage.getCacheDir();
    final extractedMp3 = '${cacheDir.path}/${project.id}_audio.mp3';

    onProgress(0.20, 'Extracting audio');
    final cmd = '-y -i "${project.videoPath}" -vn -acodec libmp3lame -q:a 4 "$extractedMp3"';
    final session = await FFmpegKit.execute(cmd);
    if (!ReturnCode.isSuccess(await session.getReturnCode())) {
      throw Exception('ဗီဒီယိုမှ အသံခွဲထုတ်ရာတွင် အမှားဖြစ်သွားပါသည်။');
    }

    onProgress(0.45, 'Uploading to AssemblyAI');
    final uploadRes = await http.post(
      Uri.parse('https://api.assemblyai.com/v2/upload'),
      headers: {'authorization': apiKey},
      body: await File(extractedMp3).readAsBytes(),
    );
    if (uploadRes.statusCode != 200) {
      throw Exception('AssemblyAI Upload Error: ${uploadRes.body}');
    }
    final audioUrl = jsonDecode(uploadRes.body)['upload_url'];

    onProgress(0.65, 'Transcribing speech...');
    final txRes = await http.post(
      Uri.parse('https://api.assemblyai.com/v2/transcript'),
      headers: {'authorization': apiKey, 'content-type': 'application/json'},
      body: jsonEncode({'audio_url': audioUrl, 'language_detection': true}),
    );
    final txId = jsonDecode(txRes.body)['id'];

    while (true) {
      await Future.delayed(const Duration(seconds: 3));
      final poll = await http.get(
        Uri.parse('https://api.assemblyai.com/v2/transcript/$txId'),
        headers: {'authorization': apiKey},
      );
      final data = jsonDecode(poll.body);
      final status = data['status'];
      if (status == 'completed') {
        onProgress(1.0, 'Transcription complete');
        return data['text'] ?? '';
      } else if (status == 'error') {
        throw Exception('AssemblyAI Error: ${data['error']}');
      }
      onProgress(0.80, 'Transcribing ($status)...');
    }
  }

  /// STEP 3: Auto-rotate across Ready Gemini Keys in the pool to translate/recap into Burmese
  Future<String> runTranslationWithKeyPool({
    required String transcript,
    required void Function(double progress, String label) onProgress,
  }) async {
    final keys = await storage.getGeminiKeys();
    final readyKeys = keys.where((k) => k.status == GeminiKeyStatus.ready).toList();
    if (readyKeys.isEmpty) {
      throw Exception('API Keys ထဲမှာ Ready ဖြစ်နေတဲ့ Gemini Key အနည်းဆုံး ၁ ခု ထည့်ပါ။');
    }

    final prompt = '''
အောက်ပါ ဗီဒီယိုစကားပြောစာသားကို မြန်မာဘာသာဖြင့် ဆွဲဆောင်မှုရှိပြီး သဘာဝကျသော Movie Recap / Dubbing ဇာတ်ညွှန်းအဖြစ် ပြန်ရေးပေးပါ။
စာကြောင်းတိုတိုများ ခွဲရေးပေးပါ။

မူရင်းစာသား:
$transcript
''';

    for (final entry in readyKeys) {
      onProgress(0.5, 'Translating with key ${entry.masked}...');
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${entry.key}',
      );
      final res = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      );

      if (res.statusCode == 200) {
        onProgress(1.0, 'Translation complete');
        final data = jsonDecode(res.body);
        return data['candidates'][0]['content']['parts'][0]['text'] as String;
      } else if (res.statusCode == 429) {
        entry.status = GeminiKeyStatus.cooling;
        await storage.saveGeminiKeys(keys);
      } else {
        entry.status = GeminiKeyStatus.unusable;
        await storage.saveGeminiKeys(keys);
      }
    }
    throw Exception('Gemini Key အားလုံး rate-limit သို့မဟုတ် အမှားဖြစ်နေပါသည်။');
  }

  /// Check all Gemini keys in pool
  Future<List<GeminiApiKeyEntry>> checkAllGeminiKeys() async {
    final keys = await storage.getGeminiKeys();
    for (final entry in keys) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash?key=${entry.key}',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          entry.status = GeminiKeyStatus.ready;
        } else if (res.statusCode == 429) {
          entry.status = GeminiKeyStatus.cooling;
        } else {
          entry.status = GeminiKeyStatus.unusable;
        }
      } catch (_) {
        entry.status = GeminiKeyStatus.unusable;
      }
      entry.lastChecked = DateTime.now();
    }
    await storage.saveGeminiKeys(keys);
    return keys;
  }

  /// STEP 4: Voice Over (VoxCPM Server 1/2 if configured, else Direct Edge-TTS with MD5 Cache)
  Future<String> runVoiceOver({
    required DubbingProject project,
    required void Function(double progress, String label) onProgress,
  }) async {
    final servers = await storage.getServers();
    final vox1 = servers['voxcpm1'] ?? '';
    final vox2 = servers['voxcpm2'] ?? '';
    final voice = VoiceOption.presets.firstWhere(
      (v) => v.id == project.selectedVoiceId,
      orElse: () => VoiceOption.presets.first,
    );

    final cacheDir = await storage.getCacheDir();
    final hash = md5
        .convert(utf8.encode('${project.translatedScript}|${voice.voiceCode}|${voice.rate}|${voice.pitch}'))
        .toString();
    final outPath = '${cacheDir.path}/vo_$hash.mp3';

    if (await File(outPath).exists() && await File(outPath).length() > 1000) {
      onProgress(1.0, 'Loaded from audio cache');
      return outPath;
    }

    if (vox1.isNotEmpty) {
      onProgress(0.4, 'Generating via VoxCPM Server...');
      try {
        final res = await http.post(
          Uri.parse('$vox1/clone_tts'),
          body: {'text': project.translatedScript},
        );
        if (res.statusCode == 200) {
          await File(outPath).writeAsBytes(res.bodyBytes);
          onProgress(1.0, 'VoxCPM Voice Over complete');
          return outPath;
        }
      } catch (_) {
        if (vox2.isNotEmpty) {
          final res2 = await http.post(
            Uri.parse('$vox2/clone_tts'),
            body: {'text': project.translatedScript},
          );
          if (res2.statusCode == 200) {
            await File(outPath).writeAsBytes(res2.bodyBytes);
            onProgress(1.0, 'VoxCPM Server 2 complete');
            return outPath;
          }
        }
      }
    }

    onProgress(0.5, 'Synthesizing Edge-TTS (${voice.name})...');
    await _edgeTts(
      text: project.translatedScript,
      voice: voice.voiceCode,
      rate: voice.rate,
      pitch: voice.pitch,
      outPath: outPath,
    );
    onProgress(1.0, 'Voice Over complete');
    return outPath;
  }

  Future<void> _edgeTts({
    required String text,
    required String voice,
    required String rate,
    required String pitch,
    required String outPath,
  }) async {
    final reqId = _uuid.v4().replaceAll('-', '');
    final wsUrl =
        'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
        '?TrustedClientToken=6A5AA1D4EAFF4E9FB37E23D68491D6F4&ConnectionId=$reqId';
    final channel = IOWebSocketChannel.connect(Uri.parse(wsUrl));
    final ts = DateTime.now().toUtc().toIso8601String();
    final safeText = text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

    final chunks = BytesBuilder();
    final completer = Completer<void>();

    channel.stream.listen(
      (msg) async {
        if (msg is String && msg.contains('Path:turn.end')) {
          await channel.sink.close();
          await File(outPath).writeAsBytes(chunks.toBytes());
          if (!completer.isCompleted) completer.complete();
        } else if (msg is List<int>) {
          final data = Uint8List.fromList(msg);
          if (data.length > 2) {
            final start = 2 + ((data[0] << 8) | data[1]);
            if (start < data.length) chunks.add(data.sublist(start));
          }
        }
      },
      onError: (e) {
        if (!completer.isCompleted) completer.completeError(e);
      },
    );

    channel.sink.add(
      'X-Timestamp:$ts\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n'
      '{"context":{"synthesis":{"audio":{"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}',
    );
    channel.sink.add(
      'X-RequestId:$reqId\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:$ts\r\nPath:ssml\r\n\r\n'
      "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'>"
      "<voice name='$voice'><prosody pitch='$pitch' rate='$rate'>$safeText</prosody></voice></speak>",
    );
    return completer.future.timeout(const Duration(seconds: 40));
  }

  /// STEP 5: Render on this device (FFmpeg + Logo + Loudnorm)
  Future<String> runRender({
    required DubbingProject project,
    required void Function(double progress, String label) onProgress,
  }) async {
    if (project.mergedAudioPath == null || !await File(project.mergedAudioPath!).exists()) {
      throw Exception('Step 4 Voice Over ကို အရင်လုပ်ပါ။');
    }

    final renderDir = await storage.getRenderDir();
    final outPath = '${renderDir.path}/${project.name.replaceAll(' ', '_')}_dubbed.mp4';
    final logoPath = await storage.getCustomLogoPath();

    onProgress(0.25, 'Rendering on this device...');
    String cmd;
    if (logoPath != null && await File(logoPath).exists()) {
      cmd = '-y -i "${project.videoPath}" -i "${project.mergedAudioPath}" -i "$logoPath" '
          '-filter_complex "[2:v]scale=120:-1[lg];[0:v][lg]overlay=W-w-24:24[vout];[1:a]loudnorm[aout]" '
          '-map "[vout]" -map "[aout]" -c:v libx264 -preset ultrafast -c:a aac -shortest "$outPath"';
    } else {
      cmd = '-y -i "${project.videoPath}" -i "${project.mergedAudioPath}" '
          '-map 0:v:0 -map 1:a:0 -af "loudnorm" -c:v copy -c:a aac -shortest "$outPath"';
    }

    final session = await FFmpegKit.execute(cmd);
    if (!ReturnCode.isSuccess(await session.getReturnCode())) {
      throw Exception('On-device FFmpeg render failed.');
    }
    onProgress(1.0, 'Render complete!');
    return outPath;
  }

  /// Episode Maker: Split long video into episodes by duration
  Future<List<String>> splitIntoEpisodes({
    required String videoPath,
    required int segmentSeconds,
  }) async {
    final renderDir = await storage.getRenderDir();
    final epDir = Directory('${renderDir.path}/episodes_${DateTime.now().millisecondsSinceEpoch}');
    await epDir.create(recursive: true);

    final pattern = '${epDir.path}/Episode_%02d.mp4';
    final cmd =
        '-y -i "$videoPath" -c copy -map 0 -segment_time $segmentSeconds -f segment -reset_timestamps 1 "$pattern"';
    final session = await FFmpegKit.execute(cmd);
    if (!ReturnCode.isSuccess(await session.getReturnCode())) {
      throw Exception('Episode ခွဲရာတွင် အမှားဖြစ်သွားပါသည်။');
    }
    final files = epDir.listSync().whereType<File>().map((f) => f.path).toList()..sort();
    return files;
  }
}
