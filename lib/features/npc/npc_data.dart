import 'package:vector_math/vector_math.dart';

/// Role or occupation of an NPC in the town.
enum NPCRole { shopkeeper, farmer, gardener, fisher, carpenter, resident }

/// NPC personality type affecting dialogue tone.
enum NPCPersonality { cheerful, gruff, gentle, curious, calm, energetic }

/// A single entry in an NPC's daily schedule.
///
/// [startSecond] and [endSecond] define the time window in seconds-of-day.
/// [location] is the world position the NPC moves to during this window.
/// [action] describes what the NPC does at that location.
class ScheduleEntry {
  const ScheduleEntry({
    required this.startSecond,
    required this.endSecond,
    required this.location,
    this.action = 'idle',
  });

  /// Start of the time window in seconds of day (0 = midnight).
  final int startSecond;

  /// End of the time window in seconds of day.
  final int endSecond;

  /// World position for this schedule entry.
  final Vector2 location;

  /// Action the NPC performs at this location.
  final String action;

  /// Whether [secondsOfDay] falls within this entry's time window.
  bool contains(int secondsOfDay) {
    return secondsOfDay >= startSecond && secondsOfDay < endSecond;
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
    this.giftPreferences = const <String, int>{},
    this.introDialogue = '',
  });

  /// Unique identifier for this NPC.
  final String id;

  /// Display name of the NPC.
  final String name;

  /// Occupation or role in the town.
  final NPCRole role;

  /// Personality affecting dialogue tone.
  final NPCPersonality personality;

  /// World position of the NPC's home.
  final Vector2 homeLocation;

  /// World position where the NPC prefers to spend time.
  final Vector2 preferredLocation;

  /// Daily schedule entries ordered by time.
  final List<ScheduleEntry> schedule;

  /// Dialogue lines keyed by context.
  final Map<String, List<String>> dialogue;

  /// Item id -> friendship change for gifts (positive or negative).
  final Map<String, int> giftPreferences;

  /// Dialogue shown when first meeting the NPC.
  final String introDialogue;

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

/// Friendship state for a single NPC.
class NPCFriendship {
  NPCFriendship({
    required this.npcId,
    this.friendshipPoints = 0,
    this.timesTalked = 0,
    this.timesGifted = 0,
    this.lastGiftedAt,
  });

  final String npcId;
  int friendshipPoints;
  int timesTalked;
  int timesGifted;
  DateTime? lastGiftedAt;

  /// Friendship level derived from points (0 = stranger, 5 = best friend).
  int get level {
    if (friendshipPoints >= 100) return 5;
    if (friendshipPoints >= 75) return 4;
    if (friendshipPoints >= 50) return 3;
    if (friendshipPoints >= 25) return 2;
    if (friendshipPoints >= 5) return 1;
    return 0;
  }

  /// Serializes to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'npcId': npcId,
      'friendshipPoints': friendshipPoints,
      'timesTalked': timesTalked,
      'timesGifted': timesGifted,
      'lastGiftedAt': lastGiftedAt?.toIso8601String(),
    };
  }

  /// Deserializes from a JSON-compatible map.
  factory NPCFriendship.fromJson(Map<String, dynamic> json) {
    return NPCFriendship(
      npcId: json['npcId'] as String? ?? '',
      friendshipPoints: _readInt(json, 'friendshipPoints') ?? 0,
      timesTalked: _readInt(json, 'timesTalked') ?? 0,
      timesGifted: _readInt(json, 'timesGifted') ?? 0,
      lastGiftedAt: _readDateTime(json, 'lastGiftedAt'),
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

  /// The spoken text.
  final String text;

  /// Minimum friendship level required to hear this line.
  final int friendshipMin;

  /// Context tag (e.g. 'greeting', 'farewell', 'gift_response').
  final String context;

  /// Whether this line is available at [friendshipLevel].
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

  /// Returns lines available at [friendshipLevel], in order.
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

/// Creates the default NPC registry with 6 original villagers.
NPCRegistry createDefaultNPCRegistry() {
  final registry = NPCRegistry();

  // 1. General store owner
  registry.register(
    NPCData(
      id: 'npc_mayor_mara',
      name: 'Mara',
      role: NPCRole.shopkeeper,
      personality: NPCPersonality.cheerful,
      homeLocation: Vector2(720, 180),
      preferredLocation: Vector2(550, 230),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(550, 230),
          action: 'tending_shop',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 14 * 3600,
          location: Vector2(620, 260),
          action: 'lunch_break',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 18 * 3600,
          location: Vector2(550, 230),
          action: 'tending_shop',
        ),
        ScheduleEntry(
          startSecond: 18 * 3600,
          endSecond: 22 * 3600,
          location: Vector2(720, 180),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 22 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(720, 180),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Welcome to the General Store! Need anything today?',
          'Good to see you, neighbor. Fresh seeds just came in.',
          "Mara smiles warmly. 'How's the farm coming along?'",
        ],
        'farewell': [
          'Come back anytime!',
          'Have a great day on the farm.',
          'Safe travels home.',
        ],
        'gift_response': [
          "Mara's eyes light up. 'Thank you, this is wonderful!'",
          'Mara nods appreciatively. "I can use this."',
        ],
      },
      giftPreferences: {
        'material_wood': 5,
        'material_stone': 5,
        'food_bread': 10,
        'food_apple': 15,
        'craft_fertilizer': 8,
      },
      introDialogue:
          "Hello! I'm Mara, the general store owner. "
          "Everything you need for your farm is right here.",
    ),
  );

  // 2. Farmer
  registry.register(
    NPCData(
      id: 'npc_farmer_tom',
      name: 'Tom',
      role: NPCRole.farmer,
      personality: NPCPersonality.calm,
      homeLocation: Vector2(120, 420),
      preferredLocation: Vector2(300, 500),
      schedule: [
        ScheduleEntry(
          startSecond: 5 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(300, 500),
          action: 'tending_fields',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(120, 420),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 16 * 3600,
          location: Vector2(300, 500),
          action: 'tending_fields',
        ),
        ScheduleEntry(
          startSecond: 16 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(120, 420),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 5 * 3600 + 86400,
          location: Vector2(120, 420),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'Morning! The soil looks good today.',
          'A good harvest starts with good soil.',
          "Tom wipes his hands on his apron. 'What are you planting?'",
        ],
        'farewell': [
          'Happy farming!',
          'See you in the fields.',
          'Take care of those crops.',
        ],
        'gift_response': [
          "Tom nods. 'Good quality seeds. These will grow well.'",
          "Tom smiles. 'I appreciate that, friend.'",
        ],
      },
      giftPreferences: {
        'seed_turnip': 5,
        'seed_carrot': 5,
        'seed_tomato': 8,
        'craft_fertilizer': 12,
        'material_wood': 3,
      },
      introDialogue:
          "I'm Tom. I've been farming these fields for years. "
          "The land here is good if you treat it right.",
    ),
  );

  // 3. Town gardener
  registry.register(
    NPCData(
      id: 'npc_gardener_elsa',
      name: 'Elsa',
      role: NPCRole.gardener,
      personality: NPCPersonality.gentle,
      homeLocation: Vector2(700, 420),
      preferredLocation: Vector2(650, 380),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(650, 380),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(700, 420),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 15 * 3600,
          location: Vector2(650, 380),
          action: 'watering_garden',
        ),
        ScheduleEntry(
          startSecond: 15 * 3600,
          endSecond: 19 * 3600,
          location: Vector2(700, 420),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 19 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(700, 420),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'The flowers are blooming beautifully today.',
          "Elsa gently touches a petal. 'Nature is patient.'",
          'Would you like to see the community garden?',
        ],
        'farewell': [
          'Enjoy the garden.',
          'Take a moment to smell the flowers.',
          'Peace be with you.',
        ],
        'gift_response': [
          "Elsa's eyes soften. 'How thoughtful of you.'",
          'Elsa holds the gift carefully. "Thank you."',
        ],
      },
      giftPreferences: {
        'food_apple': 10,
        'material_fiber': 5,
        'craft_fertilizer': 8,
        'material_stone': 3,
      },
      introDialogue:
          "I'm Elsa. I tend the community garden. "
          "Every plant has a story if you listen.",
    ),
  );

  // 4. Fisher
  registry.register(
    NPCData(
      id: 'npc_fisher_leo',
      name: 'Leo',
      role: NPCRole.fisher,
      personality: NPCPersonality.curious,
      homeLocation: Vector2(500, 480),
      preferredLocation: Vector2(500, 460),
      schedule: [
        ScheduleEntry(
          startSecond: 6 * 3600,
          endSecond: 10 * 3600,
          location: Vector2(500, 460),
          action: 'fishing',
        ),
        ScheduleEntry(
          startSecond: 10 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(500, 480),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 14 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(500, 460),
          action: 'fishing',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 21 * 3600,
          location: Vector2(500, 480),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 21 * 3600,
          endSecond: 6 * 3600 + 86400,
          location: Vector2(500, 480),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          'The pond is quiet this morning. Good for fishing.',
          "Leo holds up his rod. 'Caught anything yet?'",
          'The water always has something to teach us.',
        ],
        'farewell': [
          'Tight lines!',
          'May the fish be with you.',
          'Come by the pond sometime.',
        ],
        'gift_response': [
          "Leo grins. 'Is that for me? Thanks!'",
          "Leo nods. 'I'll put this to good use.'",
        ],
      },
      giftPreferences: {'material_wood': 5, 'food_bread': 8, 'food_apple': 6},
      introDialogue:
          "I'm Leo. I spend my mornings by the pond. "
          "The fish here are shy but plentiful.",
    ),
  );

  // 5. Carpenter
  registry.register(
    NPCData(
      id: 'npc_carpenter_sam',
      name: 'Sam',
      role: NPCRole.carpenter,
      personality: NPCPersonality.gruff,
      homeLocation: Vector2(780, 380),
      preferredLocation: Vector2(760, 300),
      schedule: [
        ScheduleEntry(
          startSecond: 7 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(760, 300),
          action: 'working_bench',
        ),
        ScheduleEntry(
          startSecond: 12 * 3600,
          endSecond: 13 * 3600,
          location: Vector2(780, 380),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 17 * 3600,
          location: Vector2(760, 300),
          action: 'working_bench',
        ),
        ScheduleEntry(
          startSecond: 17 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(780, 380),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 7 * 3600 + 86400,
          location: Vector2(780, 380),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          "Move along if you're not buying lumber.",
          "Sam nods curtly. 'What do you want?'",
          'Good wood is hard to find. I know where to get it.',
        ],
        'farewell': [
          "Don't waste my time.",
          'Come back when you need something.',
          'Hmph.',
        ],
        'gift_response': [
          "Sam grunts. 'Not bad. I can use this.'",
          "Sam doesn't smile, but he takes the gift.",
        ],
      },
      giftPreferences: {
        'material_wood': 10,
        'material_stone': 8,
        'material_fiber': 3,
      },
      introDialogue:
          "I'm Sam. I build things. "
          "If it's made of wood or stone, I probably made it.",
    ),
  );

  // 6. Friendly town resident
  registry.register(
    NPCData(
      id: 'npc_resident_luna',
      name: 'Luna',
      role: NPCRole.resident,
      personality: NPCPersonality.energetic,
      homeLocation: Vector2(620, 320),
      preferredLocation: Vector2(680, 280),
      schedule: [
        ScheduleEntry(
          startSecond: 8 * 3600,
          endSecond: 11 * 3600,
          location: Vector2(680, 280),
          action: 'walking_town',
        ),
        ScheduleEntry(
          startSecond: 11 * 3600,
          endSecond: 12 * 3600,
          location: Vector2(620, 320),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 13 * 3600,
          endSecond: 16 * 3600,
          location: Vector2(680, 280),
          action: 'walking_town',
        ),
        ScheduleEntry(
          startSecond: 16 * 3600,
          endSecond: 20 * 3600,
          location: Vector2(620, 320),
          action: 'at_home',
        ),
        ScheduleEntry(
          startSecond: 20 * 3600,
          endSecond: 8 * 3600 + 86400,
          location: Vector2(620, 320),
          action: 'sleeping',
        ),
      ],
      dialogue: {
        'greeting': [
          "Hi! I'm Luna! Isn't the town lovely?",
          "Luna waves enthusiastically. 'Have you met everyone yet?'",
          'There is always something new happening in town!',
        ],
        'farewell': [
          'Bye bye! See you later!',
          'Luna skips away cheerfully.',
          'Catch you around!',
        ],
        'gift_response': [
          "Luna claps her hands. 'Yay, a present for me!'",
          "Luna hugs the gift. 'You're the best!'",
        ],
      },
      giftPreferences: {
        'food_apple': 10,
        'food_bread': 8,
        'special_lucky_coin': 20,
        'material_fiber': 4,
      },
      introDialogue:
          "Hi! I'm Luna. I love exploring town and meeting "
          "new people. You're new here, right?",
    ),
  );

  return registry;
}
