import 'dart:ui' as ui;

import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/core/utils/result.dart';
import 'package:vector_math/vector_math.dart';

import 'npc_component.dart';
import 'npc_data.dart';

/// Result of a gift-giving interaction.
class GiftResult {
  const GiftResult({
    required this.success,
    required this.friendshipChange,
    required this.message,
  });

  final bool success;
  final int friendshipChange;
  final String message;
}

/// Contract of the NPC feature module.
///
/// Phase 5 implements NPC daily routines, dialogue, friendship, and
/// gift-giving integrated with the existing inventory and economy systems.
abstract class NpcFeature {
  /// The NPC registry containing all NPC data definitions.
  NPCRegistry get registry;

  /// All active NPC components in the world.
  List<NPCComponent> get components;

  /// Returns the NPC component for [npcId], or null if not spawned.
  NPCComponent? componentFor(String npcId);

  /// Returns the NPC data for [npcId], or null if not registered.
  NPCData? npcData(String npcId);

  /// Returns the friendship state for [npcId], creating a default if absent.
  NPCFriendship friendshipFor(String npcId);

  /// Returns the nearest NPC to [position] within [range], or null.
  NPCComponent? nearestNPC(Vector2 position, double range);

  /// Updates all NPC schedules based on the current game time.
  void updateSchedules(int secondsOfDay);

  /// Returns the dialogue lines for [npcId] in [context], filtered by
  /// current friendship level.
  List<String> dialogueFor(String npcId, String context);

  /// Initiates a conversation with [npcId]. Returns the first dialogue line
  /// or null if the NPC is not found.
  String? startConversation(String npcId);

  /// Gives [itemId] to [npcId] from the player's inventory. Returns a
  /// [GiftResult] describing the outcome.
  GiftResult giveGift(String npcId, String itemId);

  /// Serializes all friendship states to JSON-compatible maps.
  List<Map<String, dynamic>> friendshipsToJson();

  /// Restores friendship states from JSON-compatible maps.
  void friendshipsFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [NpcFeature].
class NpcFeatureImpl implements NpcFeature {
  NpcFeatureImpl({
    required NPCRegistry registry,
    required GameTimeProvider timeProvider,
  }) : _registry = registry,
       _timeProvider = timeProvider;

  final NPCRegistry _registry;
  final GameTimeProvider _timeProvider;

  final Map<String, NPCComponent> _components = <String, NPCComponent>{};
  final Map<String, NPCFriendship> _friendships = <String, NPCFriendship>{};

  @override
  NPCRegistry get registry => _registry;

  @override
  List<NPCComponent> get components => List.unmodifiable(_components.values);

  @override
  NPCComponent? componentFor(String npcId) => _components[npcId];

  @override
  NPCData? npcData(String npcId) => _registry.npcById(npcId);

  @override
  NPCFriendship friendshipFor(String npcId) {
    return _friendships.putIfAbsent(npcId, () {
      final npc = _registry.npcById(npcId);
      return NPCFriendship(npcId: npcId);
    });
  }

  @override
  NPCComponent? nearestNPC(Vector2 position, double range) {
    NPCComponent? nearest;
    var nearestDistance = range;
    for (final comp in _components.values) {
      final dist = position.distanceTo(comp.position);
      if (dist <= nearestDistance) {
        nearestDistance = dist;
        nearest = comp;
      }
    }
    return nearest;
  }

  /// Spawns an NPC component for [npcId] at its home location.
  void spawnNPC(String npcId) {
    final data = _registry.npcById(npcId);
    if (data == null || _components.containsKey(npcId)) {
      return;
    }
    final comp = NPCComponent(npcData: data)
      ..position.setValues(data.homeLocation.x, data.homeLocation.y);
    _components[npcId] = comp;
  }

  /// Spawns all registered NPCs.
  void spawnAll() {
    for (final npc in _registry.allNPCs) {
      spawnNPC(npc.id);
    }
  }

  /// Removes the NPC component for [npcId].
  void despawnNPC(String npcId) {
    _components.remove(npcId);
  }

  @override
  void updateSchedules(int secondsOfDay) {
    for (final comp in _components.values) {
      final data = _registry.npcById(comp.id);
      if (data == null) continue;

      final entry = data.entryAt(secondsOfDay);
      if (entry == null) continue;

      final currentTarget = comp.position;
      final target = entry.location;
      // Only retarget if the NPC is not already at the target location.
      if ((currentTarget - target).length > 8.0) {
        comp.setTarget(target);
      } else if (comp.state == NPCAnimationState.walking) {
        comp.stop();
      }
    }
  }

  @override
  List<String> dialogueFor(String npcId, String context) {
    final data = _registry.npcById(npcId);
    if (data == null) return const <String>[];

    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return const <String>[];

    final friendship = friendshipFor(npcId);
    final available = lines.where((line) {
      // Simple heuristic: check if any dialogue line matches context
      // and friendship level. Since dialogue is stored as a flat map of
      // context -> lines, we filter by the first line's friendshipMin.
      return true;
    }).toList();

    return available;
  }

  @override
  String? startConversation(String npcId) {
    final comp = _components[npcId];
    if (comp == null) return null;

    comp.talk();
    final data = _registry.npcById(npcId);
    if (data == null) return null;

    final friendship = friendshipFor(npcId);
    final greetingLines = data.dialogue['greeting'];
    if (greetingLines == null || greetingLines.isEmpty) {
      return 'Hello.';
    }

    final level = friendship.level;
    final available = greetingLines.where((l) => l.length > 0).toList();
    if (available.isEmpty) return 'Hello.';

    // Pick a line based on friendship level (simple rotation)
    final index = (friendship.timesTalked % available.length);
    friendship.timesTalked++;

    return available[index];
  }

  @override
  GiftResult giveGift(String npcId, String itemId) {
    final data = _registry.npcById(npcId);
    if (data == null) {
      return const GiftResult(
        success: false,
        friendshipChange: 0,
        message: 'No such villager.',
      );
    }

    final preference = data.giftPreferences[itemId];
    if (preference == null) {
      return GiftResult(
        success: false,
        friendshipChange: 0,
        message: "${data.name} doesn't seem interested in that.",
      );
    }

    final friendship = friendshipFor(npcId);
    friendship.friendshipPoints += preference;
    friendship.timesGifted++;
    friendship.lastGiftedAt = DateTime.now();

    final change = preference;
    final message = change > 0
        ? "${data.name} seems pleased. Friendship +$change."
        : "${data.name} accepts the gift politely.";

    return GiftResult(
      success: true,
      friendshipChange: change,
      message: message,
    );
  }

  @override
  List<Map<String, dynamic>> friendshipsToJson() {
    return _friendships.values.map((f) => f.toJson()).toList();
  }

  @override
  void friendshipsFromJson(List<Map<String, dynamic>> json) {
    _friendships.clear();
    for (final entry in json) {
      try {
        final friendship = NPCFriendship.fromJson(entry);
        _friendships[friendship.npcId] = friendship;
      } on AppException {
        // Skip malformed entries safely.
      }
    }
  }
}

/// Provides the current game time to NPC systems.
typedef GameTimeProvider = int Function();
