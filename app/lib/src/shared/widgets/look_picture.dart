import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_skin.dart';
import '../theme/team_colors.dart';

/// The wide picture of the current look, only a decoration.
class LookBanner extends StatelessWidget {
  const LookBanner({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    AppSkin.of(context).look.bannerAsset,
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
    alignment: Alignment.center,
    excludeFromSemantics: true,
  );
}

/// The tall picture of the current look, only a decoration.
class LookPanel extends StatelessWidget {
  const LookPanel({super.key});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    AppSkin.of(context).look.panelAsset,
    height: double.infinity,
    width: double.infinity,
    fit: BoxFit.cover,
    alignment: Alignment.bottomCenter,
    excludeFromSemantics: true,
  );
}

/// A team in its colours, the way the current look draws it. The name has to be
/// beside it as text.
class TeamPicture extends StatelessWidget {
  const TeamPicture(this.team, {super.key, required this.height});

  final String team;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = AppSkin.of(context).style;
    return SvgPicture.string(
      style.teamSvg(TeamColors.of(team)),
      height: height,
      width: height * style.teamAspectRatio,
      excludeFromSemantics: true,
    );
  }
}

/// Both teams of a match in a small space, at the start of a list row.
class TeamPairPicture extends StatelessWidget {
  const TeamPairPicture({
    super.key,
    required this.homeTeam,
    required this.awayTeam,
  });

  final String homeTeam;
  final String awayTeam;

  static const _width = 60.0;

  @override
  Widget build(BuildContext context) {
    final ratio = AppSkin.of(context).style.teamAspectRatio;
    // Side by side, unless the drawing is so wide that it needs its own line.
    final isWide = ratio > 1.5;
    final height = (isWide ? _width : _width / 2 - 1) / ratio;
    return SizedBox(
      width: _width,
      child: Flex(
        direction: isWide ? Axis.vertical : Axis.horizontal,
        mainAxisSize: MainAxisSize.min,
        spacing: isWide ? 4 : 2,
        children: [
          TeamPicture(homeTeam, height: height),
          TeamPicture(awayTeam, height: height),
        ],
      ),
    );
  }
}
