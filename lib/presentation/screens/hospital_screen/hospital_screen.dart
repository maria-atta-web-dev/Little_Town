import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';

/// Friendly Town Clinic / Hospital care screen integrated with player energy.
class HospitalScreen extends StatefulWidget {
  const HospitalScreen({
    super.key,
    required this.economy,
    required this.energyProvider,
    required this.onFirstAid,
    required this.onCheckup,
    required this.onClose,
  });

  final EconomyFeature economy;
  final int Function() energyProvider;
  final ({bool success, String message}) Function() onFirstAid;
  final ({bool success, String message}) Function() onCheckup;
  final VoidCallback onClose;

  @override
  State<HospitalScreen> createState() => _HospitalScreenState();
}

class _HospitalScreenState extends State<HospitalScreen> {
  bool _processing = false;
  String? _status;
  bool _statusError = false;

  void _runService(({bool success, String message}) Function() action) {
    if (_processing) return;
    _processing = true;
    try {
      final res = action();
      setState(() {
        _status = res.message;
        _statusError = !res.success;
      });
    } finally {
      _processing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final energy = widget.energyProvider();
    final coins = widget.economy.coins;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Town Clinic'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: AppTheme.cozyCard(radius: 16),
            child: Text(
              '$coins c',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: CozyPalette.inkDark,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFF4FA2B8),
                        child: Icon(
                          Icons.local_hospital,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Dr. Sana & Nurse Nadia',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: CozyPalette.inkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Welcome to the Town Clinic! Sit in our waiting room or rest in the examination room whenever farm chores wear you out.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: CozyPalette.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Current Energy: $energy%',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: (energy / 100).clamp(0.0, 1.0),
                      backgroundColor: CozyPalette.sandBorder,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        energy >= 60
                            ? CozyPalette.forestGreen
                            : CozyPalette.honeyGold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_status != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: AppTheme.cozyCard(radius: 10),
                child: Text(
                  _status!,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _statusError
                        ? CozyPalette.terracotta
                        : CozyPalette.forestGreen,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Warm Rest & Herbal Tea',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Free cozy rest in the exam room. Restores tired energy up to 60%.',
                    style: TextStyle(fontSize: 12, color: CozyPalette.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: energy < 60
                          ? () => _runService(widget.onFirstAid)
                          : null,
                      child: const Text('First Aid (Free)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Full Wellness Checkup',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Complete tonic and checkup with Dr. Sana. Restores energy to 100%.',
                    style: TextStyle(fontSize: 12, color: CozyPalette.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: energy < 100 && coins >= 15
                          ? () => _runService(widget.onCheckup)
                          : null,
                      child: const Text('Checkup (15 c)'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
