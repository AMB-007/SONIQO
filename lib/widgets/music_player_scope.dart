import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';

/// InheritedNotifier scope allowing descendant widgets to access and listen to
/// the [MusicPlayerController] without third-party dependencies.
class MusicPlayerScope extends InheritedNotifier<MusicPlayerController> {
  const MusicPlayerScope({
    super.key,
    required MusicPlayerController controller,
    required super.child,
  }) : super(notifier: controller);

  static MusicPlayerController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<MusicPlayerScope>();
    assert(scope != null, 'No MusicPlayerScope found in context');
    return scope!.notifier!;
  }

  static MusicPlayerController read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<MusicPlayerScope>();
    final widget = element?.widget as MusicPlayerScope?;
    assert(widget != null, 'No MusicPlayerScope found in context');
    return widget!.notifier!;
  }
}
