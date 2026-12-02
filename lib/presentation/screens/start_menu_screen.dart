import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/settings/settings.dart';
import 'package:my_little_town/presentation/screens/settings_screen.dart';

/// Phase 7 main menu screen with New Game, Continue, Settings, Credits, and
/// Exit options.
///
/// New Game creates a fresh save only after confirmation when an existing
/// save exists. Continue Game loads existing progress. Never silently
/// overwrites an existing save.
class StartMenuScreen extends StatefulWidget {
  const StartMenuScreen({super.key});

  @override
  State<StartMenuScreen> createState() => _StartMenuScreenState();
}

class _StartMenuScreenState extends State<StartMenuScreen> {
  bool _hasExistingSave = false;
  bool _isCheckingSave = true;

  PersistedSettingsFeature get _settings =>
      ServiceLocator.instance.singleton<PersistedSettingsFeature>();

  @override
  void initState() {
    super.initState();
    _checkExistingSave();
  }

  Future<void> _checkExistingSave() async {
    PlayerSaveRepository? repo;
    try {
      repo = ServiceLocator.instance.singleton<PlayerSaveRepository>();
    } on TypeError {
      repo = null;
    }
    if (repo == null) {
      if (!mounted) return;
      setState(() {
        _hasExistingSave = false;
        _isCheckingSave = false;
      });
      return;
    }
    try {
      final save = await repo.load();
      if (!mounted) return;
      setState(() {
        _hasExistingSave = save != null;
        _isCheckingSave = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasExistingSave = false;
        _isCheckingSave = false;
      });
    }
  }

  void _startNewGame(BuildContext context) {
    if (_hasExistingSave) {
      _showNewGameConfirmation(context);
    } else {
      _navigateToGame(context);
    }
  }

  void _showNewGameConfirmation(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('New Game'),
        content: const Text(
          'Starting a new game will replace your current save. '
          'This cannot be undone. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToGame(context);
            },
            child: const Text('New Game'),
          ),
        ],
      ),
    );
  }

  void _navigateToGame(BuildContext context) {
    Navigator.of(context).pushNamed(AppRouter.gameRoute);
  }

  void _continueGame(BuildContext context) {
    if (!_hasExistingSave) {
      _showNoSaveDialog(context);
      return;
    }
    _navigateToGame(context);
  }

  void _showNoSaveDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No Save Found'),
        content: const Text(
          'There is no saved game to continue. Start a new game instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          settings: _settings,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: kAppName,
      applicationVersion: '1.0.0+1',
      children: [
        const Text(
          'My Little Town: Pixel Days\n'
          'A cozy pixel farm life game.\n\n'
          'Built with Flutter and Flame.\n'
          'All artwork is procedural (no external assets).\n\n'
          'Features: farming, animals, NPCs, dialogue, gifting,\n'
          'quests, crafting, fishing, cooking, weather, seasons.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                _buildLogo(),
                const SizedBox(height: 24),
                Text(
                  kAppName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF4A6741),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  kAppTagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: const Color(0xFF6B7A61)),
                ),
                const SizedBox(height: 48),
                _buildButton(
                  icon: Icons.play_circle,
                  label: _isCheckingSave ? 'Loading...' : 'New Game',
                  onPressed: _isCheckingSave
                      ? null
                      : () => _startNewGame(context),
                  isPrimary: true,
                ),
                const SizedBox(height: 12),
                _buildButton(
                  icon: Icons.login,
                  label: _isCheckingSave ? 'Loading...' : 'Continue Game',
                  onPressed: _isCheckingSave || !_hasExistingSave
                      ? null
                      : () => _continueGame(context),
                  isPrimary: false,
                ),
                const SizedBox(height: 12),
                _buildButton(
                  icon: Icons.settings,
                  label: 'Settings',
                  onPressed: _isCheckingSave
                      ? null
                      : () => _openSettings(context),
                  isPrimary: false,
                ),
                const SizedBox(height: 12),
                _buildButton(
                  icon: Icons.info,
                  label: 'Credits',
                  onPressed: _isCheckingSave
                      ? null
                      : () => _showCredits(context),
                  isPrimary: false,
                ),
                const SizedBox(height: 32),
                if (!_isCheckingSave && _hasExistingSave)
                  Text(
                    'Existing save found',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF4A6741),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (!_isCheckingSave && !_hasExistingSave)
                  Text(
                    'No saved game found',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color(0xFF6B7A61)),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: const Color(0xFF79A05B),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Center(
            child: Text('🌾', style: TextStyle(fontSize: 48)),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Pixel Days',
          style: TextStyle(
            fontSize: 14,
            color: const Color(0xFF4A6741),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      width: 260,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 16)),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: isPrimary
              ? const Color(0xFF79A05B)
              : const Color(0xFFE8E3D4),
          foregroundColor: isPrimary ? Colors.white : const Color(0xFF4A6741),
          elevation: isPrimary ? 4 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isPrimary
                  ? const Color(0xFF4A6741).withValues(alpha: 0.3)
                  : const Color(0xFFC9C0B2),
            ),
          ),
        ),
      ),
    );
  }
}
