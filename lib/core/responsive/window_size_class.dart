/// Responsive classes used by the application shell and page layouts.
enum WindowSizeClass {
  /// Phones and other narrow windows.
  compact,

  /// Tablets and medium desktop windows.
  medium,

  /// Large desktop and web windows.
  expanded;

  /// Resolves a responsive class from logical screen width.
  static WindowSizeClass fromWidth(double width) {
    if (width < 600) return compact;
    if (width < 1024) return medium;
    return expanded;
  }
}
