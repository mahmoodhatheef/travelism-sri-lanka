import 'package:flutter/material.dart';

/// Every colour used in Travelism lives here.
///
/// Rule: never type a hex colour inside a screen or widget. Always use one of
/// these names, so the whole app keeps the same design system.
class AppColors {
  AppColors._(); // Private constructor: this class is only a container.

  // --- Agreed design system ---
  static const Color sage = Color(0xFFC1CB9C); // Primary
  static const Color charcoal = Color(0xFF3D4544); // Secondary
  static const Color background = Color(0xFFF5F5F5); // Main background
  static const Color card = Color(0xFFE5E6E1); // Card background
  static const Color olive = Color(0xFF939177); // Accent
  static const Color white = Color(0xFFFFFFFF);

  // --- Supporting tones (lighter/darker versions of the palette) ---
  static const Color sageLight = Color(0xFFE6EAD4);
  static const Color textMuted = Color(0xFF6E7472);
  static const Color navInactive = Color(0xFF9AA09E);

  // --- Status colours (needed for errors and success messages) ---
  static const Color error = Color(0xFFB3261E);
  static const Color success = Color(0xFF5E7A3C);
}
