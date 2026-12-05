import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_theme.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: CozyPalette.forestGreen,
            ),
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

    final isHighlighted =
        state.status == QuestStatus.completed && !state.claimed;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cozyCard(selected: isHighlighted, radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isHighlighted
                  ? CozyPalette.honeyGold.withValues(alpha: 0.2)
                  : CozyPalette.warmSand,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isHighlighted
                  ? Icons.emoji_events
                  : (state.status == QuestStatus.active
                        ? Icons.explore
                        : Icons.assignment),
              color: isHighlighted
                  ? CozyPalette.honeyGold
                  : CozyPalette.forestGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: CozyPalette.inkDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: CozyPalette.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                ...data.objectives.asMap().entries.map((entry) {
                  final index = entry.key;
                  final objective = entry.value;
                  final current =
                      state.objectivesProgress[index.toString()] ?? 0;
                  final progress = (current / objective.targetQuantity).clamp(
                    0.0,
                    1.0,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppTheme.formatDisplayId(objective.targetId)}: $current / ${objective.targetQuantity}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: CozyPalette.inkDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: CozyPalette.warmSand,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              CozyPalette.meadowGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                Text(
                  'Reward: ${data.reward.coins} coins${data.reward.items.isNotEmpty ? ' + ${data.reward.items.entries.map((e) => '${AppTheme.formatDisplayId(e.key)} x${e.value}').join(', ')}' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.honeyGold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildActionButton(state, data) ?? const SizedBox.shrink(),
        ],
      ),
    );
  }

  Widget? _buildActionButton(QuestState state, QuestData data) {
    switch (state.status) {
      case QuestStatus.available:
        return ElevatedButton(
          onPressed: () {
            final result = widget.questFeature.accept(data.id);
            if (result.success) {
              setState(() {});
            }
          },
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(70, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: const Text('Accept'),
        );
      case QuestStatus.completed:
        if (!state.claimed) {
          return ElevatedButton(
            onPressed: () {
              final result = widget.questFeature.claimReward(data.id);
              if (result.success) {
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: CozyPalette.honeyGold,
              foregroundColor: Colors.white,
              minimumSize: const Size(70, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text('Claim'),
          );
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE7F2DD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Claimed',
            style: TextStyle(
              color: CozyPalette.forestGreen,
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      case QuestStatus.active:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: CozyPalette.warmSand,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Active',
            style: TextStyle(
              color: CozyPalette.timberBrown,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      case QuestStatus.locked:
        return const Text(
          'Locked',
          style: TextStyle(color: CozyPalette.inkMuted, fontSize: 12),
        );
    }
  }
}
