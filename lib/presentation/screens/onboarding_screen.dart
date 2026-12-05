import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/features/settings/settings.dart';

/// Onboarding/tutorial screen shown on first launch or from help.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentPage = 0;
  bool _isCompleted = false;

  PersistedSettingsFeature? get _settingsOrNull {
    try {
      return ServiceLocator.instance.singleton<PersistedSettingsFeature>();
    } catch (_) {
      return null;
    }
  }

  final List<_OnboardingPage> _pages = const [
    _OnboardingPage(
      title: 'Welcome to Your Farm',
      body:
          'You have inherited a small farm in a cozy pixel town. '
          'Tend your crops, care for animals, and befriend the villagers.',
      icon: Icons.home,
    ),
    _OnboardingPage(
      title: 'Moving Around',
      body:
          'Drag the joystick on the left to walk. '
          'Approach objects, NPCs, or animals and tap Interact.',
      icon: Icons.directions,
    ),
    _OnboardingPage(
      title: 'Farming Basics',
      body:
          'Select the Hoe to till soil, then Seeds to plant. '
          'Water your crops and harvest them when they are ready.',
      icon: Icons.agriculture,
    ),
    _OnboardingPage(
      title: 'Inventory & Villagers',
      body:
          'Open Bag to manage and sell your items. '
          'Talk to villagers and give gifts to build friendship.',
      icon: Icons.inventory,
    ),
  ];

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      setState(() => _currentPage++);
    } else {
      _complete();
    }
  }

  Future<void> _complete() async {
    if (_isCompleted) return;
    setState(() => _isCompleted = true);
    final settings = _settingsOrNull;
    if (settings != null) {
      await settings.save();
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRouter.gameRoute);
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EA),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: _complete,
                  child: const Text('Skip Tutorial'),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 24),
                    Icon(page.icon, size: 80, color: const Color(0xFF79A05B)),
                    const SizedBox(height: 24),
                    Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF4A6741),
                          ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      page.body,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF6B7A61),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 36),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pages.length,
                        (index) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentPage == index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentPage == index
                                ? const Color(0xFF79A05B)
                                : const Color(0xFFC9C0B2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    SizedBox(
                      width: 220,
                      child: ElevatedButton(
                        onPressed: _nextPage,
                        child: Text(isLast ? 'Start Game' : 'Next'),
                      ),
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
}

class _OnboardingPage {
  const _OnboardingPage({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;
}
