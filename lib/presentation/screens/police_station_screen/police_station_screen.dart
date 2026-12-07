import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';

/// Friendly Town Police Station & Community Assistance screen.
class PoliceStationScreen extends StatefulWidget {
  const PoliceStationScreen({
    super.key,
    required this.safetyStatusProvider,
    required this.onCheckLostTools,
    required this.onOpenQuests,
    required this.onClose,
  });

  final ({
    int closedGates,
    int totalGates,
    int activeWorkers,
    String weatherSummary,
  })
  Function()
  safetyStatusProvider;
  final ({bool success, String message, String? restoredItemId}) Function()
  onCheckLostTools;
  final VoidCallback onOpenQuests;
  final VoidCallback onClose;

  @override
  State<PoliceStationScreen> createState() => _PoliceStationScreenState();
}

class _PoliceStationScreenState extends State<PoliceStationScreen> {
  bool _checking = false;
  String? _status;
  bool _statusInfoOnly = false;

  void _checkLostTools() {
    if (_checking) return;
    _checking = true;
    try {
      final res = widget.onCheckLostTools();
      setState(() {
        _status = res.message;
        _statusInfoOnly = !res.success;
      });
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.safetyStatusProvider();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Town Police Station'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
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
                        backgroundColor: Color(0xFF3E5F8A),
                        child: Icon(
                          Icons.local_police,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Officer Bilal • Community Help Desk',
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
                    'Hello neighbor! All paths, shops, and play areas are safe and peaceful today. Stop by anytime if you misplace your farming tools!',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: CozyPalette.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: AppTheme.cozyCard(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Community Safety Board',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Weather & Season: ${status.weatherSummary}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Farm Enclosure Gates Closed: ${status.closedGates} / ${status.totalGates}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Active Farm Helpers: ${status.activeWorkers}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status.closedGates == status.totalGates
                        ? 'Tip: Great job keeping every animal gate latched!'
                        : 'Tip: Remember to close open pasture gates after feeding.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CozyPalette.forestGreen,
                      fontWeight: FontWeight.w600,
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
                    color: _statusInfoOnly
                        ? CozyPalette.inkDark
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
                    'Lost & Found Locker',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Misplaced your starter Hoe or Watering Can? Check Lost & Found to reclaim it safely.',
                    style: TextStyle(fontSize: 12, color: CozyPalette.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _checkLostTools,
                      child: const Text('Lost & Found'),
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
                    'Community Missions',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'View active town errands and neighborhood goals.',
                    style: TextStyle(fontSize: 12, color: CozyPalette.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: () {
                        widget.onClose();
                        widget.onOpenQuests();
                      },
                      child: const Text('Town Quests'),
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
