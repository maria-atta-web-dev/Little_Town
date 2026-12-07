library;

/// Category of a quest, used for filtering and tracking.
enum QuestType {
  mainStory,
  farming,
  villagerRequest,
  gathering,
  fishing,
  crafting,
  cooking,
  daily,
}

/// Current status of a quest instance.
enum QuestStatus { locked, available, active, completed }

/// Type of quest objective, determining how progress is tracked.
enum ObjectiveType {
  harvestCrop,
  catchFish,
  craftItem,
  cookItem,
  talkToNpc,
  giveGift,
  earnCoins,
  feedAnimal,
  collectProduct,
  sellItem,
  buyItem,
  enterBuilding,
  hireWorker,
  waterCrop,
  eatFood,
  sleepDay,
}

/// A single objective within a quest.
///
/// [type] determines what action counts toward progress.
/// [targetId] is the item ID, NPC ID, or other reference being tracked.
/// [targetQuantity] is how many completions are required.
/// [currentProgress] is the current count (0 to targetQuantity).
class QuestObjective {
  const QuestObjective({
    required this.type,
    required this.targetId,
    required this.targetQuantity,
    this.currentProgress = 0,
  });

  final ObjectiveType type;
  final String targetId;
  final int targetQuantity;
  final int currentProgress;

  /// Whether this objective is fully completed.
  bool get isComplete => currentProgress >= targetQuantity;

  /// Returns the remaining progress needed to complete this objective.
  int get remaining =>
      (targetQuantity - currentProgress).clamp(0, targetQuantity);

  QuestObjective copyWith({
    ObjectiveType? type,
    String? targetId,
    int? targetQuantity,
    int? currentProgress,
  }) {
    return QuestObjective(
      type: type ?? this.type,
      targetId: targetId ?? this.targetId,
      targetQuantity: targetQuantity ?? this.targetQuantity,
      currentProgress: currentProgress ?? this.currentProgress,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type.index,
      'targetId': targetId,
      'targetQuantity': targetQuantity,
      'currentProgress': currentProgress,
    };
  }

  factory QuestObjective.fromJson(Map<String, dynamic> json) {
    return QuestObjective(
      type: ObjectiveType.values[json['type'] as int],
      targetId: json['targetId'] as String,
      targetQuantity: json['targetQuantity'] as int,
      currentProgress: json['currentProgress'] as int? ?? 0,
    );
  }
}

/// Rewards granted when a quest is completed.
class QuestReward {
  const QuestReward({
    this.coins = 0,
    this.experience = 0,
    this.items = const <String, int>{},
  });

  final int coins;
  final int experience;
  final Map<String, int> items;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'coins': coins,
      'experience': experience,
      'items': items,
    };
  }

  factory QuestReward.fromJson(Map<String, dynamic> json) {
    return QuestReward(
      coins: json['coins'] as int? ?? 0,
      experience: json['experience'] as int? ?? 0,
      items:
          (json['items'] as Map?)?.map((k, v) => MapEntry('$k', v as int)) ??
          const <String, int>{},
    );
  }
}

/// Static data definition for a quest.
class QuestData {
  const QuestData({
    required this.id,
    required this.title,
    required this.description,
    required this.questGiverId,
    required this.type,
    required this.objectives,
    required this.reward,
    this.unlockQuests = const <String>[],
    this.availableFrom = 0,
    this.daily = false,
  });

  /// Unique quest identifier.
  final String id;

  /// Display title shown in the quest journal.
  final String title;

  /// Description of what the player needs to do.
  final String description;

  /// NPC ID that gives this quest, or null for system-given quests.
  final String? questGiverId;

  /// Category of the quest.
  final QuestType type;

  /// Objectives that must all be completed to finish the quest.
  final List<QuestObjective> objectives;

  /// Reward granted upon completion.
  final QuestReward reward;

  /// Quest IDs that are unlocked when this quest is completed.
  final List<String> unlockQuests;

  /// Seconds of day when this quest becomes available (0 = always).
  final int availableFrom;

  /// Whether this is a daily quest that resets each day.
  final bool daily;

  /// Whether all objectives are complete.
  bool get isObjectivesComplete =>
      objectives.isNotEmpty && objectives.every((o) => o.isComplete);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'description': description,
      'questGiverId': questGiverId,
      'type': type.index,
      'objectives': objectives.map((o) => o.toJson()).toList(),
      'reward': reward.toJson(),
      'unlockQuests': unlockQuests,
      'availableFrom': availableFrom,
      'daily': daily,
    };
  }

  factory QuestData.fromJson(Map<String, dynamic> json) {
    return QuestData(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      questGiverId: json['questGiverId'] as String?,
      type: QuestType.values[json['type'] as int],
      objectives:
          (json['objectives'] as List?)
              ?.map((o) => QuestObjective.fromJson(o as Map<String, dynamic>))
              .toList() ??
          const <QuestObjective>[],
      reward: QuestReward.fromJson(
        (json['reward'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      ),
      unlockQuests:
          (json['unlockQuests'] as List?)?.cast<String>() ?? const <String>[],
      availableFrom: json['availableFrom'] as int? ?? 0,
      daily: json['daily'] as bool? ?? false,
    );
  }
}

/// Runtime state of a quest instance.
class QuestState {
  const QuestState({
    required this.questId,
    this.status = QuestStatus.locked,
    this.objectivesProgress = const <String, int>{},
    this.completedAt,
    this.claimed = false,
  });

  final String questId;
  final QuestStatus status;
  final Map<String, int> objectivesProgress; // objectiveIndex -> progress
  final DateTime? completedAt;
  final bool claimed;

  /// Whether the quest has been completed and rewards claimed.
  bool get isFinished => status == QuestStatus.completed && claimed;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'questId': questId,
      'status': status.index,
      'objectivesProgress': objectivesProgress,
      'completedAt': completedAt?.toIso8601String(),
      'claimed': claimed,
    };
  }

  factory QuestState.fromJson(Map<String, dynamic> json) {
    return QuestState(
      questId: json['questId'] as String,
      status: QuestStatus.values[json['status'] as int],
      objectivesProgress:
          (json['objectivesProgress'] as Map?)?.map(
            (k, v) => MapEntry('$k', v as int),
          ) ??
          const <String, int>{},
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      claimed: json['claimed'] as bool? ?? false,
    );
  }

  QuestState copyWith({
    String? questId,
    QuestStatus? status,
    Map<String, int>? objectivesProgress,
    DateTime? completedAt,
    bool? claimed,
  }) {
    return QuestState(
      questId: questId ?? this.questId,
      status: status ?? this.status,
      objectivesProgress: objectivesProgress ?? this.objectivesProgress,
      completedAt: completedAt ?? this.completedAt,
      claimed: claimed ?? this.claimed,
    );
  }
}

/// Registry of all quest definitions.
class QuestRegistry {
  QuestRegistry();

  final Map<String, QuestData> _questsById = <String, QuestData>{};

  /// Registers a [quest] definition.
  void register(QuestData quest) {
    _questsById[quest.id] = quest;
  }

  /// Returns the quest with [id], or null if not found.
  QuestData? questById(String id) => _questsById[id];

  /// Returns all registered quests.
  List<QuestData> get allQuests => List.unmodifiable(_questsById.values);

  /// Returns all quests of [type].
  List<QuestData> questsByType(QuestType type) =>
      List.unmodifiable(_questsById.values.where((q) => q.type == type));
}

/// Creates the default quest registry with sample playable quests.
QuestRegistry createDefaultQuestRegistry() {
  final registry = QuestRegistry();

  registry.register(
    QuestData(
      id: 'story_day_1',
      title: 'Day 1: A New Beginning',
      description: 'Visit your farmhouse, meet Mara, care for hens, and sell at the market.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.talkToNpc,
          targetId: 'npc_mayor_mara',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.feedAnimal,
          targetId: 'any',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.sellItem,
          targetId: 'any',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(
        coins: 60,
        experience: 20,
        items: {'seed_carrot': 3, 'animal_feed': 3},
      ),
      unlockQuests: ['story_day_2'],
    ),
  );

  registry.register(
    QuestData(
      id: 'story_day_2',
      title: 'Day 2: A Growing Farm',
      description: 'Water 2 crops and harvest a fresh crop from your farm.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.waterCrop,
          targetId: 'any',
          targetQuantity: 2,
        ),
        QuestObjective(
          type: ObjectiveType.harvestCrop,
          targetId: 'any',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 80, experience: 25, items: {'seed_turnip': 4}),
      unlockQuests: ['story_day_3'],
    ),
  );

  registry.register(
    QuestData(
      id: 'story_day_3',
      title: 'Day 3: Life by the Lake',
      description: 'Catch a fish at the pond and sell it at the Market Stall.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.catchFish,
          targetId: 'any',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.sellItem,
          targetId: 'any',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(
        coins: 90,
        experience: 30,
        items: {'fishing_bait': 2},
      ),
      unlockQuests: ['story_day_4'],
    ),
  );

  registry.register(
    QuestData(
      id: 'story_day_4',
      title: 'Day 4: A Busy Town',
      description:
          'Visit the Supermarket to buy supplies and stop by the Cozy Bistro.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.enterBuilding,
          targetId: 'supermarket',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.buyItem,
          targetId: 'any',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.enterBuilding,
          targetId: 'restaurant',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(
        coins: 100,
        experience: 35,
        items: {'meal_pancakes': 1},
      ),
      unlockQuests: ['story_day_5'],
    ),
  );

  registry.register(
    QuestData(
      id: 'story_day_5',
      title: 'Day 5: Growing Together',
      description:
          'Collect animal products, harvest crops, and gift a neighbor.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.collectProduct,
          targetId: 'any',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.harvestCrop,
          targetId: 'any',
          targetQuantity: 2,
        ),
      ],
      reward: QuestReward(coins: 140, experience: 45),
      unlockQuests: ['story_day_6'],
    ),
  );

  registry.register(
    QuestData(
      id: 'story_day_6',
      title: 'Day 6: Farm Business',
      description: 'Visit the Hiring Office and hire your first farm worker.',
      type: QuestType.mainStory,
      questGiverId: 'story_chain',
      objectives: [
        QuestObjective(
          type: ObjectiveType.hireWorker,
          targetId: 'any',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 200, experience: 60),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_first_harvest',
      title: 'First Harvest',
      description: 'Harvest 3 turnips from your farm.',
      questGiverId: 'npc_farmer_tom',
      type: QuestType.farming,
      objectives: [
        QuestObjective(
          type: ObjectiveType.harvestCrop,
          targetId: 'turnip',
          targetQuantity: 3,
        ),
      ],
      reward: QuestReward(coins: 50, experience: 10, items: {'seed_carrot': 2}),
      unlockQuests: ['quest_watering_wisdom'],
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_watering_wisdom',
      title: 'Watering Wisdom',
      description: 'Water 5 crops on your farm.',
      questGiverId: 'npc_farmer_tom',
      type: QuestType.farming,
      objectives: [
        QuestObjective(
          type: ObjectiveType.harvestCrop,
          targetId: 'turnip',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 30, experience: 5),
      availableFrom: 3600,
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_gift_for_mara',
      title: 'A Gift for Mara',
      description: 'Give Mara a gift she will appreciate.',
      questGiverId: 'npc_mayor_mara',
      type: QuestType.villagerRequest,
      objectives: [
        QuestObjective(
          type: ObjectiveType.giveGift,
          targetId: 'npc_mayor_mara',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 40, experience: 15),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_fish_for_leo',
      title: "Leo's Catch",
      description: 'Catch 2 fish for Leo.',
      questGiverId: 'npc_fisher_leo',
      type: QuestType.fishing,
      objectives: [
        QuestObjective(
          type: ObjectiveType.catchFish,
          targetId: 'fish_minnow',
          targetQuantity: 2,
        ),
      ],
      reward: QuestReward(coins: 60, experience: 12),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_craft_fence',
      title: 'Fence for the Farm',
      description: 'Craft a wooden fence for your garden.',
      questGiverId: 'npc_carpenter_sam',
      type: QuestType.crafting,
      objectives: [
        QuestObjective(
          type: ObjectiveType.craftItem,
          targetId: 'wooden_fence',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 45, experience: 10),
    ),
  );

  return registry;
}

/// Registers cooperative Living Neighbourhood community quests into [registry].
void registerCommunityQuests(QuestRegistry registry) {
  registry.register(
    QuestData(
      id: 'quest_community_garden',
      title: 'Blossoming Community Garden',
      description:
          'Help Elsa water the Community Garden bed and tend 2 farm crops.',
      questGiverId: 'npc_gardener_elsa',
      type: QuestType.villagerRequest,
      objectives: [
        QuestObjective(
          type: ObjectiveType.waterCrop,
          targetId: 'community_garden',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.waterCrop,
          targetId: 'any',
          targetQuantity: 2,
        ),
      ],
      reward: QuestReward(
        coins: 55,
        experience: 20,
        items: {'seed_strawberry': 2},
      ),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_community_delivery',
      title: 'Fresh Harvest for Nadia',
      description: 'Harvest 2 fresh crops or orchard fruits and share a gift with Nadia.',
      questGiverId: 'npc_baker_nadia',
      type: QuestType.villagerRequest,
      objectives: [
        QuestObjective(
          type: ObjectiveType.harvestCrop,
          targetId: 'any',
          targetQuantity: 2,
        ),
        QuestObjective(
          type: ObjectiveType.giveGift,
          targetId: 'npc_baker_nadia',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 75, experience: 25, items: {'food_bread': 2}),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_community_park_timber',
      title: 'Bench & Park Upkeep',
      description:
          'Craft a wooden fence or bench slat for Sam and check in with him.',
      questGiverId: 'npc_carpenter_sam',
      type: QuestType.villagerRequest,
      objectives: [
        QuestObjective(
          type: ObjectiveType.craftItem,
          targetId: 'wooden_fence',
          targetQuantity: 1,
        ),
        QuestObjective(
          type: ObjectiveType.talkToNpc,
          targetId: 'npc_carpenter_sam',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 60, experience: 18),
    ),
  );

  registry.register(
    QuestData(
      id: 'quest_community_helpers_care',
      title: 'Caring for Farm & Park',
      description:
          'Feed 2 animals on your farm and say hello to Sara in the safe park.',
      questGiverId: 'npc_resident_ayesha',
      type: QuestType.villagerRequest,
      objectives: [
        QuestObjective(
          type: ObjectiveType.feedAnimal,
          targetId: 'any',
          targetQuantity: 2,
        ),
        QuestObjective(
          type: ObjectiveType.talkToNpc,
          targetId: 'npc_child_sara',
          targetQuantity: 1,
        ),
      ],
      reward: QuestReward(coins: 65, experience: 20, items: {'feed_hay': 2}),
    ),
  );
}
