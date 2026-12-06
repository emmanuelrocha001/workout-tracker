import 'dart:ui';

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/adjust_workout_times_dto.dart';
import 'adjust_workout_details_form.dart';

import '../../providers/config_provider.dart';
import '../../providers/exercise_provider.dart';
import '../../providers/workout_provider.dart';

import '../../widgets/workout/rest_timer.dart';
import '../exercise/_selectable_exercise_list.dart';
import 'tracked_exercise_list_item.dart';
import 'elapsed_time_timer.dart';

import '../general/overlay_content.dart';
import '../general/text_style_templates.dart';
import '../general/default_menu_item_button.dart';
import '../helper.dart';
import '../../utility.dart';

class TrackedExerciseList extends StatefulWidget {
  final void Function() navigateToWorkoutHistory;
  const TrackedExerciseList({
    super.key,
    required this.navigateToWorkoutHistory,
  });

  @override
  State<TrackedExerciseList> createState() => _TrackedExerciseListState();
}

class _TrackedExerciseListState extends State<TrackedExerciseList> {
  final ScrollController _scrollController = ScrollController();
  bool reorderInProgress = false;

  String? pendingScrollExerciseId;
  Map<String, GlobalKey> trackedExerciseKeys = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (pendingScrollExerciseId != null) {
      print('resetting pending scroll for: $pendingScrollExerciseId');
      final pendingExerciseIdToUse = pendingScrollExerciseId;
      pendingScrollExerciseId = null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final pendingScrollKeyToUse =
            trackedExerciseKeys[pendingExerciseIdToUse!];
        print('Post-frame callback for: $pendingScrollKeyToUse');
        print('List mounted: $mounted');
        print(
            'Target mounted: ${pendingScrollKeyToUse?.currentContext != null}');
        if (!mounted || pendingScrollKeyToUse?.currentContext == null) return;

        print('performing scroll to pending key: $pendingScrollKeyToUse');
        Scrollable.ensureVisible(
          pendingScrollKeyToUse!.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.0,
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // debugPrint('List initialized: ${identityHashCode(this)}');
  }

  @override
  void dispose() {
    // debugPrint('List disposed: ${identityHashCode(this)}');
    super.dispose();
  }

  void onAddExercise({int? referenceIndex}) async {
    dynamic exerciseId = await Helper.showPopUp(
      context: context,
      title: 'Exercises',
      content: const SelectableExerciseList(),
    );
    if (exerciseId != null && exerciseId.isNotEmpty) {
      if (context.mounted) {
        var workoutProvider =
            // ignore: use_build_context_synchronously
            Provider.of<WorkoutProvider>(context, listen: false);
        var exerciseProvider =
            // ignore: use_build_context_synchronously
            Provider.of<ExerciseProvider>(context, listen: false);

        var configProvider =
            // ignore: use_build_context_synchronously
            Provider.of<ConfigProvider>(context, listen: false);

        var exercise = exerciseProvider.getExerciseById(exerciseId);

        if (exercise == null) return;

        if (referenceIndex != null) {
          if (referenceIndex < 0) {
            referenceIndex = 0;
          } else if (referenceIndex >
              workoutProvider.trackedExercises.length - 1) {
            referenceIndex = workoutProvider.trackedExercises.length - 1;
          }
          print('Adjusted referenceIndex: $referenceIndex');
        }

        var trackedExercise = workoutProvider.addTrackedExercise(
          exercise: exercise,
          autoPopulateWorkoutFromSetsHistory:
              configProvider.autoPopulateWorkoutFromSetsHistory,
          referenceIndex: referenceIndex,
        );

        if (trackedExercise != null) {
          print(
              'setting pending scroll key for: ${trackedExercise.id} for new exercise. pendingScrollKey: $pendingScrollExerciseId');
          pendingScrollExerciseId = trackedExercise.id;
        }
      }
    }
  }

  void onMoveTrackedExerciseToNextSpot(int oldIndex) {
    try {
      var exerciseProvider =
          Provider.of<WorkoutProvider>(context, listen: false);
      var movedExercise =
          exerciseProvider.moveTrackedExerciseToNextSpot(oldIndex);

      if (movedExercise != null) {
        pendingScrollExerciseId = movedExercise.id;
      }
    } catch (e) {
      print('from catch ${e}');
    }
  }

  void onReorder(int oldIndex, int newIndex, {bool skipScroll = false}) {
    print('------------------');
    print('performing reorder from ${oldIndex} to ${newIndex}');
    try {
      var exerciseProvider =
          Provider.of<WorkoutProvider>(context, listen: false);
      var movedExercise =
          exerciseProvider.reorderTrackedExercises(oldIndex, newIndex);
      if (movedExercise != null && !skipScroll) {
        pendingScrollExerciseId = movedExercise.id;
      }
    } catch (e) {
      print('from catch ${e}');
    }
  }

  void setCollapsedStatus(String id, bool value) {
    var workoutProvider = Provider.of<WorkoutProvider>(context, listen: false);
    workoutProvider.setTrackedExerciseCollapsedStatus(id, value);
  }

  void _adjustWorkoutTimes() async {
    var workoutProvider = Provider.of<WorkoutProvider>(context, listen: false);
    var maxContentWidth = Helper.getMaxContentWidth(context);
    var update = await Helper.showPopUp(
      context: context,
      title: 'Workout Details',
      content: SingleChildScrollView(
        child: AdjustWorkoutDetailsForm(
          maxFormWidth: maxContentWidth,
          initial: AdjustWorkoutTimesDto(
            startTime: workoutProvider.inProgressWorkoutStartTime,
            endTime: workoutProvider.inProgressWorkoutEndTime,
            autoTimingSelected:
                workoutProvider.inProgressWorkoutAutoTimingSelected,
            showRestTimerAfterEachSet:
                workoutProvider.showRestTimerAfterEachSet,
            workoutNickName: workoutProvider.inProgressWorkoutNickName,
          ),
          canEnableAutoTiming: !workoutProvider.updatingLoggedWorkout,
          isUpdatingWorkout: workoutProvider.updatingLoggedWorkout,
        ),
      ),
    );
    if (update != null && update is AdjustWorkoutTimesDto) {
      workoutProvider.updateInProgresssWorkoutTimes(update);
    }
  }

  Widget proxyDecorator(Widget child, int index, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double animValue = Curves.easeInOut.transform(animation.value);
        final double elevation = lerpDouble(0, 6, animValue)!;
        return Material(
          borderRadius: BorderRadius.circular(ConfigProvider.defaultSpace / 2),
          elevation: elevation,
          color: ConfigProvider.mainColor.withOpacity(.75),
          shadowColor: ConfigProvider.mainColor.withOpacity(.75),
          child: child,
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    var configProvider = Provider.of<ConfigProvider>(context, listen: false);
    var workoutProvider = Provider.of<WorkoutProvider>(
      context,
    );
    // debugPrint('List building: ${identityHashCode(this)}');
    var trackedExercises = workoutProvider.trackedExercises;
    for (var exercise in trackedExercises) {
      if (!trackedExerciseKeys.containsKey(exercise.id)) {
        trackedExerciseKeys[exercise.id] = GlobalKey();
      }
    }
    // String trackedExerciseGlobalKeys = trackedExercises
    //     .map((e) => trackedExerciseKeys[e.id]!.toString())
    //     .join(',');
    // print('trackedExerciseGlobalKeys: $trackedExerciseGlobalKeys');
    var title = DateFormat(ConfigProvider.simpleDateFormat)
        .format(DateTime.now())
        .toUpperCase();

    var elapsedTimeString = "";
    if (!workoutProvider.inProgressWorkoutAutoTimingSelected &&
        workoutProvider.inProgressWorkoutStartTime != null &&
        workoutProvider.inProgressWorkoutEndTime != null) {
      var diff = Utility.getTimeDifference(
          startTime: workoutProvider.inProgressWorkoutStartTime!,
          endTime: workoutProvider.inProgressWorkoutEndTime!);
      elapsedTimeString =
          Utility.getElapsedTimeString(timeDiff: diff, includeTimeUnits: true);
    }
    return OverlayContent(
      content: Scrollbar(
        controller: _scrollController,
        radius: const Radius.circular(ConfigProvider.defaultSpace / 2),
        child: ReorderableListView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(20000.0),
          scrollController: _scrollController,
          proxyDecorator: proxyDecorator,
          buildDefaultDragHandles: reorderInProgress,
          onReorderStart: (index) {
            // setState(() {
            //   onReorderInProgress = true;
            // });
          },
          onReorderEnd: (index) {
            // Future.delayed(const Duration(milliseconds: 400), () {
            //   setState(() {
            //     onReorderInProgress = false;
            //   });
            // });
          },
          // onReorderItem: (int oldIndex, int newIndex) {
          //   print('reorder from new callback item from $oldIndex to $newIndex');
          // },
          onReorder: (int oldIndex, int newIndex) {
            print('${oldIndex} ${newIndex}');

            if (oldIndex < newIndex) {
              //if moving up the list, the new index provided by the call back is off by 1
              newIndex -= 1;
            }

            onReorder(oldIndex, newIndex, skipScroll: true);
          },
          padding: const EdgeInsets.symmetric(
              vertical: ConfigProvider.defaultSpace / 2),
          children: List<Widget>.generate(
            trackedExercises.length,
            (index) {
              final trackedExercise = trackedExercises[index];
              return TrackedExerciseListItem(
                key: trackedExerciseKeys[trackedExercise.id],
                reorderInProgress: reorderInProgress,
                onMove: (int increment) {
                  // -1 means move up, 1 means move down
                  onReorder(index, index + increment);
                },
                addTrackedExerciseAbove: () =>
                    onAddExercise(referenceIndex: index - 1),
                addTrackedExerciseBelow: () =>
                    onAddExercise(referenceIndex: index + 1),
                onMoveTrackedExerciseToNextSpot: () =>
                    onMoveTrackedExerciseToNextSpot(index),
                setCollapsedStatus: setCollapsedStatus,
                trackedExercise: trackedExercise,
                isMetricSystemSelected: configProvider.isMetricSystemSelected,
                // Tracked exercise will show as collapsed if:
                // 1. A reorder is in progress.
                // 2. The tracked exercise is collapsed manually.
                // 3. The tracked exercise auto collapses when all sets are logged.
                isCollapsed: (trackedExercise.isCollapsed ?? false),
              );
            },
          ),
        ),
      ),
      padding: 115.0,
      overLayContent: Container(
        color: ConfigProvider.backgroundColorSolid,
        child: Column(
          children: [
            Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(ConfigProvider.defaultSpace),
                  child: Text(
                    title,
                    style: TextStyleTemplates.mediumBoldTextStyle(
                        ConfigProvider.mainTextColor),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(ConfigProvider.defaultSpace),
                  child: MenuAnchor(
                    style: const MenuStyle(
                      backgroundColor: WidgetStatePropertyAll<Color>(
                          ConfigProvider.backgroundColorSolid),
                      // elevation: WidgetStatePropertyAll<double>(0.0),
                    ),
                    builder: (BuildContext context, MenuController controller,
                        Widget? child) {
                      return Row(
                        spacing: .5,
                        children: [
                          IconButton(
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.comfortable,
                              backgroundColor: WidgetStatePropertyAll(
                                  ConfigProvider.mainColor),
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(
                                        ConfigProvider.defaultSpace / 2),
                                    bottomLeft: Radius.circular(
                                        ConfigProvider.defaultSpace / 2),
                                  ),
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.more_vert_sharp,
                              color: ConfigProvider.backgroundColorSolid,
                              size: ConfigProvider.smallIconSize,
                            ),
                            // style: _theme.iconButtonTheme.style,
                            onPressed: () {
                              // TODO add more options
                              if (controller.isOpen) {
                                controller.close();
                              } else {
                                controller.open();
                              }
                              // Provider.of<WorkoutProvider>(context, listen: false)
                              //     .deleteTrackedExercise(trackedExercise.id);
                            },
                          ),
                          TextButton(
                            onPressed: () {
                              onAddExercise();
                            },
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.comfortable,
                              backgroundColor: ConfigProvider.mainColor,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.only(
                                  topRight: Radius.circular(
                                      ConfigProvider.defaultSpace / 2),
                                  bottomRight: Radius.circular(
                                      ConfigProvider.defaultSpace / 2),
                                ),
                              ),
                            ),
                            child: Text(
                              "ADD EXERCISE",
                              style: TextStyleTemplates.smallBoldTextStyle(
                                Utility.getTextColorBasedOnBackground(),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                    menuChildren: [
                      DefaultMenuItemButton(
                        icon: Icons.edit_rounded,
                        label: 'ADJUST DETAILS',
                        onPressed: _adjustWorkoutTimes,
                      ),
                      DefaultMenuItemButton(
                        icon: Icons.delete_outline_rounded,
                        label: !workoutProvider.updatingLoggedWorkout
                            ? "CANCEL WORKOUT"
                            : "CANCEL UPDATE",
                        iconColor: Colors.red,
                        labelColor: Colors.red,
                        onPressed: () async {
                          var res = await Helper.showConfirmationDialogForm(
                              context: context,
                              message: !workoutProvider.updatingLoggedWorkout
                                  ? ConfigProvider.cancelInProgressWorkoutText
                                  : ConfigProvider.cancelUpdateWorkoutText,
                              confimationButtonLabel: "CONFIRM",
                              confirmationButtonColor: Colors.red,
                              cancelButtonColor: ConfigProvider.backgroundColor,
                              cancelButtonLabel: 'RESUME');

                          if (res ?? false) {
                            workoutProvider.cancelInProgressWorkout();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (workoutProvider.inProgressWorkoutStartTime != null)
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: ConfigProvider.defaultSpace,
                ),
                decoration: const BoxDecoration(
                  // color: ConfigProvider.mainColor,
                  border: Border(
                    top: BorderSide(
                        width: 1, color: ConfigProvider.backgroundColor),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        alignment: Alignment.center,
                        margin:
                            const EdgeInsets.all(ConfigProvider.defaultSpace),
                        child: elapsedTimeString.isNotEmpty
                            ? Text(
                                elapsedTimeString,
                                style: TextStyleTemplates.mediumBoldTextStyle(
                                    ConfigProvider.mainTextColor),
                              )
                            : ElapsedTimeTimer(
                                startTime: workoutProvider
                                    .inProgressWorkoutStartTime!),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: Icon(
                              reorderInProgress
                                  ? Icons.menu_open_rounded
                                  : Icons.menu,
                              color: reorderInProgress
                                  ? Colors.red
                                  : ConfigProvider.mainColor,
                              size: ConfigProvider.defaultIconSize,
                            ),
                            onPressed: () {
                              setState(() {
                                reorderInProgress = !reorderInProgress;
                              });
                            },
                          ),
                          if (!workoutProvider.updatingLoggedWorkout)
                            IconButton(
                              icon: const Icon(
                                Icons.timer_outlined,
                                color: ConfigProvider.mainColor,
                                size: ConfigProvider.defaultIconSize,
                              ),
                              onPressed: () {
                                Helper.showDialogForm(
                                  context: context,
                                  barrierDismissible: false,
                                  content: const Center(child: RestTimer()),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      showActionButton: workoutProvider.isInProgressWorkoutReadyTofinish(),
      actionButtonLabel:
          !workoutProvider.updatingLoggedWorkout ? "FINISH" : "UPDATE",
      onActionButtonPressed: () async {
        if (!workoutProvider.updatingLoggedWorkout) {
          workoutProvider.finishInProgressWorkout();
        } else {
          var res = await workoutProvider.finishUpdatingWorkoutHistoryEntry();
          if (context.mounted) {
            Helper.showMessageBar(
                context: context,
                message: '${res.message}',
                isError: !res.success);
          }
        }
        widget.navigateToWorkoutHistory();
      },
    );
  }
}
