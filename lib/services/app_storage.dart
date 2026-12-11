import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';

class StorageBreakdown {
  final int orphanedBytes;
  final int cacheBytes;
  final int sharedSourcesBytes;

  StorageBreakdown({
    required this.orphanedBytes,
    required this.cacheBytes,
    required this.sharedSourcesBytes,
  });

  int get totalBytes => orphanedBytes + cacheBytes + sharedSourcesBytes;

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class AppStorage {
  static const _kAssemblyKey = 'assembly_ai_key';
  static const _kGeminiPool = 'gemini_key_pool_json';
  static const _kVoxCpm1 = 'voxcpm_server_1';
  static const _kVoxCpm2 = 'voxcpm_server_2';
  static const _kRenderServer = 'render_server_url';
  static const _kCustomFontPath = 'custom_subtitle_font_path';
  static const _kCustomLogoPath = 'custom_logo_path';

  Future<String> getAssemblyKey() async =>
      (await SharedPreferences.getInstance()).getString(_kAssemblyKey) ?? '';

  Future<void> setAssemblyKey(String key) async =>
      (await SharedPreferences.getInstance()).setString(_kAssemblyKey, key.trim());

  Future<List<GeminiApiKeyEntry>> getGeminiKeys() async {
    final raw = (await SharedPreferences.getInstance()).getString(_kGeminiPool);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => GeminiApiKeyEntry.fromJson(e)).toList();
  }

  Future<void> saveGeminiKeys(List<GeminiApiKeyEntry> keys) async {
    final encoded = jsonEncode(keys.map((e) => e.toJson()).toList());
    await (await SharedPreferences.getInstance()).setString(_kGeminiPool, encoded);
  }

  Future<Map<String, String>> getServers() async {
    final p = await SharedPreferences.getInstance();
    return {
      'voxcpm1': p.getString(_kVoxCpm1) ?? '',
      'voxcpm2': p.getString(_kVoxCpm2) ?? '',
      'render': p.getString(_kRenderServer) ?? '',
    };
  }

  Future<void> setServer(String slot, String url) async {
    final p = await SharedPreferences.getInstance();
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (slot == 'voxcpm1') await p.setString(_kVoxCpm1, clean);
    if (slot == 'voxcpm2') await p.setString(_kVoxCpm2, clean);
    if (slot == 'render') await p.setString(_kRenderServer, clean);
  }

  Future<String?> getCustomFontPath() async =>
      (await SharedPreferences.getInstance()).getString(_kCustomFontPath);

  Future<void> setCustomFontPath(String path) async =>
      (await SharedPreferences.getInstance()).setString(_kCustomFontPath, path);

  Future<String?> getCustomLogoPath() async =>
      (await SharedPreferences.getInstance()).getString(_kCustomLogoPath);

  Future<void> setCustomLogoPath(String path) async =>
      (await SharedPreferences.getInstance()).setString(_kCustomLogoPath, path);

  Future<Directory> _subDir(String name) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/$name');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<Directory> getProjectsDir() => _subDir('projects');
  Future<Directory> getCacheDir() => _subDir('caches');
  Future<Directory> getOrphanDir() => _subDir('orphaned');
  Future<Directory> getRenderDir() => _subDir('renders');

  Future<void> saveProject(DubbingProject proj) async {
    proj.updatedAt = DateTime.now();
    final dir = await getProjectsDir();
    await File('${dir.path}/${proj.id}.json').writeAsString(proj.toJsonString());
  }

  Future<List<DubbingProject>> loadProjects() async {
    final dir = await getProjectsDir();
    final list = <DubbingProject>[];
    for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      try {
        list.add(DubbingProject.fromJson(jsonDecode(await f.readAsString())));
      } catch (_) {}
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<int> _dirSize(Directory dir) async {
    int total = 0;
    if (!await dir.exists()) return 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<StorageBreakdown> scanStorage() async {
    return StorageBreakdown(
      orphanedBytes: await _dirSize(await getOrphanDir()),
      cacheBytes: await _dirSize(await getCacheDir()),
      sharedSourcesBytes: await _dirSize(await getRenderDir()),
    );
  }

  Future<void> clearDirectory(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      await entity.delete(recursive: true);
    }
  }
}
