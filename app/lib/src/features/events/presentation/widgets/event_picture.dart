import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';
import 'package:tipsterino/src/features/card_battle/presentation/widgets/topic_icon.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_scene.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/user_event.dart';

/// What a row of the inbox is about, as a small drawing. The row says the same
/// in words.
class EventPicture extends StatelessWidget {
  const EventPicture(UserEvent this.event, {super.key}) : profile = null;

  /// Something from another player, or from somebody without a visible profile.
  const EventPicture.person(this.profile, {super.key}) : event = null;

  final UserEvent? event;
  final FriendProfile? profile;

  static const _size = 52.0;
  static const _drawingSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final event = this.event;
    final profile = this.profile;
    final (colors, drawing) = event != null
        ? _ofEvent(skin, event)
        : (
            skin.style.friendScene,
            profile == null
                ? _asset('assets/play/chat.svg')
                : ProfileAvatar(profile: profile, radius: _drawingSize / 2),
          );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: skin.controlRadius,
        child: SizedBox.square(
          dimension: _size,
          child: SceneGround(
            colors: colors,
            child: Positioned.fill(child: Center(child: drawing)),
          ),
        ),
      ),
    );
  }

  static Widget _asset(String path) => SvgPicture.asset(
    path,
    width: _drawingSize,
    height: _drawingSize,
    excludeFromSemantics: true,
  );

  (SceneColors, Widget) _ofEvent(AppSkin skin, UserEvent event) {
    final AppSkin(:look, :style) = skin;
    if (event.badge case final badge?) {
      return (style.cupScene, BadgePicture(badge, radius: _drawingSize / 2));
    }
    return switch (event.type) {
      'machine' => (
        style.machineScene,
        const RobotPicture(height: _drawingSize),
      ),
      'penalty' => (style.penaltyScene, _asset(look.ballAsset)),
      'football_quiz' => (
        style.cupScene,
        const Icon(Icons.question_mark_rounded),
      ),
      'more_less' => (
        style.moreScene,
        const Padding(
          padding: EdgeInsets.all(3),
          child: ChoiceArrow(MoreLessChoice.more, color: SceneInk.chosen),
        ),
      ),
      'card_battle' => (
        style.lessScene,
        TopicIcon(
          CardTopic.place,
          size: _drawingSize,
          color: style.lessScene.text,
        ),
      ),
      'challenge' => (style.friendScene, _asset(look.versusAsset)),
      'team' => (
        style.cupScene,
        SvgPicture.string(
          style.teamSvg(
            TeamColors.of(event.payload?['team_name']?.toString() ?? ''),
          ),
          width: _drawingSize,
          height: _drawingSize,
          excludeFromSemantics: true,
        ),
      ),
      'cup' => (style.cupScene, _asset('assets/trophies/classic.svg')),
      'medal' => (
        style.machineScene,
        _asset('assets/play/medal_${(event.amount ?? 1).clamp(1, 3)}.svg'),
      ),
      'new_player' => (style.friendScene, _asset('assets/play/somebody.svg')),
      'level_up' => (style.friendScene, _asset('assets/play/growth.svg')),
      'task_completed' => (
        style.machineScene,
        _asset('assets/reactions/target.svg'),
      ),
      'tip_reactions' => (
        style.friendScene,
        _asset('assets/reactions/clap.svg'),
      ),
      'ticket_settled' when event.code == 'lost' => (
        style.machineScene,
        _asset('assets/play/ticket.svg'),
      ),
      _ => (style.friendScene, _asset('assets/play/coins.svg')),
    };
  }
}
