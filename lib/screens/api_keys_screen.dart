import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/app_storage.dart';
import '../services/pipeline_service.dart';
import '../theme/app_theme.dart';

class ApiKeysScreen extends StatefulWidget {
  final AppStorage storage;
  const ApiKeysScreen({super.key, required this.storage});

  @override
  State<ApiKeysScreen> createState() => _ApiKeysScreenState();
}

class _ApiKeysScreenState extends State<ApiKeysScreen> {
  final _geminiCtrl = TextEditingController();
  late final PipelineService _pipeline;
  String _assemblyKey = '';
  List<GeminiApiKeyEntry> _geminiKeys = [];
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _pipeline = PipelineService(widget.storage);
    _load();
  }

  Future<void> _load() async {
    _assemblyKey = await widget.storage.getAssemblyKey();
    _geminiKeys = await widget.storage.getGeminiKeys();
    if (mounted) setState(() {});
  }

  Future<void> _editAssemblyKey() async {
    final ctrl = TextEditingController(text: _assemblyKey);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('AssemblyAI API Key'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'Paste AssemblyAI key'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
    if (res != null) {
      await widget.storage.setAssemblyKey(res);
      await _load();
    }
  }

  Future<void> _addGeminiKey() async {
    final k = _geminiCtrl.text.trim();
    if (k.isEmpty) return;
    _geminiKeys.add(GeminiApiKeyEntry(key: k));
    await widget.storage.saveGeminiKeys(_geminiKeys);
    _geminiCtrl.clear();
    await _load();
  }

  Future<void> _checkAll() async {
    setState(() => _checking = true);
    _geminiKeys = await _pipeline.checkAllGeminiKeys();
    if (mounted) setState(() => _checking = false);
  }

  Widget _dotStat(Color color, String label, int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text('$label $count', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final readyCount = _geminiKeys.where((e) => e.status == GeminiKeyStatus.ready).length;
    final coolingCount = _geminiKeys.where((e) => e.status == GeminiKeyStatus.cooling).length;
    final dailyCount = _geminiKeys.where((e) => e.status == GeminiKeyStatus.daily).length;
    final unusableCount = _geminiKeys.where((e) => e.status == GeminiKeyStatus.unusable).length;

    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('API keys',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('SERVICES',
              style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
          const SizedBox(height: 12),

          // AssemblyAI Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.key, color: AppColors.orangeAccent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('AssemblyAI',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(
                        _assemblyKey.isEmpty ? 'Transcription · not added' : 'Transcription · Ready',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _editAssemblyKey,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(_assemblyKey.isEmpty ? 'Add' : 'Edit',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Gemini Multi-Key Pool Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Gemini · $readyCount/${_geminiKeys.length} ready',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    InkWell(
                      onTap: _checking ? null : _checkAll,
                      child: Text(_checking ? 'Checking...' : 'Check all ↻',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _dotStat(AppColors.greenReady, 'Ready', readyCount),
                    _dotStat(Colors.amber, 'Cooling', coolingCount),
                    _dotStat(Colors.brown, 'Daily', dailyCount),
                    _dotStat(AppColors.redAccent, 'Unusable', unusableCount),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _geminiCtrl,
                        decoration: InputDecoration(
                          hintText: 'Paste a Gemini key',
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.cardBorder),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _addGeminiKey,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('Add',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_geminiKeys.isEmpty)
                  const Text('No Gemini keys yet — Translation needs at least one.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12))
                else
                  ..._geminiKeys.asMap().entries.map((e) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.value.masked, style: const TextStyle(fontSize: 14)),
                        subtitle: Text(e.value.status.name.toUpperCase(),
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () async {
                            _geminiKeys.removeAt(e.key);
                            await widget.storage.saveGeminiKeys(_geminiKeys);
                            await _load();
                          },
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
