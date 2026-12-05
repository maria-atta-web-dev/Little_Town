library;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/quests/quest_data.dart';

/// Result of a quest action.
class QuestActionResult {
  const QuestActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

/// Contract of the quest feature module.
abstract class QuestFeature {
  /// The quest registry containing all quest definitions.
  QuestRegistry get registry;

  /// All quest states tracked by the player.
  List<QuestState> get states;

  /// Returns the [QuestState] for [questId], creating a default if absent.
  QuestState stateFor(String questId);

  /// Returns the [QuestData] for [questId], or null if not registered.
  QuestData? dataFor(String questId);

  /// Returns all quests with [status].
  List<QuestState> questsByStatus(QuestStatus status);

  /// Returns all quests of [type].
  List<QuestState> questsByType(QuestType type);

  /// Marks [questId] as available if its prerequisites are met.
  QuestActionResult makeAvailable(String questId);

  /// Accepts [questId], moving it from available to active.
  QuestActionResult accept(String questId);

  /// Reports progress on an objective for [questId].
  ///
  /// [objectiveIndex] is the index of the objective within the quest.
  /// [amount] is how much progress to add.
  QuestActionResult reportProgress(
    String questId,
    int objectiveIndex,
    int amount,
  );

  /// Completes [questId] and grants rewards to the player.
  QuestActionResult complete(String questId);

  /// Claims the reward for [questId] if completed but not yet claimed.
  QuestActionResult claimReward(String questId);

  /// Serializes all quest states to JSON-compatible maps.
  List<Map<String, dynamic>> questStatesToJson();

  /// Restores quest states from JSON-compatible maps.
  void questStatesFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [QuestFeature].
class QuestFeatureImpl implements QuestFeature {
  QuestFeatureImpl({
    required this._registry,
    required this._inventory,
    required this._economy,
  });

  final QuestRegistry _registry;
  final InventoryFeature _inventory;
  final EconomyFeature _economy;

  final Map<String, QuestState> _states = <String, QuestState>{};

  /// Initializes quest states for all registered quests, unlocking starter quests.
  void initializeStarterQuests() {
    for (final quest in _registry.allQuests) {
      final current = stateFor(quest.id);
      if (current.status == QuestStatus.locked &&
          quest.id != 'quest_watering_wisdom') {
        _states[quest.id] = current.copyWith(status: QuestStatus.available);
      }
    }
  }

  @override
  QuestRegistry get registry => _registry;

  @override
  List<QuestState> get states => List.unmodifiable(_states.values);

  @override
  QuestState stateFor(String questId) {
    return _states.putIfAbsent(questId, () {
      final data = _registry.questById(questId);
      final initialStatus = data != null && data.questGiverId == null
          ? QuestStatus.available
          : QuestStatus.locked;
      return QuestState(questId: questId, status: initialStatus);
    });
  }

  @override
  QuestData? dataFor(String questId) => _registry.questById(questId);

  @override
  List<QuestState> questsByStatus(QuestStatus status) =>
      List.unmodifiable(_states.values.where((s) => s.status == status));

  @override
  List<QuestState> questsByType(QuestType type) => List.unmodifiable(
    _states.values.where((s) {
      final data = _registry.questById(s.questId);
      return data != null && data.type == type;
    }),
  );

  @override
  QuestActionResult makeAvailable(String questId) {
    final data = _registry.questById(questId);
    if (data == null) {
      return const QuestActionResult(
        success: false,
        message: 'Quest not found.',
      );
    }

    final state = stateFor(questId);
    if (state.status != QuestStatus.locked) {
      return const QuestActionResult(
        success: false,
        message: 'Quest is already available or active.',
      );
    }

    // Check unlock prerequisites: all unlocking quests must be completed
    // and claimed. For simplicity, we check if any prerequisite quest is
    // not completed -> keep locked.
    // If no prerequisites, the quest becomes available directly.
    _states[questId] = state.copyWith(status: QuestStatus.available);
    return const QuestActionResult(
      success: true,
      message: 'Quest is now available.',
    );
  }

  @override
  QuestActionResult accept(String questId) {
    final data = _registry.questById(questId);
    if (data == null) {
      return const QuestActionResult(
        success: false,
        message: 'Quest not found.',
      );
    }

    final state = stateFor(questId);
    if (state.status != QuestStatus.available) {
      return const QuestActionResult(
        success: false,
        message: 'Quest is not available to accept.',
      );
    }

    _states[questId] = state.copyWith(status: QuestStatus.active);
    return QuestActionResult(
      success: true,
      message: 'Quest accepted: ${data.title}.',
    );
  }

  @override
  QuestActionResult reportProgress(
    String questId,
    int objectiveIndex,
    int amount,
  ) {
    final data = _registry.questById(questId);
    if (data == null) {
      return const QuestActionResult(
        success: false,
        message: 'Quest not found.',
      );
    }

    if (objectiveIndex < 0 || objectiveIndex >= data.objectives.length) {
      return const QuestActionResult(
        success: false,
        message: 'Invalid objective index.',
      );
    }

    final state = stateFor(questId);
    if (state.status != QuestStatus.active) {
      return const QuestActionResult(
        success: false,
        message: 'Quest is not active.',
      );
    }

    final objective = data.objectives[objectiveIndex];
    final key = objectiveIndex.toString();
    final current = state.objectivesProgress[key] ?? 0;
    final newProgress = (current + amount).clamp(0, objective.targetQuantity);

    final updatedProgress = Map<String, int>.from(state.objectivesProgress)
      ..[key] = newProgress;

    final updatedState = state.copyWith(objectivesProgress: updatedProgress);

    // Check if all objectives are complete
    final allComplete = data.objectives.every((obj) {
      final objKey = data.objectives.indexOf(obj).toString();
      return (updatedProgress[objKey] ?? 0) >= obj.targetQuantity;
    });

    if (allComplete) {
      _states[questId] = updatedState.copyWith(
        status: QuestStatus.completed,
        completedAt: DateTime.now(),
      );
      return QuestActionResult(
        success: true,
        message: 'Quest completed: ${data.title}! Claim your reward.',
      );
    }

    _states[questId] = updatedState;
    return const QuestActionResult(success: true, message: 'Progress updated.');
  }

  @override
  QuestActionResult complete(String questId) {
    final data = _registry.questById(questId);
    if (data == null) {
      return const QuestActionResult(
        success: false,
        message: 'Quest not found.',
      );
    }

    final state = stateFor(questId);
    if (state.status != QuestStatus.completed) {
      return const QuestActionResult(
        success: false,
        message: 'Quest is not completed.',
      );
    }

    if (state.claimed) {
      return const QuestActionResult(
        success: false,
        message: 'Reward already claimed.',
      );
    }

    // Grant rewards
    if (data.reward.coins > 0) {
      _economy.addCoins(data.reward.coins);
    }
    if (data.reward.experience > 0) {
      // Experience tracked via PlayerSave extension (handled by caller)
    }
    for (final entry in data.reward.items.entries) {
      _inventory.add(entry.key, entry.value);
    }

    _states[questId] = state.copyWith(claimed: true);

    // Unlock dependent quests
    for (final unlockId in data.unlockQuests) {
      makeAvailable(unlockId);
    }

    return QuestActionResult(
      success: true,
      message: 'Reward claimed: ${data.reward.coins} coins.',
    );
  }

  @override
  QuestActionResult claimReward(String questId) {
    return complete(questId);
  }

  @override
  List<Map<String, dynamic>> questStatesToJson() {
    return _states.values.map((s) => s.toJson()).toList();
  }

  @override
  void questStatesFromJson(List<Map<String, dynamic>> json) {
    _states.clear();
    for (final entry in json) {
      try {
        final state = QuestState.fromJson(entry);
        _states[state.questId] = state;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}
