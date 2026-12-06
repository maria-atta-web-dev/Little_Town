import 'dart:ui' as ui;

/// Professions available at the Worker Hiring Office.
enum WorkerProfession {
  farmWorker,
  chickenKeeper,
  animalCaretaker,
  dairyWorker,
  shepherd,
  fisher,
  farmManager,
}

/// Live behavior state of a hired worker in the game world.
enum WorkerBehaviorState { idle, walking, working, paused }

/// Static catalog definition for a hireable worker candidate.
class WorkerCatalogEntry {
  const WorkerCatalogEntry({
    required this.id,
    required this.name,
    required this.profession,
    required this.title,
    required this.responsibility,
    required this.hireCost,
    required this.dailySalary,
    required this.requiredFarmStage,
    required this.defaultZone,
    required this.shirtColor,
    required this.hatColor,
  });

  final String id;
  final String name;
  final WorkerProfession profession;
  final String title;
  final String responsibility;
  final int hireCost;
  final int dailySalary;
  final int requiredFarmStage;
  final String defaultZone;
  final ui.Color shirtColor;
  final ui.Color hatColor;
}

/// Persistent runtime state of a hired worker.
class HiredWorker {
  const HiredWorker({
    required this.id,
    required this.name,
    required this.profession,
    required this.assignedZone,
    required this.dailySalary,
    this.skillLevel = 1,
    this.tasksCompleted = 0,
    this.isPaused = false,
    this.pausedForUnpaidSalary = false,
    this.positionX = 995.0,
    this.positionY = 415.0,
  });

  final String id;
  final String name;
  final WorkerProfession profession;
  final String assignedZone;
  final int dailySalary;
  final int skillLevel;
  final int tasksCompleted;
  final bool isPaused;
  final bool pausedForUnpaidSalary;
  final double positionX;
  final double positionY;

  double get workIntervalSeconds {
    final base = switch (profession) {
      WorkerProfession.farmWorker => 10.0,
      WorkerProfession.chickenKeeper => 11.0,
      WorkerProfession.animalCaretaker => 12.0,
      WorkerProfession.dairyWorker => 12.0,
      WorkerProfession.shepherd => 12.0,
      WorkerProfession.fisher => 14.0,
      WorkerProfession.farmManager => 15.0,
    };
    return (base - (skillLevel - 1) * 1.2).clamp(5.0, base);
  }

  HiredWorker copyWith({
    String? assignedZone,
    int? skillLevel,
    int? tasksCompleted,
    bool? isPaused,
    bool? pausedForUnpaidSalary,
    double? positionX,
    double? positionY,
  }) {
    return HiredWorker(
      id: id,
      name: name,
      profession: profession,
      assignedZone: assignedZone ?? this.assignedZone,
      dailySalary: dailySalary,
      skillLevel: skillLevel ?? this.skillLevel,
      tasksCompleted: tasksCompleted ?? this.tasksCompleted,
      isPaused: isPaused ?? this.isPaused,
      pausedForUnpaidSalary:
          pausedForUnpaidSalary ?? this.pausedForUnpaidSalary,
      positionX: positionX ?? this.positionX,
      positionY: positionY ?? this.positionY,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'profession': profession.index,
      'assignedZone': assignedZone,
      'dailySalary': dailySalary,
      'skillLevel': skillLevel,
      'tasksCompleted': tasksCompleted,
      'isPaused': isPaused,
      'pausedForUnpaidSalary': pausedForUnpaidSalary,
      'positionX': positionX,
      'positionY': positionY,
    };
  }

  factory HiredWorker.fromJson(Map<String, dynamic> json) {
    final profIdx = (json['profession'] as int? ?? 0).clamp(
      0,
      WorkerProfession.values.length - 1,
    );
    return HiredWorker(
      id: json['id'] as String? ?? 'worker_unknown',
      name: json['name'] as String? ?? 'Helper',
      profession: WorkerProfession.values[profIdx],
      assignedZone: json['assignedZone'] as String? ?? 'crop_field',
      dailySalary: json['dailySalary'] as int? ?? 12,
      skillLevel: (json['skillLevel'] as int? ?? 1).clamp(1, 5),
      tasksCompleted: json['tasksCompleted'] as int? ?? 0,
      isPaused: json['isPaused'] as bool? ?? false,
      pausedForUnpaidSalary: json['pausedForUnpaidSalary'] as bool? ?? false,
      positionX: (json['positionX'] as num? ?? 335.0).toDouble(),
      positionY: (json['positionY'] as num? ?? 380.0).toDouble(),
    );
  }
}

/// Default worker roster available at the Worker Hiring Office.
List<WorkerCatalogEntry> createDefaultWorkerCatalog() {
  return const <WorkerCatalogEntry>[
    WorkerCatalogEntry(
      id: 'worker_maya',
      name: 'Maya',
      profession: WorkerProfession.farmWorker,
      title: 'Farm Worker',
      responsibility: 'Waters planted crops & stores ripe harvests.',
      hireCost: 80,
      dailySalary: 12,
      requiredFarmStage: 1,
      defaultZone: 'crop_field',
      shirtColor: ui.Color(0xFF4F7A54),
      hatColor: ui.Color(0xFFD4A017),
    ),
    WorkerCatalogEntry(
      id: 'worker_pip',
      name: 'Pip',
      profession: WorkerProfession.chickenKeeper,
      title: 'Chicken Keeper',
      responsibility: 'Collects hen & duck eggs into Farm Storage.',
      hireCost: 90,
      dailySalary: 14,
      requiredFarmStage: 1,
      defaultZone: 'enclosure_chicken',
      shirtColor: ui.Color(0xFFC86446),
      hatColor: ui.Color(0xFFF3E4C8),
    ),
    WorkerCatalogEntry(
      id: 'worker_otis',
      name: 'Otis',
      profession: WorkerProfession.animalCaretaker,
      title: 'Animal Caretaker',
      responsibility: 'Feeds hungry livestock from Farm Storage.',
      hireCost: 110,
      dailySalary: 16,
      requiredFarmStage: 2,
      defaultZone: 'enclosure_cow',
      shirtColor: ui.Color(0xFF6D4C3D),
      hatColor: ui.Color(0xFF8BC34A),
    ),
    WorkerCatalogEntry(
      id: 'worker_clara',
      name: 'Clara',
      profession: WorkerProfession.dairyWorker,
      title: 'Dairy Worker',
      responsibility: 'Collects cow & goat milk into Farm Storage.',
      hireCost: 130,
      dailySalary: 18,
      requiredFarmStage: 2,
      defaultZone: 'enclosure_cow',
      shirtColor: ui.Color(0xFF3976A8),
      hatColor: ui.Color(0xFFFFFFFF),
    ),
    WorkerCatalogEntry(
      id: 'worker_rowan',
      name: 'Rowan',
      profession: WorkerProfession.shepherd,
      title: 'Shepherd',
      responsibility: 'Collects sheep & rabbit wool into Farm Storage.',
      hireCost: 125,
      dailySalary: 17,
      requiredFarmStage: 2,
      defaultZone: 'enclosure_sheep',
      shirtColor: ui.Color(0xFF7B5EA7),
      hatColor: ui.Color(0xFF6D4C3D),
    ),
    WorkerCatalogEntry(
      id: 'worker_finn',
      name: 'Finn',
      profession: WorkerProfession.fisher,
      title: 'Fisher',
      responsibility: 'Catches pond fish & deposits them in Storage.',
      hireCost: 150,
      dailySalary: 20,
      requiredFarmStage: 3,
      defaultZone: 'fishing_pond',
      shirtColor: ui.Color(0xFF2E7D8B),
      hatColor: ui.Color(0xFF455A64),
    ),
    WorkerCatalogEntry(
      id: 'worker_arthur',
      name: 'Arthur',
      profession: WorkerProfession.farmManager,
      title: 'Farm Manager',
      responsibility: 'Boosts all hired workers’ speed & efficiency.',
      hireCost: 220,
      dailySalary: 30,
      requiredFarmStage: 4,
      defaultZone: 'farm_hub',
      shirtColor: ui.Color(0xFF455A64),
      hatColor: ui.Color(0xFFD89A24),
    ),
  ];
}
