import 'package:flutter/material.dart';
import '../services/app_storage.dart';
import '../theme/app_theme.dart';
import 'api_keys_screen.dart';
import 'episode_maker_screen.dart';
import 'fonts_logo_screen.dart';
import 'import_video_screen.dart';
import 'servers_screen.dart';
import 'storage_screen.dart';
import 'thumbnail_maker_screen.dart';
import 'youtube_downloader_screen.dart';

class HomeScreen extends StatelessWidget {
  final AppStorage storage;
  const HomeScreen({super.key, required this.storage});

  void _openMenuSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _menuTile(context, Icons.vpn_key_rounded, 'API keys', 'AssemblyAI & Gemini Key Pool',
                  () => ApiKeysScreen(storage: storage)),
              _menuTile(context, Icons.dns_rounded, 'Servers', 'VoxCPM 1/2 & Render Server URL',
                  () => ServersScreen(storage: storage)),
              _menuTile(context, Icons.font_download_rounded, 'Fonts and logo',
                  'Custom Myanmar subtitle fonts & logo', () => FontsLogoScreen(storage: storage)),
              _menuTile(context, Icons.pie_chart_rounded, 'Storage', 'Scan & clean caches and files',
                  () => StorageScreen(storage: storage)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile(BuildContext context, IconData icon, String title, String sub, Widget Function() page) {
    return ListTile(
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      subtitle: Text(sub, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => page()));
      },
    );
  }

  Widget _gradientActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.redAccent.withOpacity(0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.22),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.88))),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AmbientScaffold(
      floatingActionButton: GestureDetector(
        onTap: () => _openMenuSheet(context),
        child: Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
          ),
          child: const Icon(Icons.menu, color: Colors.white, size: 28),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Center(
                  child: Text('1C',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.orangeAccent)),
                ),
              ),
              const SizedBox(width: 12),
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(text: '1Click ', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Recap', style: TextStyle(color: AppColors.orangeAccent)),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('FREE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('ANNOUNCEMENTS',
              style: TextStyle(
                  fontSize: 12, letterSpacing: 1.4, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('100% Free Community Edition v2.1',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.orangeAccent)),
                SizedBox(height: 4),
                Text(
                  'YouTube Downloader နှင့် Thumbnail Maker အသစ်ထည့်သွင်းပြီး — ညာဘက်အောက် Menu မှ API Keys, Servers, Fonts နှင့် Storage ကို စီမံနိုင်ပါသည်။',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _gradientActionCard(
            icon: Icons.graphic_eq_rounded,
            title: 'Create Dubbing',
            subtitle: 'Turn long videos into narrated recaps',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ImportVideoScreen(storage: storage)),
            ),
          ),
          _gradientActionCard(
            icon: Icons.download_rounded,
            title: 'YouTube Downloader',
            subtitle: 'Download video or audio & send to Dubbing',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => YouTubeDownloaderScreen(storage: storage)),
            ),
          ),
          _gradientActionCard(
            icon: Icons.movie_creation_outlined,
            title: 'Episode Maker',
            subtitle: 'Cut long videos into episodes or TikTok parts',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => EpisodeMakerScreen(storage: storage)),
            ),
          ),
          _gradientActionCard(
            icon: Icons.image_outlined,
            title: 'Thumbnail Maker',
            subtitle: 'Thumbnails for finished videos (16:9 & 9:16)',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ThumbnailMakerScreen(storage: storage)),
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 14, color: AppColors.textMuted),
              SizedBox(width: 6),
              Text('Processed on your device', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}
