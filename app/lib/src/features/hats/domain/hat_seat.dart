/// Where a hat sits on a round picture, in hundredths of the diameter: the middle of
/// its rim, and how wide the rim is there.
class HatSeat {
  const HatSeat(this.x, this.y, this.width, {this.isBare = false});

  /// On the top of the circle, for a picture without a head.
  static const round = HatSeat(50, 16, 72);

  final double x;
  final double y;
  final double width;

  /// Whether the picture has something on its head too, so there is another one of it
  /// without that (`_bare`).
  final bool isBare;

  /// How far the highest hat stands out over the picture, in diameters.
  double get over => (width - y) / 100 < 0 ? 0 : (width - y) / 100;
}
