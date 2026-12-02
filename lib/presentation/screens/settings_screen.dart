import 'package:flutter/material.dart';

import 'package:my_little_town/features/settings/settings.dart';

/// A settings screen with music/SFX volume, mute, vibration, language, and
/// cloud sync status.
///
/// All changes are applied immediately and persisted via the
/// [SettingsFeature] implementation.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onClose,
  });

  final SettingsFeature settings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: onClose),
      ),
      body: ListView(
        children: [
          _buildSectionHeader(context, 'Audio'),
          _buildVolumeSlider(
            context,
            label: 'Music',
            icon: Icons.music_note,
            value: settings.musicVolume,
            onChanged: settings.setMusicVolume,
            enabled: !settings.isMuted,
          ),
          _buildVolumeSlider(
            context,
            label: 'Sound Effects',
            icon: Icons.volume_up,
            value: settings.sfxVolume,
            onChanged: settings.setSfxVolume,
            enabled: !settings.isMuted,
          ),
          ListTile(
            leading: const Icon(Icons.volume_off),
            title: const Text('Mute All Audio'),
            trailing: Switch(
              value: settings.isMuted,
              onChanged: settings.setMuted,
            ),
          ),
          const Divider(height: 1),
          _buildSectionHeader(context, 'Gameplay'),
          ListTile(
            leading: const Icon(Icons.vibration),
            title: const Text('Vibration'),
            subtitle: const Text('Haptic feedback on actions'),
            trailing: Switch(
              value: settings.vibrationEnabled,
              onChanged: settings.setVibrationEnabled,
            ),
          ),
          const Divider(height: 1),
          _buildSectionHeader(context, 'Language'),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            subtitle: Text(settings.languageCode.toUpperCase()),
            trailing: const Icon(Icons.keyboard_arrow_right),
            onTap: () => _selectLanguage(context),
          ),
          const Divider(height: 1),
          _buildSectionHeader(context, 'Save & Cloud'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Cloud Save Status'),
            subtitle: const Text('Not configured'),
            enabled: false,
          ),
          const Divider(height: 1),
          _buildSectionHeader(context, 'About'),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('Version'),
            subtitle: const Text('1.0.0+1'),
            enabled: false,
          ),
          ListTile(
            leading: const Icon(Icons.copyright),
            title: const Text('Credits'),
            subtitle: const Text('My Little Town: Pixel Days'),
            onTap: () => _showCredits(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildVolumeSlider(
    BuildContext context, {
    required String label,
    required IconData icon,
    required double value,
    required ValueChanged<double> onChanged,
    required bool enabled,
  }) {
    return ListTile(
      leading: Icon(icon, color: enabled ? null : Colors.grey),
      title: Text(label),
      subtitle: Text('${(value * 100).round()}%'),
      trailing: SizedBox(
        width: 200,
        child: Slider(
          value: value,
          onChanged: enabled ? onChanged : null,
          min: 0.0,
          max: 1.0,
          divisions: 20,
          label: '${(value * 100).round()}%',
        ),
      ),
      enabled: enabled,
    );
  }

  void _selectLanguage(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('English'),
              trailing: settings.languageCode == 'en'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                settings.setLanguageCode('en');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Español'),
              trailing: settings.languageCode == 'es'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                settings.setLanguageCode('es');
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'My Little Town: Pixel Days',
      applicationVersion: '1.0.0+1',
      children: [
        const Text(
          'A cozy pixel farm life game built with Flutter and Flame.\n'
          'All artwork is procedural (no external assets).\n'
          'Firebase integration prepared for cloud saves.',
        ),
      ],
    );
  }
}
