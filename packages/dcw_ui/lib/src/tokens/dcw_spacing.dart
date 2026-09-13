import 'package:flutter/widgets.dart';

/// A 4pt spacing scale. Everything in the product is a multiple of four, so
/// screens stack predictably and nothing lands on a half pixel.
abstract final class DcwSpacing {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double giant = 56;

  /// Standard horizontal page inset.
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);

  /// Inset for a card's contents.
  static const EdgeInsets card = EdgeInsets.all(lg);
}

/// Corner radii.
abstract final class DcwRadius {
  static const Radius xs = Radius.circular(4);
  static const Radius sm = Radius.circular(8);
  static const Radius md = Radius.circular(12);
  static const Radius lg = Radius.circular(16);
  static const Radius xl = Radius.circular(24);
  static const Radius pill = Radius.circular(999);

  static const BorderRadius allSm = BorderRadius.all(sm);
  static const BorderRadius allMd = BorderRadius.all(md);
  static const BorderRadius allLg = BorderRadius.all(lg);
  static const BorderRadius allXl = BorderRadius.all(xl);
  static const BorderRadius allPill = BorderRadius.all(pill);

  /// Bottom sheets are rounded at the top only.
  static const BorderRadius sheet = BorderRadius.only(
    topLeft: xl,
    topRight: xl,
  );
}

/// Minimum hit targets. Below 44x44 a control is not reliably tappable, and
/// fails accessibility review on both platforms.
abstract final class DcwSize {
  static const double minTapTarget = 44;
  static const double buttonSm = 36;
  static const double buttonMd = 48;
  static const double buttonLg = 56;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double avatarSm = 32;
  static const double avatarMd = 44;
  static const double avatarLg = 64;

  /// Bottom navigation, above the home indicator.
  ///
  /// 56 rather than Material's 80: the labels here are one short word and the
  /// extra 24 is a band of empty surface at the bottom of every screen.
  static const double navBar = 56;
}
