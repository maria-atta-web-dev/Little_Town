import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/settings/settings.dart';
import 'package:my_little_town/presentation/screens/settings_screen.dart';

/// Main menu screen with New Game, Continue Game, Character Customization,
/// Settings, and Credits.
class StartMenuScreen extends StatefulWidget {
  const StartMenuScreen({super.key});

  @override
  State<StartMenuScreen> createState() => _StartMenuScreenState();
}

class _StartMenuScreenState extends State<StartMenuScreen> {
  bool _hasExistingSave = false;
  bool _isCheckingSave = true;

  PersistedSettingsFeature? get _settingsOrNull {
    try {
      return ServiceLocator.instance.singleton<PersistedSettingsFeature>();
    } catch (_) {
      return null;
    }
  }

  CharacterCustomizationFeature? get _customizationOrNull {
    try {
      return ServiceLocator.instance.singleton<CharacterCustomizationFeature>();
    } catch (_) {
      return null;
    }
  }

  PlayerSaveRepository? get _saveRepoOrNull {
    try {
      return ServiceLocator.instance.singleton<PlayerSaveRepository>();
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _checkExistingSave();
    AudioManager.instance.playMusic(AudioManager.menuMusicTrack);
  }

  Future<void> _checkExistingSave() async {
    final repo = _saveRepoOrNull;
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

  Future<void> _startNewGame(BuildContext context) async {
    if (_hasExistingSave) {
      _showNewGameConfirmation(context);
    } else {
      await _createFreshSaveAndLaunch(context);
    }
  }

  void _showNewGameConfirmation(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New Game'),
        content: const Text(
          'Starting a new game will replace your current save. '
          'This cannot be undone. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _createFreshSaveAndLaunch(context);
            },
            child: const Text('New Game'),
          ),
        ],
      ),
    );
  }

  Future<void> _createFreshSaveAndLaunch(BuildContext context) async {
    final repo = _saveRepoOrNull;
    final customization = _customizationOrNull;
    if (repo != null) {
      final fresh = PlayerSave(
        playerId: kDefaultPlayerId,
        coins: 100,
        lastSavedAt: DateTime.now(),
        characterAppearance: customization?.appearance,
      );
      await repo.save(fresh);
    }
    if (!context.mounted) return;

    if (customization != null) {
      Navigator.of(context).pushNamed(
        AppRouter.characterCustomizationRoute,
        arguments: const {'startGameOnSave': true},
      );
    } else {
      Navigator.of(context).pushNamed(
        AppRouter.gameRoute,
        arguments: const {'loadExistingSave': false},
      );
    }
  }

  Future<void> _continueGame(BuildContext context) async {
    if (!_hasExistingSave) {
      _showNoSaveDialog(context);
      return;
    }
    await Navigator.of(context).pushNamed(
      AppRouter.gameRoute,
      arguments: const {'loadExistingSave': true},
    );
    if (mounted) {
      AudioManager.instance.playMusic(AudioManager.menuMusicTrack);
      _checkExistingSave();
    }
  }

  Future<void> _openCharacterCustomization(BuildContext context) async {
    await Navigator.of(context).pushNamed(
      AppRouter.characterCustomizationRoute,
      arguments: const {'startGameOnSave': false},
    );
    if (mounted) {
      AudioManager.instance.playMusic(AudioManager.menuMusicTrack);
    }
  }

  void _showNoSaveDialog(BuildContext context) {
    showDialog<void>(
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
    final settings = _settingsOrNull;
    if (settings == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => SettingsScreen(
          settings: settings,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.eco, color: CozyPalette.forestGreen),
            SizedBox(width: 8),
            Expanded(child: Text('Credits')),
          ],
        ),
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

  @override
  Widget build(BuildContext context) {
    final customization = _customizationOrNull;
    final hasCharacter = customization != null;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _CozyMenuBackdropPainter()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final buttonWidth = (constraints.maxWidth - 60).clamp(
                  210.0,
                  300.0,
                );
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 6),
                        _buildLogo(),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: CozyPalette.cardCream.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: CozyPalette.sandBorder,
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1C000000),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                kAppName,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: CozyPalette.forestGreen,
                                      letterSpacing: 0.2,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                kAppTagline,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: CozyPalette.inkMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: CozyPalette.cardCream.withValues(
                              alpha: 0.94,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: CozyPalette.sandBorder,
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 14,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildButton(
                                width: buttonWidth,
                                icon: Icons.play_circle_filled,
                                label: _isCheckingSave
                                    ? 'Loading...'
                                    : 'New Game',
                                onPressed: _isCheckingSave
                                    ? null
                                    : () => _startNewGame(context),
                                isPrimary: true,
                              ),
                              const SizedBox(height: 10),
                              _buildButton(
                                width: buttonWidth,
                                icon: Icons.login,
                                label: _isCheckingSave
                                    ? 'Loading...'
                                    : 'Continue Game',
                                onPressed: _isCheckingSave || !_hasExistingSave
                                    ? null
                                    : () => _continueGame(context),
                                isPrimary: false,
                              ),
                              if (hasCharacter) ...[
                                const SizedBox(height: 10),
                                _buildButton(
                                  width: buttonWidth,
                                  icon: Icons.person,
                                  label: 'Customize Character',
                                  onPressed: _isCheckingSave
                                      ? null
                                      : () => _openCharacterCustomization(
                                          context,
                                        ),
                                  isPrimary: false,
                                ),
                              ],
                              const SizedBox(height: 10),
                              _buildButton(
                                width: buttonWidth,
                                icon: Icons.settings,
                                label: 'Settings',
                                onPressed:
                                    _isCheckingSave || _settingsOrNull == null
                                    ? null
                                    : () => _openSettings(context),
                                isPrimary: false,
                              ),
                              const SizedBox(height: 10),
                              _buildButton(
                                width: buttonWidth,
                                icon: Icons.info_outline,
                                label: 'Credits',
                                onPressed: _isCheckingSave
                                    ? null
                                    : () => _showCredits(context),
                                isPrimary: false,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (!_isCheckingSave)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _hasExistingSave
                                  ? const Color(0xFFE3EED8)
                                  : CozyPalette.cardCream.withValues(
                                      alpha: 0.9,
                                    ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _hasExistingSave
                                    ? CozyPalette.meadowGreen.withValues(
                                        alpha: 0.55,
                                      )
                                    : CozyPalette.sandBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _hasExistingSave
                                      ? Icons.check_circle
                                      : Icons.spa_outlined,
                                  size: 15,
                                  color: _hasExistingSave
                                      ? CozyPalette.forestGreen
                                      : CozyPalette.inkMuted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _hasExistingSave
                                      ? 'Existing save found'
                                      : 'No saved game found',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: _hasExistingSave
                                            ? CozyPalette.forestGreen
                                            : CozyPalette.inkMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [CozyPalette.leafHighlight, CozyPalette.forestGreen],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: CozyPalette.cardCream, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2D000000),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.eco, size: 46, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [CozyPalette.plankLight, CozyPalette.timberBrown],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CozyPalette.timberDark, width: 1),
          ),
          child: const Text(
            'Pixel Days',
            style: TextStyle(
              fontSize: 12,
              color: CozyPalette.parchment,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildButton({
    required double width,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      width: width,
      child: ElevatedButton.icon(
        onPressed: onPressed == null
            ? null
            : () {
                AudioManager.instance.playClick();
                onPressed();
              },
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 15.5)),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: isPrimary
              ? CozyPalette.meadowGreen
              : CozyPalette.parchment,
          foregroundColor: isPrimary ? Colors.white : CozyPalette.forestGreen,
          elevation: isPrimary ? 3 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isPrimary
                  ? CozyPalette.forestGreen.withValues(alpha: 0.5)
                  : CozyPalette.sandBorder,
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _CozyMenuBackdropPainter extends CustomPainter {
  const _CozyMenuBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCDE9F0), Color(0xFFEFF4E3), CozyPalette.parchment],
        stops: [0.0, 0.44, 0.74],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, skyPaint);

    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.14),
      size.width * 0.1,
      Paint()..color = const Color(0xFFFFF3C4),
    );

    final cloudPaint = Paint()..color = const Color(0xDDFDFBF5);
    _drawCloud(canvas, size.width * 0.18, size.height * 0.12, 34, cloudPaint);
    _drawCloud(canvas, size.width * 0.62, size.height * 0.18, 28, cloudPaint);

    final farHill = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.56,
        size.width * 0.55,
        size.height * 0.65,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.72,
        size.width,
        size.height * 0.6,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFFBFD9AC));

    final midHill = Path()
      ..moveTo(0, size.height * 0.76)
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.69,
        size.width * 0.72,
        size.height * 0.75,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.78,
        size.width,
        size.height * 0.73,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(midHill, Paint()..color = const Color(0xFF9AC07C));

    final houseX = size.width * 0.14;
    final houseY = size.height * 0.67;
    canvas.drawRect(
      Rect.fromLTWH(houseX, houseY, 40, 28),
      Paint()..color = const Color(0xFFF3E2C7),
    );
    final roof = Path()
      ..moveTo(houseX - 5, houseY)
      ..lineTo(houseX + 20, houseY - 18)
      ..lineTo(houseX + 45, houseY)
      ..close();
    canvas.drawPath(roof, Paint()..color = CozyPalette.terracotta);
    canvas.drawRect(
      Rect.fromLTWH(houseX + 16, houseY + 11, 8, 17),
      Paint()..color = CozyPalette.timberBrown,
    );

    _drawPineTree(canvas, size.width * 0.84, size.height * 0.69, 1.0);
    _drawPineTree(canvas, size.width * 0.91, size.height * 0.72, 0.8);
    _drawPineTree(canvas, size.width * 0.06, size.height * 0.71, 0.75);

    final fgMeadow = Path()
      ..moveTo(0, size.height * 0.87)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.83,
        size.width,
        size.height * 0.88,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fgMeadow, Paint()..color = const Color(0xFF79A255));

    final fencePaint = Paint()..color = CozyPalette.timberBrown;
    final fenceY = size.height * 0.89;
    canvas.drawRect(Rect.fromLTWH(0, fenceY + 6, size.width, 3), fencePaint);
    canvas.drawRect(Rect.fromLTWH(0, fenceY + 14, size.width, 3), fencePaint);
    for (double x = 14; x < size.width; x += 28) {
      canvas.drawRect(Rect.fromLTWH(x, fenceY, 5, 22), fencePaint);
    }
  }

  void _drawCloud(Canvas canvas, double x, double y, double r, Paint paint) {
    canvas.drawCircle(Offset(x, y), r * 0.52, paint);
    canvas.drawCircle(Offset(x + r * 0.42, y - 3), r * 0.44, paint);
    canvas.drawCircle(Offset(x + r * 0.82, y + 2), r * 0.38, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - r * 0.45, y - r * 0.1, r * 1.6, r * 0.52),
        Radius.circular(r * 0.3),
      ),
      paint,
    );
  }

  void _drawPineTree(Canvas canvas, double x, double y, double scale) {
    canvas.drawRect(
      Rect.fromLTWH(x - 3 * scale, y, 6 * scale, 16 * scale),
      Paint()..color = CozyPalette.timberDark,
    );
    final treePaint = Paint()..color = CozyPalette.forestGreen;
    final top = Path()
      ..moveTo(x - 14 * scale, y + 4 * scale)
      ..lineTo(x, y - 24 * scale)
      ..lineTo(x + 14 * scale, y + 4 * scale)
      ..close();
    canvas.drawPath(top, treePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
