import 'package:flutter/material.dart';

/// Central palette for the Muallim Group "quiet luxury" design language.
///
/// The system is built around warm champagne gold on cool porcelain surfaces,
/// with deep ink panels used for hero moments and navigation. Every screen
/// should pull color from here instead of hard-coding hex values.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Backgrounds / surfaces - porcelain & alpine white
  // ---------------------------------------------------------------------------
  static const Color primaryBackground = Color(0xFFF6F7FB);
  static const Color secondaryBackground = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color elevatedCard = Color(0xFFF1F3F7);
  static const Color surfaceSubtle = Color(0xFFF8F9FC);
  static const Color surfaceOverlay = Color(0x80FFFFFF);

  // ---------------------------------------------------------------------------
  // Brand - champagne gold
  // ---------------------------------------------------------------------------
  static const Color primaryGold = Color(0xFFD8B66A);
  static const Color secondaryGold = Color(0xFFB99045);
  static const Color lightGold = Color(0xFFF4E4BE);
  static const Color brightGold = Color(0xFFF2DCA6);
  static const Color deepGold = Color(0xFF9A7234);

  // ---------------------------------------------------------------------------
  // Text - ink charcoal and cool greys
  // ---------------------------------------------------------------------------
  static const Color primaryText = Color(0xFF1B2433);
  static const Color secondaryText = Color(0xFF5F6B7E);
  static const Color mutedText = Color(0xFF94A3B8);
  static const Color faintText = Color(0xFFCBD5E1);

  // Text on dark ink surfaces
  static const Color onInk = Color(0xFFF8FAFC);
  static const Color onInkMuted = Color(0xFFA7B2C4);
  static const Color onInkFaint = Color(0xFF6C7A90);

  // ---------------------------------------------------------------------------
  // Ink surfaces - used for hero cards, sidebar and brand panels
  // ---------------------------------------------------------------------------
  static const Color ink = Color(0xFF0B1220);
  static const Color inkSoft = Color(0xFF111A2C);
  static const Color inkElevated = Color(0xFF18233A);
  static const Color inkBorder = Color(0xFF24314C);

  // ---------------------------------------------------------------------------
  // Borders - hairline, cool
  // ---------------------------------------------------------------------------
  static const Color border = Color(0xFFE5E9F0);
  static const Color borderSoft = Color(0xFFD8DFE7);
  static const Color borderStrong = Color(0xFFCFD6E0);
  static const Color borderGold = Color(0xFFD8B66A);

  // ---------------------------------------------------------------------------
  // Semantic
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF239B70);
  static const Color error = Color(0xFFDC5656);
  static const Color warning = Color(0xFFC9973F);
  static const Color info = Color(0xFF5188C7);

  static const Color successSoft = Color(0xFFE6F5EF);
  static const Color errorSoft = Color(0xFFFBEAEA);
  static const Color warningSoft = Color(0xFFFBF3E2);
  static const Color infoSoft = Color(0xFFEAF2FB);

  // Soft gold background
  static const Color softGoldBackground = Color(0xFFFBF5E8);

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF1D99C), Color(0xFFD8B66A), Color(0xFFB99045)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldPanelGradient = LinearGradient(
    colors: [Color(0xFFF8EDD1), Color(0xFFEFD9A4), Color(0xFFE0C07E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF7F8FB), Color(0xFFF1F3F8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0x80FFFFFF), Color(0x66FFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldSoftGradient = LinearGradient(
    colors: [Color(0x33D8B66A), Color(0x11B99045)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFFF1D99C), Color(0xFFD8B66A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundSheen = LinearGradient(
    colors: [Color(0xFFF1F3F8), Color(0xFFF7F8FB), Color(0xFFFFFFFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient glassBorderGradient = LinearGradient(
    colors: [Color(0xFFE5E9F0), Color(0xFFD8B66A), Color(0xFFE5E9F0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Deep, architectural ink used for premium hero panels.
  static const LinearGradient inkGradient = LinearGradient(
    colors: [Color(0xFF0A101C), Color(0xFF141F33), Color(0xFF0C1524)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Sidebar / navigation panel gradient.
  static const LinearGradient sidebarGradient = LinearGradient(
    colors: [Color(0xFF0A101C), Color(0xFF0F1828), Color(0xFF0A101C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Warm radial glow used behind gold accents.
  static const RadialGradient inkGoldGlow = RadialGradient(
    colors: [Color(0x40D8B66A), Color(0x14D8B66A), Color(0x00D8B66A)],
    stops: [0.0, 0.55, 1.0],
  );

  /// Soft page glow for empty / auth surfaces.
  static const RadialGradient pageGlow = RadialGradient(
    colors: [Color(0x1AD8B66A), Color(0x00D8B66A)],
    stops: [0.0, 1.0],
  );
}
