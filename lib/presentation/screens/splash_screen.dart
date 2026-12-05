import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/data/synchronization/save_synchronizer.dart';

import 'start_menu_screen.dart';

/// Branded splash screen that boots local persistence and optional cloud sync
/// before handing over to the start menu.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.localSaveRepository});

  final PlayerSaveRepository localSaveRepository;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final localSave = await widget.localSaveRepository.loadOrCreate();
      try {
        final synchronizer = ServiceLocator.instance
            .singleton<SaveSynchronizer>();
        await synchronizer.synchronize(localSave);
      } catch (_) {
        // Cloud sync failure is non-fatal; offline save remains active.
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load local save: $error';
      });
    }
  }

  Future<void> _retry() async {
    await _boot();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F3EA),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 56,
                    color: Color(0xFFB71C1C),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Save failed to load',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_isLoading) {
      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _SplashHorizonPainter()),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              CozyPalette.leafHighlight,
                              CozyPalette.forestGreen,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: CozyPalette.cardCream,
                            width: 3.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2E000000),
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.eco,
                          size: 54,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        kAppName,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: CozyPalette.forestGreen,
                            ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        kAppTagline,
                        style: TextStyle(
                          color: CozyPalette.inkMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: CozyPalette.meadowGreen,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Preparing your town...',
                        style: TextStyle(
                          color: CozyPalette.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const StartMenuScreen();
  }
}

class _SplashHorizonPainter extends CustomPainter {
  const _SplashHorizonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = Offset.zero & size;
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFDDF0F4),
          CozyPalette.parchment,
          CozyPalette.warmSand,
        ],
        stops: [0.0, 0.56, 1.0],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, skyPaint);

    final farHill = Path()
      ..moveTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.63,
        size.width * 0.65,
        size.height * 0.7,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.74,
        size.width,
        size.height * 0.67,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFFC8DFB7));

    final nearHill = Path()
      ..moveTo(0, size.height * 0.8)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height * 0.73,
        size.width,
        size.height * 0.81,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = const Color(0xFFA7CA8E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
