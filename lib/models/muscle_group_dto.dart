import "package:workout_tracker/models/filters_dto.dart";
import 'dart:ui';
import "../class_extensions.dart";

const muscleGroups = {
  "1": {
    "name": "Chest",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#2979FF"
  },
  "2": {"name": "Back", "startingSets": 2, "deloadSets": 2, "color": "#FF9100"},
  "3": {
    "name": "Triceps",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#D500F9"
  },
  "4": {
    "name": "Biceps",
    "startingSets": 3,
    "deloadSets": 2,
    "color": "#00E5FF"
  },
  "5": {
    "name": "Shoulders",
    "startingSets": 3,
    "deloadSets": 2,
    "color": "#FF9ECF"
  },
  "6": {
    "name": "Quads",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#FFE600"
  },
  "7": {
    "name": "Glutes",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#4A148C"
  },
  "8": {
    "name": "Hamstrings",
    "startingSets": 1,
    "deloadSets": 2,
    "color": "#172B85"
  },
  "9": {
    "name": "Calves",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#FFD1A3"
  },
  "10": {
    "name": "Traps",
    "startingSets": 2,
    "deloadSets": 0,
    "color": "#C9B6FF"
  },
  "11": {
    "name": "Forearms",
    "startingSets": 3,
    "deloadSets": 0,
    "color": "#A67C32"
  },
  "12": {"name": "Abs", "startingSets": 2, "deloadSets": 2, "color": "#FFF5B5"},
  "13": {
    "name": "Full Body",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#C21885"
  },
  "14": {
    "name": "Cardio",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#C45100"
  },
  "15": {
    "name": "Other",
    "startingSets": 2,
    "deloadSets": 2,
    "color": "#90A4AE"
  },
};

class MuscleGroupDto {
  final String id;
  final String name;
  final int startingSets;
  final int deloadSets;

  MuscleGroupDto({
    required this.id,
    required this.name,
    required this.startingSets,
    required this.deloadSets,
  });

  @override
  String toString() {
    return '\nMuscleGroupDto{\nid: $id, \nname: $name, \nstartingSets: $startingSets, \ndeloadSets: $deloadSets}';
  }

  static String getMuscleGroupName(String id) {
    return muscleGroups[id]!['name'].toString();
  }

  static Color? getMuscleGroupColor(String id) {
    final hex = muscleGroups[id]?['color'] as String?;

    if (hex == null) return null;

    final value = int.tryParse(
      hex.replaceFirst('#', 'FF'),
      radix: 16,
    );

    return value != null ? Color(value) : null;
  }

  static const String filterName = "Muscle Group";

  static List<MuscleGroupDto> getMuscleGroups() {
    return muscleGroups.keys
        .map((key) => MuscleGroupDto.fromJson(key, muscleGroups[key]!))
        .toList();
  }

  static FiltersDto toFiltersDto(List<MuscleGroupDto> muscleGroups) {
    return FiltersDto(
      name: filterName,
      filters: muscleGroups
          .map(
            (muscleGroup) => FilterDto(
              displayValue: muscleGroup.name,
              value: muscleGroup.id,
            ),
          )
          .toList(),
    );
  }

  static bool isValidMuscleGroupId(String muscleGroupId) {
    return muscleGroups.containsKey(muscleGroupId);
  }

  factory MuscleGroupDto.fromJson(String key, Map<String, dynamic> value) {
    String id = key;
    String name = value['name']!.toString();
    int startingSets = value['startingSets']!;
    int deloadSets = value['deloadSets']!;
    if (id.isNullOrEmpty || name.isNullOrEmpty) {
      throw Exception("Invalid Exercise data");
    }

    return MuscleGroupDto(
      id: id,
      name: name,
      startingSets: startingSets,
      deloadSets: deloadSets,
    );
  }
}
