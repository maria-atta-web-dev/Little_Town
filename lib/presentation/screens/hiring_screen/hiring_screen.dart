import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/workers/workers.dart';

/// Worker Hiring Office & Farm Management screen.
class HiringScreen extends StatefulWidget {
  const HiringScreen({
    super.key,
    required this.workersFeature,
    required this.economy,
    required this.farmStage,
    required this.onHireWorker,
    required this.onChanged,
    required this.onClose,
  });

  final WorkersFeatureImpl workersFeature;
  final EconomyFeature economy;
  final int farmStage;
  final ({bool success, String message}) Function(WorkerCatalogEntry entry)
  onHireWorker;
  final VoidCallback onChanged;
  final VoidCallback onClose;

  @override
  State<HiringScreen> createState() => _HiringScreenState();
}

class _HiringScreenState extends State<HiringScreen> {
  bool _showCatalog = true;
  String? _status;

  static const List<({String id, String label})> _zones = [
    (id: 'crop_field', label: 'Crop Field'),
    (id: 'enclosure_chicken', label: 'Poultry Yard'),
    (id: 'enclosure_cow', label: 'Cow Pasture'),
    (id: 'enclosure_sheep', label: 'Sheep Meadow'),
    (id: 'enclosure_duck', label: 'Duck Pond'),
    (id: 'enclosure_goat', label: 'Goat Pen'),
    (id: 'enclosure_rabbit', label: 'Rabbit Hutch'),
    (id: 'fishing_pond', label: 'Fishing Lake'),
    (id: 'farm_hub', label: 'Farm Hub'),
  ];

  String get _stageTitle {
    return switch (widget.farmStage) {
      1 => 'Stage 1: Beginner Farmer',
      2 => 'Stage 2: Growing Farmer',
      3 => 'Stage 3: Successful Farm Owner',
      _ => 'Stage 4: Farm Business Owner',
    };
  }

  @override
  Widget build(BuildContext context) {
    final hired = widget.workersFeature.hiredWorkers;
    final catalog = widget.workersFeature.catalog;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Worker Hiring Office'),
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
              '${widget.economy.coins} c',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: CozyPalette.inkDark,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: AppTheme.cozyCard(radius: 12),
                child: Text(
                  _stageTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.forestGreen,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Hire Workers'),
                      selected: _showCatalog,
                      onSelected: (_) => setState(() => _showCatalog = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: Text('My Team (${hired.length})'),
                      selected: !_showCatalog,
                      onSelected: (_) => setState(() => _showCatalog = false),
                    ),
                  ),
                ],
              ),
            ),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: AppTheme.cozyCard(radius: 10),
                  child: Text(
                    _status!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: CozyPalette.inkDark,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _showCatalog ? _buildCatalog(catalog) : _buildTeam(hired),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalog(List<WorkerCatalogEntry> catalog) {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: catalog.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = catalog[index];
        final alreadyHired = widget.workersFeature.workerById(entry.id) != null;
        final stageMet = widget.farmStage >= entry.requiredFarmStage;
        final affordable = widget.economy.canAfford(entry.hireCost);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: AppTheme.cozyCard(radius: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: entry.shirtColor,
                    child: Text(
                      entry.name[0],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.name} • ${entry.title}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: CozyPalette.inkDark,
                          ),
                        ),
                        Text(
                          'Hire: ${entry.hireCost}c • Salary: ${entry.dailySalary}c/day • Stage ${entry.requiredFarmStage}+',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: CozyPalette.honeyGold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                entry.responsibility,
                style: const TextStyle(
                  fontSize: 12,
                  color: CozyPalette.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: alreadyHired
                    ? const Chip(label: Text('Hired'))
                    : ElevatedButton(
                        onPressed: stageMet && affordable
                            ? () {
                                final res = widget.onHireWorker(entry);
                                setState(() => _status = res.message);
                                widget.onChanged();
                              }
                            : null,
                        child: Text(
                          !stageMet
                              ? 'Unlock Stage ${entry.requiredFarmStage}'
                              : 'Hire (${entry.hireCost}c)',
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTeam(List<HiredWorker> hired) {
    if (hired.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No workers hired yet.\nVisit "Hire Workers" once you save enough coins!',
            textAlign: TextAlign.center,
            style: TextStyle(color: CozyPalette.inkMuted),
          ),
        ),
      );
    }

    final dailyPayroll = hired.fold<int>(0, (sum, w) => sum + w.dailySalary);

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: hired.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: AppTheme.cozyCard(radius: 10),
            child: Text(
              'Active Team: ${hired.length} • Daily Payroll: $dailyPayroll c/day',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: CozyPalette.inkDark,
                fontSize: 12.5,
              ),
            ),
          );
        }
        final w = hired[index - 1];
        final cat = widget.workersFeature.catalogEntryFor(w.id);
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: AppTheme.cozyCard(radius: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${w.name} (${cat?.title ?? w.profession.name}) • Skill Lv.${w.skillLevel}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: CozyPalette.inkDark,
                      ),
                    ),
                  ),
                  Text(
                    '${w.dailySalary}c/day',
                    style: const TextStyle(
                      fontSize: 12,
                      color: CozyPalette.honeyGold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                w.pausedForUnpaidSalary
                    ? 'Status: Paused (Salary unpaid)'
                    : (w.isPaused
                          ? 'Status: Paused • Tasks: ${w.tasksCompleted}'
                          : 'Status: Active • Tasks: ${w.tasksCompleted}'),
                style: TextStyle(
                  fontSize: 12,
                  color: w.pausedForUnpaidSalary
                      ? CozyPalette.terracotta
                      : CozyPalette.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: _zones.any((z) => z.id == w.assignedZone)
                        ? w.assignedZone
                        : _zones.first.id,
                    items: [
                      for (final z in _zones)
                        DropdownMenuItem<String>(
                          value: z.id,
                          child: Text(
                            z.label,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                    ],
                    onChanged: (nextZone) {
                      if (nextZone == null) return;
                      widget.workersFeature.reassignZone(w.id, nextZone);
                      setState(() => _status = 'Reassigned ${w.name}.');
                      widget.onChanged();
                    },
                  ),
                  if (w.pausedForUnpaidSalary)
                    ElevatedButton(
                      onPressed: () {
                        final res = widget.workersFeature.payAndResume(
                          w.id,
                          widget.economy,
                        );
                        setState(() => _status = res.message);
                        widget.onChanged();
                      },
                      child: const Text('Pay & Resume'),
                    )
                  else
                    OutlinedButton(
                      onPressed: () {
                        widget.workersFeature.togglePause(w.id);
                        setState(() {});
                        widget.onChanged();
                      },
                      child: Text(w.isPaused ? 'Resume' : 'Pause'),
                    ),
                  TextButton(
                    onPressed: () {
                      widget.workersFeature.dismissWorker(w.id);
                      setState(() => _status = 'Dismissed ${w.name}.');
                      widget.onChanged();
                    },
                    child: const Text(
                      'Dismiss',
                      style: TextStyle(color: CozyPalette.terracotta),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
