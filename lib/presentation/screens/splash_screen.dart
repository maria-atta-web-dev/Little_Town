import 'package:flutter/material.dart';

import 'package:my_little_town/data/repositories/player_save_repository.dart';

import 'start_menu_screen.dart';

/// Phase 1 splash screen.
///
/// Boots the local save repository, shows a loading state and then hands over
/// to the start menu.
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
      await widget.localSaveRepository.loadOrCreate();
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
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    await _boot();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F3EA),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Save failed to load'),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(onPressed: _retry, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F3EA),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return const StartMenuScreen();
  }
}
