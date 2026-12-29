import 'package:tipsterino/src/features/tip_helper/tip_helper.dart';

class FakeTipHintsRepository implements TipHintsRepository {
  FakeTipHintsRepository([this.hints = const []]);

  List<TipHint> hints;
  int fetches = 0;

  @override
  Future<Map<int, TipHint>> fetch() async {
    fetches++;
    return {for (final hint in hints) hint.fixtureId: hint};
  }
}
