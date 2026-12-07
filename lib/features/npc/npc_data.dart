import 'dart:ui' as ui;

import 'package:vector_math/vector_math.dart';

/// Role or occupation of an NPC in the town.
enum NPCRole {
  shopkeeper,
  farmer,
  gardener,
  fisher,
  carpenter,
  baker,
  child,
  resident,
}

/// NPC personality type affecting dialogue tone.
enum NPCPersonality { cheerful, gruff, gentle, curious, calm, energetic }

/// A single entry in an NPC's daily schedule.
class ScheduleEntry {
  const ScheduleEntry({
    required this.startSecond,
    required this.endSecond,
    required this.location,
    this.action = 'idle',
  });

  /// Start of the time window in seconds of day (0 = midnight).
  final int startSecond;

  /// End of the time window in seconds of day. May exceed 86400 for overnight.
  final int endSecond;

  /// World position for this schedule entry.
  final Vector2 location;

  /// Action the NPC performs at this location.
  final String action;

  /// Whether [secondsOfDay] falls within this entry's time window, including
  /// overnight ranges where [endSecond] > 86400.
  bool contains(int secondsOfDay) {
    if (secondsOfDay >= startSecond && secondsOfDay < endSecond) {
      return true;
    }
    if (endSecond > 86400 && secondsOfDay < endSecond - 86400) {
      return true;
    }
    return false;
  }
}

/// Data definition for a single NPC villager.
class NPCData {
  const NPCData({
    required this.id,
    required this.name,
    required this.role,
    required this.personality,
    required this.homeLocation,
    required this.preferredLocation,
    required this.schedule,
    required this.dialogue,
    this.assignedArea,
    this.giftPreferences = const <String, int>{},
    this.introDialogue = '',
    this.isFemale = false,
    this.isChild = false,
  });

  /// Unique identifier for this NPC.
  final String id;

  /// Display name of the NPC.
  final String name;

  /// Occupation or role in the town.
  final NPCRole role;

  /// Personality affecting dialogue tone.
  final NPCPersonality personality;

  /// World position outside the NPC's home entrance.
  final Vector2 homeLocation;

  /// World position where the NPC prefers to spend daytime hours.
  final Vector2 preferredLocation;

  /// Valid movement boundary rectangle keeping the NPC in its assigned area.
  final ui.Rect? assignedArea;

  /// Daily schedule entries ordered by time.
  final List<ScheduleEntry> schedule;

  /// Dialogue lines keyed by context.
  final Map<String, List<String>> dialogue;

  /// Item id -> friendship change for gifts.
  final Map<String, int> giftPreferences;

  /// Dialogue shown when first meeting the NPC.
  final String introDialogue;

  /// Whether the villager uses a female character model and styling.
  final bool isFemale;

  /// Whether the villager is a child restricted to designated safe play areas.
  final bool isChild;

  /// Returns the schedule entry active at [secondsOfDay], or null.
  ScheduleEntry? entryAt(int secondsOfDay) {
    for (final entry in schedule) {
      if (entry.contains(secondsOfDay)) {
        return entry;
      }
    }
    return null;
  }
}

/// Friendship and social memory state for a single NPC.
class NPCFriendship {
  NPCFriendship({
    required this.npcId,
    this.friendshipPoints = 0,
    this.timesTalked = 0,
    this.timesGifted = 0,
    this.lastGiftedAt,
    this.lastTalkedDay = 0,
    this.lastActivity = 'idle',
  });

  final String npcId;
  int friendshipPoints;
  int timesTalked;
  int timesGifted;
  DateTime? lastGiftedAt;
  int lastTalkedDay;
  String lastActivity;

  /// Friendship level derived from points (0 = stranger, 5 = best friend).
  int get level {
    if (friendshipPoints >= 100) return 5;
    if (friendshipPoints >= 75) return 4;
    if (friendshipPoints >= 50) return 3;
    if (friendshipPoints >= 25) return 2;
    if (friendshipPoints >= 5) return 1;
    return 0;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'npcId': npcId,
      'friendshipPoints': friendshipPoints,
      'timesTalked': timesTalked,
      'timesGifted': timesGifted,
      'lastGiftedAt': lastGiftedAt?.toIso8601String(),
      'lastTalkedDay': lastTalkedDay,
      'lastActivity': lastActivity,
    };
  }

  factory NPCFriendship.fromJson(Map<String, dynamic> json) {
    return NPCFriendship(
      npcId: json['npcId'] as String? ?? '',
      friendshipPoints: _readInt(json, 'friendshipPoints') ?? 0,
      timesTalked: _readInt(json, 'timesTalked') ?? 0,
      timesGifted: _readInt(json, 'timesGifted') ?? 0,
      lastGiftedAt: _readDateTime(json, 'lastGiftedAt'),
      lastTalkedDay: _readInt(json, 'lastTalkedDay') ?? 0,
      lastActivity: json['lastActivity'] as String? ?? 'idle',
    );
  }

  static int? _readInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _readDateTime(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

/// A single line of dialogue spoken by an NPC.
class DialogueLine {
  const DialogueLine({
    required this.text,
    this.friendshipMin = 0,
    this.context = 'general',
  });

  final String text;
  final int friendshipMin;
  final String context;

  bool isAvailable(int friendshipLevel) => friendshipLevel >= friendshipMin;
}

/// A dialogue node with multiple possible lines and optional choices.
class DialogueNode {
  const DialogueNode({
    required this.id,
    required this.lines,
    this.choices = const <DialogueChoice>[],
    this.isEnd = false,
  });

  final String id;
  final List<DialogueLine> lines;
  final List<DialogueChoice> choices;
  final bool isEnd;

  List<DialogueLine> availableLines(int friendshipLevel) {
    return lines.where((l) => l.isAvailable(friendshipLevel)).toList();
  }
}

/// A player response choice in a dialogue.
class DialogueChoice {
  const DialogueChoice({
    required this.id,
    required this.text,
    required this.nextNodeId,
    this.friendshipChange = 0,
  });

  final String id;
  final String text;
  final String nextNodeId;
  final int friendshipChange;
}

/// Registry of all NPC data definitions.
class NPCRegistry {
  NPCRegistry();

  final Map<String, NPCData> _npcsById = <String, NPCData>{};

  void register(NPCData npc) {
    _npcsById[npc.id] = npc;
  }

  NPCData? npcById(String id) => _npcsById[id];

  List<NPCData> get allNPCs => List.unmodifiable(_npcsById.values);

  List<NPCData> get allNPCsSorted {
    final list = allNPCs.toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }
}

/// Creates the default NPC registry with 6 villagers placed on valid town and
/// cottage locations outside player crop plots and animal enclosures.
NPCRegistry createDefaultNPCRegistry() {
  final registry = NPCRegistry();

  // 1. Mara — General store owner & Mayor (Storefront & Town Square)
  registry.register(
    NPCData(
      id: 'npc_mayor_mara',
      name: 'Mara',
      role: NPCRole.shopkeeper,
      personality: NPCPersonality.cheerful,
      isFemale: true,
      homeLocation: Vector2(745, 226),
      preferredLocation: Vector2(597, 244),
      assignedArea: const ui.Rect.fromLTWH(525, 226, 260, 80),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(597, 244),
          action: 'tending_shop',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 14 * 3600,
          location: Vector2(648, 250),
          action: 'eating_lunch',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(597, 244),
          action: 'tending_shop',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(579, 289),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 22 * 3600,
          location: Vector2(745, 226),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 22 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(745, 226),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Hello! Welcome to our little town!',
          'Good to see you, neighbor! Fresh seeds are ready in the store.',
          'How is your cozy farm coming along today?',
          'Every neighbor pitching in makes our town feel truly alive!',
        ],
        'how_are_you': [
          'I am feeling wonderful! The sunshine makes everyone smile.',
          'Business is lively today—folks love fresh farm produce!',
        ],
        'community': [
          'Every evening I rest on the town bench to greet neighbors after shop hours.',
          'Elsa and Nadia keep our community garden blooming all week long!',
        ],
        'help': [
          'If you grow crops or collect fresh eggs, you can sell them or share gifts with neighbors!',
          'Step up to the General Store door anytime you need seeds or snacks.',
        ],
        'farewell': [
          'Come back anytime!',
          'Have a bright, happy day on the farm!',
        ],
        'gift_response': [
          'Thank you so much! This is wonderful!',
          'How thoughtful of you—I love it!',
        ],
      },
      giftPreferences: {
        'material_wood': 5,
        'material_stone': 5,
        'food_bread': 10,
        'food_apple': 15,
        'animal_product_egg': 12,
        'craft_fertilizer': 8,
      },
      introDialogue: "Hello! I'm Mara, Mayor and General Store owner. Everything you need for your farm is right here!",
    ),
  );

  // 2. Tom — Friendly neighboring farmer (stays in his cottage yard & north lane,
  // strictly outside the player's crop plots)
  registry.register(
    NPCData(
      id: 'npc_farmer_tom',
      name: 'Tom',
      role: NPCRole.farmer,
      personality: NPCPersonality.calm,
      homeLocation: Vector2(99, 410),
      preferredLocation: Vector2(176, 422),
      assignedArea: const ui.Rect.fromLTWH(55, 396, 195, 52),
      schedule: [
        ScheduleEntry(
          startSecond: 5 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(176, 422),
          action: 'tending_yard',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(99, 410),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 16 * 3600,
          location: Vector2(176, 422),
          action: 'tending_yard',
        ),
        ScheduleEntry(
          startSecond: 16 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(99, 410),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 5 * 3600 + 86400,
          location: Vector2(99, 410),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Morning, neighbor! Your soil looks rich and ready today.',
          'A good harvest starts with careful watering!',
          'Look at those tidy rows in your garden!',
        ],
        'how_are_you': [
          'Doing great! Enjoying the fresh country breeze from my porch.',
          'Nice and peaceful out here today.',
        ],
        'help': [
          'Use the Hoe to till soil, plant Seeds, and Water them so they grow faster!',
          'Remember to feed your chickens, sheep, and cow using the feeding stations!',
        ],
        'farewell': ['Happy farming!', 'See you around the neighborhood!'],
        'gift_response': [
          'Good quality supplies! Thank you, friend.',
          'I really appreciate that, neighbor!',
        ],
      },
      giftPreferences: {
        'seed_turnip': 5,
        'seed_carrot': 5,
        'seed_tomato': 8,
        'craft_fertilizer': 12,
        'material_wood': 3,
      },
      introDialogue: "I'm Tom, your neighbor across the lane! Let me know if you want farming tips.",
    ),
  );

  // 3. Elsa — Town gardener (Community Garden & her front yard)
  registry.register(
    NPCData(
      id: 'npc_gardener_elsa',
      name: 'Elsa',
      role: NPCRole.gardener,
      personality: NPCPersonality.gentle,
      isFemale: true,
      homeLocation: Vector2(747, 556),
      preferredLocation: Vector2(676, 402),
      assignedArea: const ui.Rect.fromLTWH(645, 275, 165, 295),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(676, 402),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(747, 556),
          action: 'eating_lunch',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 15 * 3600,
          location: Vector2(676, 402),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 15 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(749, 293),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 19 * 3600,
          location: Vector2(747, 556),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 19 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(747, 556),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'The flowers in the community garden are blooming brightly!',
          'Hello, friend! Every little sprout has a cheerful story.',
          'Isn’t the garden air lovely today?',
        ],
        'how_are_you': [
          'So relaxed! Watching butterflies among the blossoms always cheers me up.',
          'I feel peaceful and happy tending the flowers.',
        ],
        'community': [
          'Walk up to the Community Garden anytime and give it a splash of water with me!',
          'Nadia and Ayesha help me rotate the flowerbeds so every season shines.',
        ],
        'help': [
          'Watering your crops each day helps them grow much faster!',
          'Plant fiber makes great feed for your farm animals too.',
        ],
        'farewell': [
          'Enjoy the sunshine and flowers!',
          'See you soon, neighbor.',
        ],
        'gift_response': [
          'How thoughtful of you! Thank you kindly.',
          'What a lovely gift!',
        ],
      },
      giftPreferences: {
        'food_apple': 10,
        'material_fiber': 5,
        'craft_fertilizer': 8,
        'material_stone': 3,
        'animal_product_milk': 10,
      },
      introDialogue:
          "I'm Elsa! I look after the town's community flower garden.",
    ),
  );

  // 4. Leo — Town fisher (Pond bank & his house front)
  registry.register(
    NPCData(
      id: 'npc_fisher_leo',
      name: 'Leo',
      role: NPCRole.fisher,
      personality: NPCPersonality.curious,
      homeLocation: Vector2(592, 608),
      preferredLocation: Vector2(530, 448),
      assignedArea: const ui.Rect.fromLTWH(520, 408, 132, 214),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 10 * 3600,
          location: Vector2(530, 448),
          action: 'fishing',
        ),
        ScheduleEntry(
          startSecond: 10 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(592, 608),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(530, 448),
          action: 'fishing',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 21 * 3600,
          location: Vector2(592, 608),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 21 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(592, 608),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Hey there! The pond ripples look great for fishing today.',
          'Caught any minnows or carp yet?',
          'The water is calm and clear by the wooden bridge!',
        ],
        'how_are_you': [
          'Feeling patient and cheerful—just waiting for a big nibble!',
          'Couldn’t be better by the lakeside!',
        ],
        'help': [
          'Stand right beside the pond and tap Interact to cast your fishing line!',
          'When you see a bite, tap Reel Now before it swims away.',
        ],
        'farewell': ['Tight lines, friend!', 'Come fish by the pond anytime!'],
        'gift_response': [
          'Is that for me? Thanks a bunch!',
          'Awesome! I will put this to good use.',
        ],
      },
      giftPreferences: {'material_wood': 5, 'food_bread': 8, 'food_apple': 6},
      introDialogue: "I'm Leo! You can usually find me relaxing near the pond.",
    ),
  );

  // 5. Sam — Town carpenter (East plaza & his workshop house)
  registry.register(
    NPCData(
      id: 'npc_carpenter_sam',
      name: 'Sam',
      role: NPCRole.carpenter,
      personality: NPCPersonality.gruff,
      homeLocation: Vector2(842, 398),
      preferredLocation: Vector2(766, 306),
      assignedArea: const ui.Rect.fromLTWH(735, 254, 165, 162),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(766, 306),
          action: 'working_bench',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(842, 398),
          action: 'eating_lunch',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(766, 306),
          action: 'working_bench',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 19 * 3600,
          location: Vector2(749, 293),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 19 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(842, 398),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(842, 398),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Good day! Those animal fences look sturdy and neat.',
          'Solid timber keeps a whole farm running smoothly.',
          'Building anything new today, neighbor?',
        ],
        'how_are_you': [
          'Busy crafting, just the way I like it!',
          'Tired hands, happy heart—plenty of good woodwork done.',
        ],
        'community': [
          'I oil the park benches every week so folks have a comfy place to sit.',
          'Craft a wooden fence anytime—strong craftsmanship keeps neighbors happy!',
        ],
        'help': [
          'Open Craft from the side menu to turn wood and fiber into fences or signs!',
          'You can open enclosure gates by walking up to them and tapping Interact.',
        ],
        'farewell': ['Keep building strong!', 'Catch you later, neighbor.'],
        'gift_response': [
          'Hey, sturdy materials! Thanks!',
          'Sam smiles warmly. "Much obliged!"',
        ],
      },
      giftPreferences: {
        'material_wood': 10,
        'material_stone': 8,
        'material_fiber': 3,
      },
      introDialogue:
          "I'm Sam, the town carpenter. I helped build the barn and fences!",
    ),
  );

  // 6. Luna — Friendly neighbor (Town plaza & her cottage)
  registry.register(
    NPCData(
      id: 'npc_resident_luna',
      name: 'Luna',
      role: NPCRole.resident,
      personality: NPCPersonality.energetic,
      isFemale: true,
      homeLocation: Vector2(657, 360),
      preferredLocation: Vector2(582, 308),
      assignedArea: const ui.Rect.fromLTWH(532, 224, 540, 150),
      schedule: [
        ScheduleEntry(
          startSecond: 8 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(582, 308),
          action: 'walking_town',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(1030, 238),
          action: 'shopping',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 16 * 3600,
          location: Vector2(685, 254),
          action: 'walking_town',
        ),
        ScheduleEntry(
          startSecond: 16 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(579, 289),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(657, 360),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 8 * 3600 + 86400,
          location: Vector2(657, 360),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          "Hi! I'm Luna! Isn't our neighborhood so cozy?",
          'Have you visited the chickens, sheep, and cow today?',
          'Every corner of town has something fun to explore!',
        ],
        'how_are_you': [
          'Super happy! I love walking along the sunny town paths!',
          'Full of energy and excited to say hi!',
        ],
        'community': [
          'Before lunch I pick up groceries at the Supermarket, then relax on the bench.',
          'Cashier Elena and Chef Omar keep the town shops bustling!',
        ],
        'help': [
          'Check your Quest Journal on the right menu for fun town missions!',
          'Each house has a front door you can walk inside and explore!',
        ],
        'farewell': ['Bye bye! See you later!', 'Have a wonderful adventure!'],
        'gift_response': [
          'Yay, a present for me! Thank you!',
          "You're the nicest neighbor ever!",
        ],
      },
      giftPreferences: {
        'food_apple': 10,
        'food_bread': 8,
        'special_lucky_coin': 20,
        'material_fiber': 4,
        'animal_product_wool': 14,
      },
      introDialogue:
          "Hi! I'm Luna! I love exploring town and meeting friendly neighbors.",
    ),
  );

  // 7. Nadia — Neighborhood baker (visits Market Stall, Community Garden & bench)
  registry.register(
    NPCData(
      id: 'npc_baker_nadia',
      name: 'Nadia',
      role: NPCRole.baker,
      personality: NPCPersonality.cheerful,
      isFemale: true,
      homeLocation: Vector2(840, 292),
      preferredLocation: Vector2(1181, 224),
      assignedArea: const ui.Rect.fromLTWH(680, 220, 560, 225),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(1181, 224),
          action: 'visiting_market_stall',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 14 * 3600,
          location: Vector2(718, 396),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(749, 293),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(840, 292),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Good morning! Fresh bread pairs wonderfully with orchard fruit!',
          'I stopped by the market stall—neighbors love your wool and eggs!',
        ],
        'how_are_you': [
          'Happy and busy! Helping water the community beds always brightens my day.',
        ],
        'help': [
          'Pack raw wool at the yard table or bring eggs and milk to the market stall!',
        ],
        'farewell': ['Warm wishes from the bakery!', 'See you soon, friend!'],
        'gift_response': ['Oh, fresh farm goods! Thank you so much!'],
      },
      giftPreferences: {
        'animal_product_egg': 12,
        'animal_product_milk': 12,
        'food_apple': 10,
        'packaged_wool': 15,
      },
      introDialogue: "I'm Nadia! I help tend the community garden and love visiting the market stall.",
    ),
  );

  // 8. Ayesha — Community caretaker & gardener (garden, park bench & playground supervision)
  registry.register(
    NPCData(
      id: 'npc_resident_ayesha',
      name: 'Ayesha',
      role: NPCRole.gardener,
      personality: NPCPersonality.gentle,
      isFemale: true,
      homeLocation: Vector2(822, 518),
      preferredLocation: Vector2(745, 408),
      assignedArea: const ui.Rect.fromLTWH(555, 270, 290, 270),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(745, 408),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 16 * 3600,
          location: Vector2(579, 289),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 16 * 3600,
          endSecond: 19 * 3600,
          location: Vector2(800, 448),
          action: 'supervising_play',
        ),
        ScheduleEntry(
          startSecond: 19 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(822, 518),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Hello! The community garden looks lush after morning watering.',
          'The neighborhood bench has such a peaceful breeze today.',
        ],
        'how_are_you': [
          'Relaxed and grateful to share such a caring neighborhood!',
        ],
        'help': [
          'Try planting saplings in your orchard and keeping them watered!',
        ],
        'farewell': ['Take good care, neighbor!'],
        'gift_response': ['Thank you! How kind of you to share!'],
      },
      giftPreferences: {'food_apple': 10, 'food_bread': 8, 'fruit_cherry': 12},
      introDialogue: "Hi! I'm Ayesha. I help water the town garden and look after the kids at the park.",
    ),
  );

  // 9. Sara — Child playing safely inside the Neighborhood Playground
  registry.register(
    NPCData(
      id: 'npc_child_sara',
      name: 'Sara',
      role: NPCRole.child,
      personality: NPCPersonality.energetic,
      isFemale: true,
      isChild: true,
      homeLocation: Vector2(836, 446),
      preferredLocation: Vector2(852, 438),
      assignedArea: const ui.Rect.fromLTWH(816, 418, 96, 60),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(842, 438),
          action: 'playing_slide',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(856, 464),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(872, 456),
          action: 'playing_toys',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(836, 446),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Hi! Come see our slide and sandbox in the safe playground!',
          'Zayd and I love playing with our yellow ball after morning snacks!',
        ],
        'how_are_you': ['Having the best playtime ever!'],
        'help': [
          'We always stay safely inside our park fence away from roads!',
        ],
        'farewell': ['Bye! Visit our playground again soon!'],
        'gift_response': ['Yay! Thank you so much!'],
      },
      giftPreferences: {'food_apple': 10, 'fruit_mango': 12, 'fruit_peach': 10},
      introDialogue:
          "Hi! I'm Sara! I play right here in the neighborhood park.",
    ),
  );

  // 10. Zayd — Child playing safely inside the Neighborhood Playground
  registry.register(
    NPCData(
      id: 'npc_child_zayd',
      name: 'Zayd',
      role: NPCRole.child,
      personality: NPCPersonality.curious,
      isChild: true,
      homeLocation: Vector2(890, 446),
      preferredLocation: Vector2(886, 458),
      assignedArea: const ui.Rect.fromLTWH(816, 418, 96, 60),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(886, 458),
          action: 'playing_ball',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(872, 466),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(864, 442),
          action: 'playing_together',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(890, 446),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Hello! Watch how high we bounce our ball in the park!',
          'Did you feed the baby chicks and bunnies on your farm today?',
        ],
        'how_are_you': ['Ready to play another round of tag with Sara!'],
        'help': [
          'Adults look after the gardens while we keep our toys tidy here!',
        ],
        'farewell': ['See ya later! Have fun farming!'],
        'gift_response': ['Awesome! Thanks, neighbor!'],
      },
      giftPreferences: {'food_apple': 10, 'food_bread': 8, 'fruit_cherry': 12},
      introDialogue: "Hi! I'm Zayd! Our playground is super fun and safe.",
    ),
  );

  // 11. Hassan — Town courier & evening gardener (morning store run, afternoon market, evening bench)
  registry.register(
    NPCData(
      id: 'npc_resident_hassan',
      name: 'Hassan',
      role: NPCRole.resident,
      personality: NPCPersonality.calm,
      homeLocation: Vector2(960, 444),
      preferredLocation: Vector2(1030, 236),
      assignedArea: const ui.Rect.fromLTWH(720, 224, 520, 236),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 10 * 3600,
          location: Vector2(1030, 236),
          action: 'shopping',
        ),
        ScheduleEntry(
          startSecond: 10 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(1181, 224),
          action: 'visiting_market_stall',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 14 * 3600,
          location: Vector2(960, 444),
          action: 'eating_lunch',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(745, 408),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(749, 293),
          action: 'sitting_bench',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(960, 444),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Good day, friend! Fresh supplies just arrived on the main avenue.',
          'Busy morning picking up flour and feed at the Supermarket!',
          'The afternoon breeze by the community garden feels wonderful.',
        ],
        'how_are_you': [
          'Doing well! Delivering parcels between shops keeps me active.',
          'Always happy to share a quiet bench chat after chores!',
        ],
        'community': [
          'Every neighbor has a role—Tom tends fields, Sam builds benches, and Elsa tends gardens.',
          'If you need cash safely stored, Teller Tariq at the Bank is right across the road.',
        ],
        'help': [
          'Visit the Supermarket to pick up saplings, seeds, or animal feed!',
          'You can sit and catch your breath on any wooden Park Bench in town.',
        ],
        'farewell': ['Safe travels along the avenues!', 'Catch you tomorrow!'],
        'gift_response': [
          'For me? That is very kind of you!',
          'Thank you! I really appreciate it.',
        ],
      },
      giftPreferences: {
        'food_bread': 10,
        'food_apple': 8,
        'fruit_orange': 12,
        'material_wood': 5,
      },
      introDialogue: "Hi, I'm Hassan! I help move supplies around town and tend the evening beds.",
    ),
  );

  return registry;
}
