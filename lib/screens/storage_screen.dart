import 'package:flutter/material.dart';
import '../services/app_storage.dart';
import '../theme/app_theme.dart';

class StorageScreen extends StatefulWidget {
  final AppStorage storage;
  const StorageScreen({super.key, required this.storage});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  StorageBreakdown? _data;
  bool _scanning = true;
  bool _cleanOrphan = true;
  bool _cleanCache = true;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    final res = await widget.storage.scanStorage();
    if (mounted) {
      setState(() {
        _data = res;
        _scanning = false;
      });
    }
  }

  Future<void> _cleanSelected() async {
    if (_cleanOrphan) await widget.storage.clearDirectory(await widget.storage.getOrphanDir());
    if (_cleanCache) await widget.storage.clearDirectory(await widget.storage.getCacheDir());
    await _scan();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage ရှင်းလင်းပြီးပါပြီ')),
      );
    }
  }

  Widget _storageRow({
    required String title,
    String? subtitle,
    required int bytes,
    bool? checked,
    ValueChanged<bool>? onToggle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          if (checked != null) ...[
            GestureDetector(
              onTap: () => onToggle?.call(!checked),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  gradient: checked ? AppColors.primaryGradient : null,
                  color: checked ? null : Colors.white12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: checked ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
              ),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ),
              ],
            ),
          ),
          Text(StorageBreakdown.formatBytes(bytes),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalStr = _data == null ? '0 B' : StorageBreakdown.formatBytes(_data!.totalBytes);

    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Storage',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Glowing Ring Gauge
            SizedBox(
              width: 210,
              height: 210,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 195,
                    height: 195,
                    child: CircularProgressIndicator(
                      value: _scanning ? null : 0.78,
                      strokeWidth: 10,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation(AppColors.orangeAccent),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(totalStr,
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(_scanning ? 'SCANNING' : 'USED SPACE',
                          style: const TextStyle(
                              fontSize: 12, letterSpacing: 1.5, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('BY PROJECT',
                  style: TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
            ),
            const SizedBox(height: 10),
            _storageRow(
              title: 'Orphaned files',
              bytes: _data?.orphanedBytes ?? 0,
              checked: _cleanOrphan,
              onToggle: (v) => setState(() => _cleanOrphan = v),
            ),
            _storageRow(
              title: 'Caches',
              bytes: _data?.cacheBytes ?? 0,
              checked: _cleanCache,
              onToggle: (v) => setState(() => _cleanCache = v),
            ),
            _storageRow(
              title: 'Shared render sources',
              subtitle: 'Kept for re-rendering — delete the project itself to remove them.',
              bytes: _data?.sharedSourcesBytes ?? 0,
            ),
            const Spacer(),
            GestureDetector(
              onTap: _scanning ? null : _cleanSelected,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  gradient: _scanning ? null : AppColors.primaryGradient,
                  color: _scanning ? AppColors.card : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    _scanning ? 'Scanning...' : 'Clean Selected',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
