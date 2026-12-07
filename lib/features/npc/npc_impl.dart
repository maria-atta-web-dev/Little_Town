import 'dart:math';
import 'dart:ui' as ui;

import 'package:my_little_town/core/errors/error_handler.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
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
abstract class NpcFeature {
  NPCRegistry get registry;
  List<NPCComponent> get components;
  NPCComponent? componentFor(String npcId);
  NPCData? npcData(String npcId);
  NPCFriendship friendshipFor(String npcId);
  NPCComponent? nearestNPC(Vector2 position, double range);
  void updateSchedules(int secondsOfDay);
  List<String> dialogueFor(String npcId, String context);
  String? startConversation(String npcId);
  GiftResult giveGift(String npcId, String itemId);
  List<Map<String, dynamic>> friendshipsToJson();
  void friendshipsFromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [NpcFeature].
class NpcFeatureImpl implements NpcFeature {
  NpcFeatureImpl({required this._registry, required this._timeProvider});

  final NPCRegistry _registry;
  final GameTimeProvider _timeProvider;

  final Map<String, NPCComponent> _components = <String, NPCComponent>{};
  final Map<String, NPCFriendship> _friendships = <String, NPCFriendship>{};
  final Map<String, String> _lastScheduleAction = <String, String>{};
  final Map<String, int> _strollBucket = <String, int>{};
  List<ui.Rect> _navigationSolids = const <ui.Rect>[];
  ui.Rect? _worldBounds;

  @override
  NPCRegistry get registry => _registry;

  @override
  List<NPCComponent> get components => List.unmodifiable(_components.values);

  @override
  NPCComponent? componentFor(String npcId) => _components[npcId];

  @override
  NPCData? npcData(String npcId) => _registry.npcById(npcId);

  /// Updates shared world obstacle boxes (buildings, fences, pond, crop plots)
  /// so NPCs never walk through solid objects or player farming plots.
  void setNavigationConstraints({
    required List<ui.Rect> solids,
    ui.Rect? worldBounds,
  }) {
    _navigationSolids = solids;
    _worldBounds = worldBounds;
    for (final comp in _components.values) {
      comp.setNavigationConstraints(
        solids: _navigationSolids,
        worldBounds: _worldBounds,
      );
    }
  }

  /// Refreshes schedules using the configured time provider.
  void refreshSchedules() {
    updateSchedules(_timeProvider());
  }

  @override
  NPCFriendship friendshipFor(String npcId) {
    return _friendships.putIfAbsent(npcId, () => NPCFriendship(npcId: npcId));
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

  /// Spawns an NPC component for [npcId] at its home location (or current
  /// schedule location if inside its assigned area).
  void spawnNPC(String npcId) {
    final data = _registry.npcById(npcId);
    if (data == null || _components.containsKey(npcId)) {
      return;
    }
    final activeEntry = data.entryAt(_timeProvider());
    final spawnPos = activeEntry?.location ?? data.homeLocation;
    final comp = NPCComponent(npcData: data)
      ..position.setValues(spawnPos.x, spawnPos.y)
      ..setCurrentActivity(activeEntry?.action ?? 'idle')
      ..setNavigationConstraints(
        solids: _navigationSolids,
        worldBounds: _worldBounds,
      );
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

      final scheduleKey = '${entry.startSecond}_${entry.action}';
      final changed = _lastScheduleAction[comp.id] != scheduleKey;
      _lastScheduleAction[comp.id] = scheduleKey;
      comp.setCurrentActivity(entry.action);
      friendshipFor(comp.id).lastActivity = entry.action;

      if (entry.action == 'sleeping' || entry.action == 'sitting_bench') {
        if ((comp.position - entry.location).length > 6.0) {
          comp.setTarget(entry.location);
        } else if (comp.state == NPCAnimationState.walking) {
          comp.stop();
        }
        continue;
      }

      if (changed) {
        comp.setTarget(entry.location);
        continue;
      }

      if (entry.action == 'fishing' ||
          entry.action == 'working_bench' ||
          entry.action == 'tending_shop') {
        continue;
      }

      final bucket = secondsOfDay ~/ 180;
      final prevBucket = _strollBucket[comp.id];
      if (prevBucket != bucket) {
        _strollBucket[comp.id] = bucket;
        if (comp.state == NPCAnimationState.idle &&
            comp.currentTarget == null) {
          final seed = comp.id.hashCode.abs() + bucket * 31;
          final angle = (seed % 360) * pi / 180.0;
          final radius = 12.0 + (seed % 11);
          final candidate = Vector2(
            entry.location.x + cos(angle) * radius,
            entry.location.y + sin(angle) * radius,
          );
          if (comp.isWalkablePoint(candidate)) {
            comp.setTarget(candidate);
          }
        }
      }
    }
  }

  @override
  List<String> dialogueFor(String npcId, String context) {
    final data = _registry.npcById(npcId);
    if (data == null) return const <String>[];

    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return const <String>[];

    return List<String>.unmodifiable(lines.where((l) => l.isNotEmpty));
  }

  /// Triggers natural short social chats between nearby villagers during active hours.
  void updateSocialInteractions() {
    final list = _components.values.toList(growable: false);
    for (int i = 0; i < list.length; i++) {
      final a = list[i];
      if (!a.canStartSocialChat) continue;
      for (int j = i + 1; j < list.length; j++) {
        final b = list[j];
        if (!b.canStartSocialChat) continue;
        if (a.npcData.isChild != b.npcData.isChild) continue;
        if (a.position.distanceTo(b.position) <= 36.0) {
          a.startSocialChat(b.position);
          b.startSocialChat(a.position);
          break;
        }
      }
    }
  }

  /// Returns true if any gardener NPC is actively watering near the community garden.
  bool get isGardenerWateringCommunityGarden {
    for (final comp in _components.values) {
      if (comp.currentActivity == 'watering_garden' &&
          comp.position.x >= 650 &&
          comp.position.x <= 800 &&
          comp.position.y >= 340 &&
          comp.position.y <= 460) {
        return true;
      }
    }
    return false;
  }

  @override
  String? startConversation(
    String npcId, {
    Vector2? playerPosition,
    int? currentGameDay,
  }) {
    final comp = _components[npcId];
    if (comp == null) return null;

    if (playerPosition != null) {
      comp.faceToward(playerPosition);
    }
    comp.talk();

    final data = _registry.npcById(npcId);
    if (data == null) return null;

    final friendship = friendshipFor(npcId);
    final isFirstMeeting =
        friendship.timesTalked == 0 && data.introDialogue.isNotEmpty;
    if (currentGameDay == null || friendship.lastTalkedDay != currentGameDay) {
      friendship.friendshipPoints += 2;
      if (currentGameDay != null) {
        friendship.lastTalkedDay = currentGameDay;
      }
    }

    final greetingLines = data.dialogue['greeting'];
    if (greetingLines == null || greetingLines.isEmpty) {
      friendship.timesTalked++;
      return isFirstMeeting
          ? data.introDialogue
          : 'Hello! Welcome to our little town!';
    }

    final available = greetingLines.where((l) => l.isNotEmpty).toList();
    if (available.isEmpty) {
      friendship.timesTalked++;
      return 'Hello! Welcome to our little town!';
    }

    final index = friendship.timesTalked % available.length;
    friendship.timesTalked++;

    if (isFirstMeeting) {
      return data.introDialogue;
    }
    return available[index];
  }

  /// Ends active conversation state for [npcId] so it resumes normal behavior.
  void endConversation(String npcId) {
    _components[npcId]?.endConversation();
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
        message: "${data.name} smiles politely. 'Maybe try another gift!'",
      );
    }

    final friendship = friendshipFor(npcId);
    friendship.friendshipPoints += preference;
    friendship.timesGifted++;
    friendship.lastGiftedAt = DateTime.now();

    final change = preference;
    final message = change > 0
        ? "${data.name} is happy! Friendship +$change."
        : "${data.name} accepts the gift politely.";

    return GiftResult(
      success: true,
      friendshipChange: change,
      message: message,
    );
  }

  @override
  List<Map<String, dynamic>> friendshipsToJson() {
    for (final npcId in _components.keys) {
      friendshipFor(npcId).lastActivity = _components[npcId]!.currentActivity;
    }
    return _friendships.values.map((f) => f.toJson()).toList();
  }

  @override
  void friendshipsFromJson(List<Map<String, dynamic>> json) {
    _friendships.clear();
    for (final entry in json) {
      try {
        final friendship = NPCFriendship.fromJson(entry);
        if (friendship.npcId.isNotEmpty) {
          _friendships[friendship.npcId] = friendship;
          final comp = _components[friendship.npcId];
          if (comp != null && friendship.lastActivity.isNotEmpty) {
            comp.setCurrentActivity(friendship.lastActivity);
          }
        }
      } on AppException catch (error, stackTrace) {
        AppErrorHandler.instance.handle(
          error,
          code: 'NPC_FRIENDSHIP_PARSE_ERROR',
          stackTrace: stackTrace,
        );
      }
    }
  }
}

/// Provides the current game time to NPC systems.
typedef GameTimeProvider = int Function();
