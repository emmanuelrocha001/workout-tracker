import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/workout_provider.dart';
import '../../providers/config_provider.dart';

import '../../models/tracked_exercise_dto.dart';
import '../../models/muscle_group_dto.dart';
import '../general/default_menu_item_button.dart';

import '../general/text_style_templates.dart';
import '_exercise_details_with_history.dart';

import '../helper.dart';

class TrackedExerciseListItemHeader extends StatelessWidget {
  final TrackedExerciseDto trackedExercise;
  final Function(int) onMove;
  final Function() onMoveTrackedExerciseToNextSpot;
  final Function() onReplaceExercise;
  final void Function() addTrackedExerciseAbove;
  final void Function() addTrackedExerciseBelow;
  final bool reorderInProgress;
  final bool isCollapsed;

  const TrackedExerciseListItemHeader({
    super.key,
    required this.trackedExercise,
    required this.onMove,
    required this.onReplaceExercise,
    required this.onMoveTrackedExerciseToNextSpot,
    required this.addTrackedExerciseAbove,
    required this.addTrackedExerciseBelow,
    required this.reorderInProgress,
    required this.isCollapsed,
  });

  void _showExerciseDetailsWithHistory({
    required BuildContext context,
  }) async {
    var workoutProvider = Provider.of<WorkoutProvider>(context, listen: false);
    var exerciseHistory =
        workoutProvider.getExerciseHistory(trackedExercise.exercise!.id);
    Helper.showPopUp(
      context: context,
      title: trackedExercise.exercise!.name,
      content: ExerciseDetailsWithHistory(
        exercise: trackedExercise.exercise!,
        exerciseHistory: exerciseHistory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var areSetsLogged = trackedExercise.areSetsLogged();
    var areSetsLoggedColor = areSetsLogged
        ? Colors.green
        : MuscleGroupDto.getMuscleGroupColor(trackedExercise.muscleGroupId) ??
            Colors.orangeAccent;
    var exerciseData = trackedExercise.exercise;
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: reorderInProgress
            ? ConfigProvider.defaultSpace / 4
            : ConfigProvider.defaultSpace,
        horizontal: ConfigProvider.defaultSpace,
      ),
      decoration: BoxDecoration(
        color: ConfigProvider.backgroundColorSolid,
        border: Border(
          bottom: reorderInProgress
              ? BorderSide.none
              : const BorderSide(
                  width: 1, color: ConfigProvider.backgroundColor),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (reorderInProgress)
            Icon(
              Icons.drag_indicator_rounded,
              size: ConfigProvider.defaultIconSize,
              color: areSetsLoggedColor,
            ),
          Container(
            constraints: BoxConstraints(
              maxWidth: Helper.getMaxContentWidth(context,
                      maxContentWidthOverride: 600.0) -
                  150.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (reorderInProgress)
                  Text(
                    MuscleGroupDto.getMuscleGroupName(
                      trackedExercise.muscleGroupId,
                    ).toUpperCase(),
                    style: TextStyleTemplates.smallBoldTextStyle(
                        areSetsLoggedColor),
                  ),
                if (exerciseData != null)
                  Text(
                    exerciseData!.name,
                    style: TextStyleTemplates.defaultTextStyle(
                      ConfigProvider.mainTextColor,
                    ),
                  ),
                if (exerciseData != null)
                  Text(
                    exerciseData.exerciseType.toUpperCase(),
                    style: TextStyleTemplates.smallTextStyle(
                      ConfigProvider.alternateTextColor,
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          if (!reorderInProgress && exerciseData != null)
            IconButton(
              icon: const Icon(
                // Icons.auto_graph_rounded,
                Icons.info_outline_rounded,
                color: ConfigProvider.mainColor,
                size: ConfigProvider.defaultIconSize,
              ),
              // style: _theme.iconButtonTheme.style,
              onPressed: () {
                _showExerciseDetailsWithHistory(context: context);
              },
            ),
          if (reorderInProgress && exerciseData != null && !isCollapsed)
            IconButton(
              icon: const Icon(
                // Icons.auto_graph_rounded,
                Icons.repeat_rounded,
                color: ConfigProvider.mainColor,
                size: ConfigProvider.defaultIconSize,
              ),
              // style: _theme.iconButtonTheme.style,
              onPressed: onReplaceExercise,
            ),
          if (!reorderInProgress)
            MenuAnchor(
              style: const MenuStyle(
                backgroundColor: WidgetStatePropertyAll<Color>(
                    ConfigProvider.backgroundColorSolid),
                // elevation: WidgetStatePropertyAll<double>(0.0),
              ),
              builder: (BuildContext context, MenuController controller,
                  Widget? child) {
                return IconButton(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: ConfigProvider.mainTextColor,
                    size: ConfigProvider.defaultIconSize,
                  ),
                  // style: _theme.iconButtonTheme.style,
                  onPressed: () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      controller.open();
                    }
                    // Provider.of<WorkoutProvider>(context, listen: false)
                    //     .deleteTrackedExercise(trackedExercise.id);
                  },
                );
              },
              menuChildren: [
                if (exerciseData != null)
                  DefaultMenuItemButton(
                    icon: Icons.play_circle_outline_rounded,
                    label: 'WATCH',
                    onPressed: () {
                      Helper.navigateToYoutube(
                        context: context,
                        youtubeId: exerciseData!.youtubeId,
                        searchQuery: exerciseData.name,
                      );
                    },
                  ),
                if (exerciseData != null)
                  DefaultMenuItemButton(
                    icon: Icons.repeat_rounded,
                    label: 'REPLACE',
                    onPressed: onReplaceExercise,
                  ),
                DefaultMenuItemButton(
                  icon: Icons.keyboard_double_arrow_up_rounded,
                  label: 'MOVE UP NEXT',
                  onPressed: onMoveTrackedExerciseToNextSpot,
                ),
                DefaultMenuItemButton(
                  icon: Icons.keyboard_arrow_up_rounded,
                  label: 'MOVE UP',
                  onPressed: () {
                    onMove(-1);
                  },
                ),
                DefaultMenuItemButton(
                  icon: Icons.keyboard_arrow_down_rounded,
                  label: 'MOVE DOWN',
                  onPressed: () {
                    onMove(1);
                  },
                ),
                DefaultMenuItemButton(
                  icon: Icons.delete_outline_rounded,
                  label: 'DELETE',
                  iconColor: Colors.red,
                  labelColor: Colors.red,
                  onPressed: () =>
                      Provider.of<WorkoutProvider>(context, listen: false)
                          .deleteTrackedExercise(trackedExercise.id),
                ),
              ],
            ),
          if (reorderInProgress && !isCollapsed)
            Padding(
              padding:
                  const EdgeInsets.only(right: ConfigProvider.defaultSpace),
              child: IconButton(
                icon: const Icon(
                  // Icons.auto_graph_rounded,
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                  size: ConfigProvider.defaultIconSize,
                ),

                // style: _theme.iconButtonTheme.style,
                onPressed: () =>
                    Provider.of<WorkoutProvider>(context, listen: false)
                        .deleteTrackedExercise(trackedExercise.id),
              ),
            ),
        ],
      ),
    );
  }
}
