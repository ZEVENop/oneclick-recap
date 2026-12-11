import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/app_storage.dart';
import '../theme/app_theme.dart';

class FontsLogoScreen extends StatefulWidget {
  final AppStorage storage;
  const FontsLogoScreen({super.key, required this.storage});

  @override
  State<FontsLogoScreen> createState() => _FontsLogoScreenState();
}

class _FontsLogoScreenState extends State<FontsLogoScreen> {
  String? _fontPath;
  String? _logoPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _fontPath = await widget.storage.getCustomFontPath();
    _logoPath = await widget.storage.getCustomLogoPath();
    if (mounted) setState(() {});
  }

  Widget _uploadCard({
    required String header,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(header, style: const TextStyle(fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted)),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.cloud_upload_rounded, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Fonts and logo',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            _uploadCard(
              header: 'SUBTITLE FONTS',
              title: 'Subtitle Fonts',
              subtitle: _fontPath == null
                  ? 'No fonts uploaded yet — tap to add one'
                  : 'Active: ${_fontPath!.split('/').last}',
              onTap: () async {
                final res = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['ttf', 'otf'],
                );
                if (res != null && res.files.single.path != null) {
                  await widget.storage.setCustomFontPath(res.files.single.path!);
                  await _load();
                }
              },
            ),
            _uploadCard(
              header: 'LOGO',
              title: 'Logo',
              subtitle: _logoPath == null
                  ? 'No logo uploaded yet — tap to add one'
                  : 'Active: ${_logoPath!.split('/').last}',
              onTap: () async {
                final res = await FilePicker.platform.pickFiles(type: FileType.image);
                if (res != null && res.files.single.path != null) {
                  await widget.storage.setCustomLogoPath(res.files.single.path!);
                  await _load();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
