import 'package:flutter/material.dart';

import 'package:my_little_town/features/quests/quests.dart';

/// Quest journal screen showing all quests grouped by status.
///
/// Displays locked, available, active, and completed quests with their
/// objectives, rewards, and progress. Players can accept available quests
/// and claim rewards for completed ones.
class QuestScreen extends StatefulWidget {
  const QuestScreen({
    super.key,
    required this.questFeature,
    required this.onClose,
  });

  final QuestFeatureImpl questFeature;
  final VoidCallback onClose;

  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quest Journal'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose,
        ),
      ),
      body: ListView(
        children: [
          _buildSection(
            'Available',
            widget.questFeature.questsByStatus(QuestStatus.available),
          ),
          _buildSection(
            'Active',
            widget.questFeature.questsByStatus(QuestStatus.active),
          ),
          _buildSection(
            'Completed',
            widget.questFeature.questsByStatus(QuestStatus.completed),
          ),
          _buildSection(
            'Locked',
            widget.questFeature.questsByStatus(QuestStatus.locked),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<QuestState> quests) {
    if (quests.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ...quests.map((state) => _buildQuestCard(state)),
      ],
    );
  }

  Widget _buildQuestCard(QuestState state) {
    final data = widget.questFeature.dataFor(state.questId);
    if (data == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        title: Text(data.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.description),
            const SizedBox(height: 8),
            ...data.objectives.asMap().entries.map((entry) {
              final index = entry.key;
              final objective = entry.value;
              final current = state.objectivesProgress[index.toString()] ?? 0;
              final progress = (current / objective.targetQuantity).clamp(
                0.0,
                1.0,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${objective.targetId} x${objective.targetQuantity}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  LinearProgressIndicator(value: progress),
                ],
              );
            }).toList(),
            const SizedBox(height: 8),
            Text(
              'Reward: ${data.reward.coins} coins${data.reward.items.isNotEmpty ? ', items' : ''}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.green),
            ),
          ],
        ),
        trailing: _buildActionButton(state, data),
      ),
    );
  }

  Widget? _buildActionButton(QuestState state, QuestData data) {
    switch (state.status) {
      case QuestStatus.available:
        return TextButton(
          onPressed: () {
            final result = widget.questFeature.accept(data.id);
            if (result.success) {
              setState(() {});
            }
          },
          child: const Text('Accept'),
        );
      case QuestStatus.completed:
        if (!state.claimed) {
          return TextButton(
            onPressed: () {
              final result = widget.questFeature.claimReward(data.id);
              if (result.success) {
                setState(() {});
              }
            },
            child: const Text('Claim'),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
          );
        }
        return const Text(
          'Claimed',
          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
        );
      case QuestStatus.active:
        return const Text('Active', style: TextStyle(color: Colors.blue));
      case QuestStatus.locked:
        return const Text('Locked', style: TextStyle(color: Colors.grey));
    }
  }
}
