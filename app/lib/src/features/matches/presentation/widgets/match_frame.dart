import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/tip_helper/tip_helper.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../state/league_table_providers.dart';

/// Card of a match: the two teams on the colours of their clubs, and [child]
/// below them.
class MatchFrame extends ConsumerWidget {
  const MatchFrame({
    super.key,
    required this.homeTeam,
    required this.awayTeam,
    required this.center,
    required this.child,
    this.centerNote,
    this.caption,
    this.status,
    this.linkedFixtureId,
    this.helpedFixtureId,
    this.isLarge = false,
  });

  final String homeTeam;
  final String awayTeam;

  /// Kickoff or score between the teams.
  final String center;

  /// Small text under [center], such as the day.
  final String? centerNote;
  final Widget child;

  /// Small text above [child], such as the league.
  final String? caption;

  /// Small text at the end of the same line.
  final String? status;

  /// A tap opens the page of this match, once the server has match pages.
  final int? linkedFixtureId;

  /// The tip helper shows its facts about this match. For matches that are open
  /// for tipping.
  final int? helpedFixtureId;

  /// For the top of a page.
  final bool isLarge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final nameStyle = theme.textTheme.titleMedium?.copyWith(fontSize: 18);
    final caption = this.caption;
    final status = this.status;
    final linkedFixtureId = this.linkedFixtureId;
    final helpedFixtureId = this.helpedFixtureId;
    final hasLink =
        linkedFixtureId != null && ref.watch(matchDataEnabledProvider);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ColourBand(
          homeTeam: homeTeam,
          awayTeam: awayTeam,
          center: center,
          centerNote: centerNote,
          isLarge: isLarge,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(child: _TeamName(homeTeam, style: nameStyle)),
                  if (hasLink)
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                      semanticLabel: AppLocalizations.of(context)!.match_open,
                    ),
                  Expanded(
                    child: _TeamName(
                      awayTeam,
                      style: nameStyle,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              if (caption != null || status != null)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        caption ?? '',
                        style: muted,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (status != null) Text(status, style: muted),
                  ],
                ),
              child,
              if (helpedFixtureId != null)
                TipHelperBox(
                  fixtureId: helpedFixtureId,
                  homeTeam: homeTeam,
                  awayTeam: awayTeam,
                ),
            ],
          ),
        ),
      ],
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: hasLink
          ? InkWell(
              onTap: () => openMatch(context, linkedFixtureId),
              child: content,
            )
          : content,
    );
  }
}

void openMatch(BuildContext context, int fixtureId) =>
    context.pushNamed('match', pathParameters: {'fixtureId': '$fixtureId'});

class _TeamName extends StatelessWidget {
  const _TeamName(this.name, {required this.style, this.textAlign});

  final String name;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    name,
    textAlign: textAlign,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: style,
  );
}

/// The pictures of the teams, each on the colour of its club, with the kickoff
/// or the score between them.
class _ColourBand extends StatelessWidget {
  const _ColourBand({
    required this.homeTeam,
    required this.awayTeam,
    required this.center,
    required this.centerNote,
    required this.isLarge,
  });

  final String homeTeam;
  final String awayTeam;
  final String center;
  final String? centerNote;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final centerNote = this.centerNote;
    final card = skin.palette.card;
    final pictureHeight = skin.style.teamHeight * (isLarge ? 1.15 : 0.86);
    return CustomPaint(
      painter: _BandPainter(
        home: TeamColors.of(homeTeam).fieldOn(card),
        away: TeamColors.of(awayTeam).fieldOn(card),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: isLarge ? 84 : 64),
        child: Row(
          children: [
            Expanded(
              flex: 35,
              child: Center(
                child: TeamPicture(homeTeam, height: pictureHeight),
              ),
            ),
            Expanded(
              flex: 30,
              // Large system text and "12:30 PM" must not leave the middle.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(center, style: textTheme.titleLarge),
                    if (centerNote != null)
                      Text(centerNote, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 35,
              child: Center(
                child: TeamPicture(awayTeam, height: pictureHeight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two slanted fields; the middle stays the colour of the card.
class _BandPainter extends CustomPainter {
  const _BandPainter({required this.home, required this.away});

  final Color home;
  final Color away;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    canvas
      ..drawPath(
        Path()
          ..lineTo(width * 0.39, 0)
          ..lineTo(width * 0.31, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = home,
      )
      ..drawPath(
        Path()
          ..moveTo(width, 0)
          ..lineTo(width * 0.69, 0)
          ..lineTo(width * 0.61, height)
          ..lineTo(width, height)
          ..close(),
        Paint()..color = away,
      );
  }

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      home != oldDelegate.home || away != oldDelegate.away;
}
