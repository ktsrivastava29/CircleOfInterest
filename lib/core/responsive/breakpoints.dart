/// Width breakpoints (logical px) shared by every screen so the layout
/// changes at the same points everywhere.
///   < 600     phone      : bottom navigation, single column
///   600–959   tablet     : bottom navigation, multi-column grids
///   >= 720    desktop/web: side navigation rail
///   >= 960    wide       : two-column detail layouts
abstract final class Breakpoints {
  static const double rail = 720;
  static const double wide = 960;
  static const double maxContent = 1100;
  static const double maxForm = 640;
}
