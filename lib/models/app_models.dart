import 'dart:convert';

enum StepStatus { locked, inProgress, completed }

enum GeminiKeyStatus { ready, cooling, daily, unusable }

class GeminiApiKeyEntry {
  final String key;
  GeminiKeyStatus status;
  DateTime? lastChecked;

  GeminiApiKeyEntry({
    required this.key,
    this.status = GeminiKeyStatus.ready,
    this.lastChecked,
  });

  String get masked {
    if (key.length <= 10) return '****';
    return '${key.substring(0, 6)}...${key.substring(key.length - 4)}';
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'status': status.name,
        'lastChecked': lastChecked?.toIso8601String(),
      };

  factory GeminiApiKeyEntry.fromJson(Map<String, dynamic> j) => GeminiApiKeyEntry(
        key: j['key'] ?? '',
        status: GeminiKeyStatus.values.firstWhere(
          (e) => e.name == j['status'],
          orElse: () => GeminiKeyStatus.ready,
        ),
        lastChecked: DateTime.tryParse(j['lastChecked'] ?? ''),
      );
}

class VoiceOption {
  final String id;
  final String name;
  final String voiceCode;
  final String rate;
  final String pitch;

  const VoiceOption({
    required this.id,
    required this.name,
    required this.voiceCode,
    required this.rate,
    required this.pitch,
  });

  static const List<VoiceOption> presets = [
    VoiceOption(id: 'nilar_1', name: 'မပိုးအိမ် (နီလာ ပုံမှန်)', voiceCode: 'my-MM-NilarNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'thiha_1', name: 'ကိုဘုန်းပြည့် (သီဟ ဇာတ်လမ်း)', voiceCode: 'my-MM-ThihaNeural', rate: '-4%', pitch: '-2Hz'),
    VoiceOption(id: 'nilar_2', name: 'မနန်းဆု (သွက်လက်)', voiceCode: 'my-MM-NilarNeural', rate: '+12%', pitch: '+4Hz'),
    VoiceOption(id: 'thiha_2', name: 'မောင်ရောင်နီ (Recap အမြန်)', voiceCode: 'my-MM-ThihaNeural', rate: '+14%', pitch: '+1Hz'),
    VoiceOption(id: 'thiha_3', name: 'လျှို့ဝှက်/သည်းထိတ် (Mystery)', voiceCode: 'my-MM-ThihaNeural', rate: '-12%', pitch: '-6Hz'),
    VoiceOption(id: 'nilar_3', name: 'ဝမ်းနည်း/ဒရာမာ', voiceCode: 'my-MM-NilarNeural', rate: '-10%', pitch: '-3Hz'),
    VoiceOption(id: 'thiha_4', name: 'မှတ်တမ်း (Documentary)', voiceCode: 'my-MM-ThihaNeural', rate: '-3%', pitch: '-4Hz'),
    VoiceOption(id: 'nilar_4', name: 'ဟာသ/ပေါ့ပါး', voiceCode: 'my-MM-NilarNeural', rate: '+8%', pitch: '+6Hz'),
    VoiceOption(id: 'en_1', name: 'English Female (Aria)', voiceCode: 'en-US-AriaNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'en_2', name: 'English Male (Guy)', voiceCode: 'en-US-GuyNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'th_1', name: 'Thai (Premwadee)', voiceCode: 'th-TH-PremwadeeNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'zh_1', name: 'Chinese (Xiaoxiao)', voiceCode: 'zh-CN-XiaoxiaoNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'ja_1', name: 'Japanese (Nanami)', voiceCode: 'ja-JP-NanamiNeural', rate: '+0%', pitch: '+0Hz'),
    VoiceOption(id: 'ko_1', name: 'Korean (SunHi)', voiceCode: 'ko-KR-SunHiNeural', rate: '+0%', pitch: '+0Hz'),
  ];
}

class DubbingProject {
  String id;
  String name;
  String videoPath;
  double durationSec;
  String resolution;
  bool hasAudio;
  bool betterMode;

  StepStatus importStatus;
  StepStatus transcriptionStatus;
  StepStatus translationStatus;
  StepStatus voiceOverStatus;
  StepStatus renderStatus;

  String transcriptText;
  String translatedScript;
  String selectedVoiceId;
  String? mergedAudioPath;
  List<String> renderedOutputs;
  DateTime updatedAt;

  DubbingProject({
    required this.id,
    required this.name,
    required this.videoPath,
    this.durationSec = 0,
    this.resolution = '1080 × 1920',
    this.hasAudio = true,
    this.betterMode = false,
    this.importStatus = StepStatus.completed,
    this.transcriptionStatus = StepStatus.locked,
    this.translationStatus = StepStatus.locked,
    this.voiceOverStatus = StepStatus.locked,
    this.renderStatus = StepStatus.locked,
    this.transcriptText = '',
    this.translatedScript = '',
    this.selectedVoiceId = 'nilar_1',
    this.mergedAudioPath,
    List<String>? renderedOutputs,
    DateTime? updatedAt,
  })  : renderedOutputs = renderedOutputs ?? [],
        updatedAt = updatedAt ?? DateTime.now();

  String get formattedDuration {
    final m = (durationSec ~/ 60).toString();
    final s = (durationSec.round() % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'videoPath': videoPath,
        'durationSec': durationSec,
        'resolution': resolution,
        'hasAudio': hasAudio,
        'betterMode': betterMode,
        'importStatus': importStatus.name,
        'transcriptionStatus': transcriptionStatus.name,
        'translationStatus': translationStatus.name,
        'voiceOverStatus': voiceOverStatus.name,
        'renderStatus': renderStatus.name,
        'transcriptText': transcriptText,
        'translatedScript': translatedScript,
        'selectedVoiceId': selectedVoiceId,
        'mergedAudioPath': mergedAudioPath,
        'renderedOutputs': renderedOutputs,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory DubbingProject.fromJson(Map<String, dynamic> j) => DubbingProject(
        id: j['id'],
        name: j['name'] ?? 'Untitled',
        videoPath: j['videoPath'] ?? '',
        durationSec: (j['durationSec'] ?? 0).toDouble(),
        resolution: j['resolution'] ?? 'Unknown',
        hasAudio: j['hasAudio'] ?? true,
        betterMode: j['betterMode'] ?? false,
        importStatus: StepStatus.values.byName(j['importStatus'] ?? 'completed'),
        transcriptionStatus: StepStatus.values.byName(j['transcriptionStatus'] ?? 'locked'),
        translationStatus: StepStatus.values.byName(j['translationStatus'] ?? 'locked'),
        voiceOverStatus: StepStatus.values.byName(j['voiceOverStatus'] ?? 'locked'),
        renderStatus: StepStatus.values.byName(j['renderStatus'] ?? 'locked'),
        transcriptText: j['transcriptText'] ?? '',
        translatedScript: j['translatedScript'] ?? '',
        selectedVoiceId: j['selectedVoiceId'] ?? 'nilar_1',
        mergedAudioPath: j['mergedAudioPath'],
        renderedOutputs: List<String>.from(j['renderedOutputs'] ?? []),
        updatedAt: DateTime.tryParse(j['updatedAt'] ?? '') ?? DateTime.now(),
      );

  String toJsonString() => jsonEncode(toJson());
}
