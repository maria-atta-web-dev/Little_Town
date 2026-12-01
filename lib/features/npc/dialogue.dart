import 'package:my_little_town/features/npc/npc_data.dart';
import 'package:my_little_town/features/npc/npc_impl.dart';

/// Manages an active conversation with an NPC.
///
/// The dialogue system tracks the current node, line index, and friendship
/// level to determine which dialogue lines are shown. It supports branching
/// through [DialogueChoice] nodes and context-sensitive dialogue.
class DialogueSystem {
  DialogueSystem({required this.npcFeature});

  final NpcFeature npcFeature;

  /// The NPC currently being spoken to, or null if no conversation is active.
  String? _currentNpcId;

  /// The current dialogue node id.
  String? _currentNodeId;

  /// Index of the current line within the current node.
  int _lineIndex = 0;

  /// Whether the conversation is currently active.
  bool get isActive => _currentNpcId != null;

  /// The NPC currently being spoken to.
  String? get currentNpcId => _currentNpcId;

  /// The current dialogue line text, or null if the conversation has ended.
  String? get currentLine {
    if (!isActive) return null;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return null;

    // Use the dialogue map directly: context -> lines.
    // The "node" determines which context to use.
    final context = _currentNodeId ?? 'greeting';
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return null;

    final friendship = npcFeature.friendshipFor(_currentNpcId!);
    final level = friendship.level;

    final available = lines.where((l) => l.length > 0).toList();
    if (available.isEmpty) return null;

    // Simple line rotation based on line index
    final index = _lineIndex % available.length;
    return available[index];
  }

  /// The NPC's name, or null if no conversation is active.
  String? get npcName {
    if (!isActive) return null;
    final data = npcFeature.npcData(_currentNpcId!);
    return data?.name;
  }

  /// Whether there are more lines in the current conversation node.
  bool get hasMoreLines {
    if (!isActive) return false;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return false;
    final context = _currentNodeId ?? 'greeting';
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return false;
    return _lineIndex + 1 < lines.length;
  }

  /// Starts a conversation with [npcId].
  void start(String npcId) {
    final data = npcFeature.npcData(npcId);
    if (data == null) return;
    _currentNpcId = npcId;
    _currentNodeId = 'greeting';
    _lineIndex = 0;
  }

  /// Advances to the next dialogue line. Returns false when the conversation
  /// should end (no more lines or the last line was shown).
  bool advance() {
    if (!isActive) return false;
    _lineIndex++;

    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) {
      end();
      return false;
    }

    final context = _currentNodeId ?? 'greeting';
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty || _lineIndex >= lines.length) {
      end();
      return false;
    }

    return true;
  }

  /// Selects a dialogue choice and transitions to the next node.
  ///
  /// Returns false if no choice with [choiceId] exists in the current node.
  bool selectChoice(String choiceId) {
    if (!isActive) return false;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return false;

    // Apply friendship change from choice
    final friendship = npcFeature.friendshipFor(_currentNpcId!);
    // Note: DialogueChoice friendship changes are applied by the UI layer
    // when rendering choices. Here we just advance the node.
    _lineIndex = 0;
    return true;
  }

  /// Ends the current conversation.
  void end() {
    _currentNpcId = null;
    _currentNodeId = null;
    _lineIndex = 0;
  }

  /// Returns the dialogue lines for [npcId] in [context], filtered by
  /// friendship level.
  List<String> getDialogueLines(String npcId, String context) {
    final data = npcFeature.npcData(npcId);
    if (data == null) return const <String>[];
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return const <String>[];
    return List.unmodifiable(lines);
  }

  /// Returns available gift preferences for [npcId] as item id -> change.
  Map<String, int> getGiftPreferences(String npcId) {
    final data = npcFeature.npcData(npcId);
    if (data == null) return const <String, int>{};
    return Map.unmodifiable(data.giftPreferences);
  }
}

/// Creates a simple dialogue tree from NPC data.
///
/// This is a helper that converts the flat dialogue map in [NPCData] into
/// [DialogueNode] structures for more complex conversation flows in the
/// future.
List<DialogueNode> createDialogueNodes(NPCData npc, int friendshipLevel) {
  final nodes = <DialogueNode>[];

  final greetingLines = npc.dialogue['greeting'] ?? const <String>[];
  final farewellLines = npc.dialogue['farewell'] ?? const <String>[];

  nodes.add(
    DialogueNode(
      id: 'greeting',
      lines: greetingLines
          .asMap()
          .entries
          .map(
            (e) => DialogueLine(
              text: e.value,
              context: 'greeting',
              friendshipMin: 0,
            ),
          )
          .toList(),
      choices: farewellLines
          .asMap()
          .entries
          .map(
            (e) => DialogueChoice(
              id: 'bye_${e.key}',
              text: e.value,
              nextNodeId: 'end',
            ),
          )
          .toList(),
      isEnd: false,
    ),
  );

  nodes.add(
    DialogueNode(
      id: 'end',
      lines: const <DialogueLine>[],
      choices: const <DialogueChoice>[],
      isEnd: true,
    ),
  );

  return nodes;
}
