import 'package:flutter/material.dart';
import '../services/app_storage.dart';
import '../theme/app_theme.dart';

class ServersScreen extends StatefulWidget {
  final AppStorage storage;
  const ServersScreen({super.key, required this.storage});

  @override
  State<ServersScreen> createState() => _ServersScreenState();
}

class _ServersScreenState extends State<ServersScreen> {
  Map<String, String> _servers = {'voxcpm1': '', 'voxcpm2': '', 'render': ''};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _servers = await widget.storage.getServers();
    if (mounted) setState(() {});
  }

  Future<void> _editSlot(String slot, String title) async {
    final ctrl = TextEditingController(text: _servers[slot] ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(title),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'https://xxxx.trycloudflare.com'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
    if (res != null) {
      await widget.storage.setServer(slot, res);
      await _load();
    }
  }

  Widget _serverRow(IconData icon, Color iconColor, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v1 = _servers['voxcpm1'] ?? '';
    final v2 = _servers['voxcpm2'] ?? '';
    final rnd = _servers['render'] ?? '';

    return AmbientScaffold(
      showBack: true,
      appBarTitle: const Text('Servers',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _serverRow(
                Icons.mic,
                AppColors.textMuted,
                'VoxCPM Server URL',
                v1.isEmpty ? 'Not set · VoxCPM locked' : v1,
                () => _editSlot('voxcpm1', 'VoxCPM Server URL'),
              ),
              const Divider(height: 1, color: AppColors.cardBorder),
              _serverRow(
                Icons.mic,
                AppColors.textMuted,
                'VoxCPM Server 2 URL',
                v2.isEmpty ? 'Not set · single-server mode' : v2,
                () => _editSlot('voxcpm2', 'VoxCPM Server 2 URL'),
              ),
              const Divider(height: 1, color: AppColors.cardBorder),
              _serverRow(
                Icons.cloud_upload,
                AppColors.orangeAccent,
                'Render Server URL',
                rnd.isEmpty ? 'Not set · Step 5 renders on this device' : rnd,
                () => _editSlot('render', 'Render Server URL'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
