import 'package:my_little_town/features/npc/npc_data.dart';
import 'package:my_little_town/features/npc/npc_impl.dart';

/// Manages an active conversation with an NPC safely with friendly fallbacks
/// and interactive topic options.
class DialogueSystem {
  DialogueSystem({required this.npcFeature});

  final NpcFeature npcFeature;

  String? _currentNpcId;
  String? _currentNodeId;
  int _lineIndex = 0;

  bool get isActive => _currentNpcId != null;
  String? get currentNpcId => _currentNpcId;
  String? get currentContext => _currentNodeId;

  /// Current dialogue line text with safe non-null fallback while active.
  String? get currentLine {
    if (!isActive) return null;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) {
      return 'Hello! Nice to see you today.';
    }

    final context = _currentNodeId ?? 'greeting';
    final lines = data.dialogue[context] ?? data.dialogue['greeting'];
    if (lines == null || lines.isEmpty) {
      return data.introDialogue.isNotEmpty
          ? data.introDialogue
          : 'Hello! Welcome to our little town!';
    }

    final available = lines.where((l) => l.isNotEmpty).toList();
    if (available.isEmpty) {
      return 'Hello! Welcome to our little town!';
    }

    final index = _lineIndex % available.length;
    return available[index];
  }

  /// The NPC's name, or null if no conversation is active.
  String? get npcName {
    if (!isActive) return null;
    final data = npcFeature.npcData(_currentNpcId!);
    return data?.name ?? 'Neighbor';
  }

  /// Whether there are more lines in the current conversation node.
  bool get hasMoreLines {
    if (!isActive) return false;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return false;
    final context = _currentNodeId ?? 'greeting';
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return false;
    final availableCount = lines.where((l) => l.isNotEmpty).length;
    return _lineIndex + 1 < availableCount;
  }

  /// Starts a conversation with [npcId], rotating initial greeting line from conversation history.
  void start(String npcId) {
    final data = npcFeature.npcData(npcId);
    if (data == null) {
      end();
      return;
    }
    _currentNpcId = npcId;
    _currentNodeId = 'greeting';
    final historyCount = npcFeature.friendshipFor(npcId).timesTalked;
    final greetingCount = data.dialogue['greeting']?.length ?? 1;
    _lineIndex = greetingCount > 0 ? historyCount % greetingCount : 0;
  }

  /// Selects a topic node (`greeting`, `how_are_you`, `community`, `help`, `farewell`)
  /// while keeping the conversation open cleanly.
  void selectTopic(String topicContext) {
    if (!isActive) return;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return;
    if (data.dialogue.containsKey(topicContext) &&
        (data.dialogue[topicContext]?.isNotEmpty ?? false)) {
      _currentNodeId = topicContext;
      final count = data.dialogue[topicContext]!.length;
      final historyCount = npcFeature.friendshipFor(_currentNpcId!).timesTalked;
      _lineIndex = count > 0 ? historyCount % count : 0;
    } else {
      _currentNodeId = 'greeting';
      _lineIndex = 0;
    }
  }

  /// Advances to the next dialogue line. Returns false when no more lines remain.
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
    final available =
        lines?.where((l) => l.isNotEmpty).toList() ?? const <String>[];
    if (available.isEmpty || _lineIndex >= available.length) {
      end();
      return false;
    }

    return true;
  }

  /// Selects a dialogue choice and transitions to the next node.
  bool selectChoice(String choiceId) {
    if (!isActive) return false;
    final data = npcFeature.npcData(_currentNpcId!);
    if (data == null) return false;
    if (choiceId.startsWith('topic_')) {
      selectTopic(choiceId.substring('topic_'.length));
      return true;
    }
    _lineIndex = 0;
    return true;
  }

  /// Ends the current conversation safely.
  void end() {
    final activeId = _currentNpcId;
    _currentNpcId = null;
    _currentNodeId = null;
    _lineIndex = 0;
    if (activeId != null && npcFeature is NpcFeatureImpl) {
      (npcFeature as NpcFeatureImpl).endConversation(activeId);
    }
  }

  List<String> getDialogueLines(String npcId, String context) {
    final data = npcFeature.npcData(npcId);
    if (data == null) return const <String>[];
    final lines = data.dialogue[context];
    if (lines == null || lines.isEmpty) return const <String>[];
    return List.unmodifiable(lines);
  }

  Map<String, int> getGiftPreferences(String npcId) {
    final data = npcFeature.npcData(npcId);
    if (data == null) return const <String, int>{};
    return Map.unmodifiable(data.giftPreferences);
  }
}

/// Creates a simple dialogue tree from NPC data.
List<DialogueNode> createDialogueNodes(NPCData npc, int friendshipLevel) {
  final nodes = <DialogueNode>[];

  final greetingLines = npc.dialogue['greeting'] ?? const <String>[];
  final farewellLines = npc.dialogue['farewell'] ?? const <String>[];

  nodes.add(
    DialogueNode(
      id: 'greeting',
      lines: greetingLines
          .map(
            (text) =>
                DialogueLine(text: text, context: 'greeting', friendshipMin: 0),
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
    const DialogueNode(
      id: 'end',
      lines: <DialogueLine>[],
      choices: <DialogueChoice>[],
      isEnd: true,
    ),
  );

  return nodes;
}
