import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/core/services/firebase_service.dart';
import 'package:my_little_town/features/settings/settings.dart';

/// Stateful settings screen with immediate UI updates, AudioManager sync,
/// and Hive persistence.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onClose,
  });

  final SettingsFeature settings;
  final VoidCallback onClose;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _persist() async {
    AudioManager.instance
      ..setMusicVolume(widget.settings.musicVolume)
      ..setSfxVolume(widget.settings.sfxVolume)
      ..setMuted(widget.settings.isMuted);
    final s = widget.settings;
    if (s is PersistedSettingsFeature) {
      await s.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
          children: [
            _buildSectionHeader(context, 'Audio'),
            Container(
              decoration: AppTheme.cozyCard(radius: 14),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _buildVolumeSlider(
                      context,
                      label: 'Music',
                      icon: Icons.music_note,
                      value: settings.musicVolume,
                      onChanged: (v) {
                        setState(() => settings.setMusicVolume(v));
                        _persist();
                      },
                      enabled: !settings.isMuted,
                    ),
                    _buildVolumeSlider(
                      context,
                      label: 'Sound Effects',
                      icon: Icons.volume_up,
                      value: settings.sfxVolume,
                      onChanged: (v) {
                        setState(() => settings.setSfxVolume(v));
                        _persist();
                      },
                      enabled: !settings.isMuted,
                    ),
                    const Divider(height: 1, color: CozyPalette.sandBorder),
                    ListTile(
                      leading: const Icon(
                        Icons.volume_off,
                        color: CozyPalette.forestGreen,
                      ),
                      title: const Text('Mute All Audio'),
                      trailing: Switch(
                        value: settings.isMuted,
                        onChanged: (v) {
                          setState(() => settings.setMuted(v));
                          _persist();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildSectionHeader(context, 'Gameplay'),
            Container(
              decoration: AppTheme.cozyCard(radius: 14),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(
                    Icons.vibration,
                    color: CozyPalette.forestGreen,
                  ),
                  title: const Text('Vibration'),
                  subtitle: const Text('Haptic feedback on actions'),
                  trailing: Switch(
                    value: settings.vibrationEnabled,
                    onChanged: (v) {
                      setState(() => settings.setVibrationEnabled(v));
                      _persist();
                    },
                  ),
                ),
              ),
            ),
            _buildSectionHeader(context, 'Language'),
            Container(
              decoration: AppTheme.cozyCard(radius: 14),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(
                    Icons.language,
                    color: CozyPalette.forestGreen,
                  ),
                  title: const Text('Language'),
                  subtitle: Text(settings.languageCode.toUpperCase()),
                  trailing: const Icon(Icons.keyboard_arrow_right),
                  onTap: () => _selectLanguage(context),
                ),
              ),
            ),
            _buildSectionHeader(context, 'Save & Cloud'),
            Container(
              decoration: AppTheme.cozyCard(radius: 14),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: _buildCloudStatusTile(),
              ),
            ),
            _buildSectionHeader(context, 'About'),
            Container(
              decoration: AppTheme.cozyCard(radius: 14),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(
                        Icons.info_outline,
                        color: CozyPalette.inkMuted,
                      ),
                      title: Text('Version'),
                      subtitle: Text('1.0.0+1'),
                      enabled: false,
                    ),
                    const Divider(height: 1, color: CozyPalette.sandBorder),
                    ListTile(
                      leading: const Icon(
                        Icons.copyright,
                        color: CozyPalette.forestGreen,
                      ),
                      title: const Text('Credits'),
                      subtitle: const Text('My Little Town: Pixel Days'),
                      onTap: () => _showCredits(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: CozyPalette.forestGreen,
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: enabled ? null : Colors.grey, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 16)),
              ),
              Text('${(value * 100).round()}%'),
            ],
          ),
          Slider(
            value: value,
            onChanged: enabled ? onChanged : null,
            min: 0.0,
            max: 1.0,
            divisions: 20,
            label: '${(value * 100).round()}%',
          ),
        ],
      ),
    );
  }

  void _selectLanguage(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('English'),
              trailing: widget.settings.languageCode == 'en'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                setState(() => widget.settings.setLanguageCode('en'));
                _persist();
                Navigator.pop(dialogContext);
              },
            ),
            ListTile(
              title: const Text('Español'),
              trailing: widget.settings.languageCode == 'es'
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                setState(() => widget.settings.setLanguageCode('es'));
                _persist();
                Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudStatusTile() {
    final firebase = FirebaseService.instance;
    final initialized = firebase.isInitialized;
    final signedIn = firebase.isSignedIn;
    final subtitle = signedIn
        ? 'Connected (Anonymous Sync ID: ${firebase.uid?.substring(0, 6) ?? 'active'}...)'
        : initialized
        ? 'Firebase initialized (Offline / Waiting for auth)'
        : 'Offline-first mode (Local Hive save active)';
    return ListTile(
      leading: Icon(
        signedIn
            ? Icons.cloud_done_outlined
            : initialized
            ? Icons.cloud_queue
            : Icons.cloud_off_outlined,
        color: signedIn ? CozyPalette.forestGreen : CozyPalette.inkMuted,
      ),
      title: const Text('Cloud Save Status'),
      subtitle: Text(subtitle),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Credits'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Little Town: Pixel Days',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: CozyPalette.forestGreen,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Version 1.0.0+1',
              style: TextStyle(fontSize: 12.5, color: CozyPalette.inkMuted),
            ),
            SizedBox(height: 12),
            Text(
              'Developed by:',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: CozyPalette.timberDark,
              ),
            ),
            SizedBox(height: 6),
            Text('• Maria', style: TextStyle(fontSize: 14)),
            SizedBox(height: 3),
            Text('• Azka', style: TextStyle(fontSize: 14)),
            SizedBox(height: 3),
            Text('• Jumaira', style: TextStyle(fontSize: 14)),
            SizedBox(height: 12),
            Text(
              'Built with Flutter, Dart, Flame, and Hive.',
              style: TextStyle(fontSize: 12.5, color: CozyPalette.inkMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              AudioManager.instance.playClick();
              Navigator.pop(dialogContext);
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
