import 'package:flutter/material.dart';

/// Central palette for the Muallim Group "quiet luxury" design language.
///
/// A black-tie dark system: layered graphite surfaces, champagne-gold accents
/// and porcelain typography. Every screen should pull color from here instead
/// of hard-coding hex values.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Backgrounds / surfaces - layered black & graphite
  // ---------------------------------------------------------------------------
  static const Color primaryBackground = Color(0xFF050607);
  static const Color secondaryBackground = Color(0xFF0C0F13);
  static const Color cardBackground = Color(0xFF0D1015);
  static const Color elevatedCard = Color(0xFF151A21);
  static const Color surfaceSubtle = Color(0xFF090B0F);
  static const Color surfaceOverlay = Color(0xCC0C0F13);

  // ---------------------------------------------------------------------------
  // Brand - champagne gold
  // ---------------------------------------------------------------------------
  static const Color primaryGold = Color(0xFFD8B66A);
  static const Color secondaryGold = Color(0xFFB99045);
  static const Color lightGold = Color(0xFFF4E4BE);
  static const Color brightGold = Color(0xFFF2DCA6);
  static const Color deepGold = Color(0xFFC9A45C);

  // ---------------------------------------------------------------------------
  // Text - porcelain whites and smoke greys
  // ---------------------------------------------------------------------------
  static const Color primaryText = Color(0xFFF4F6F9);
  static const Color secondaryText = Color(0xFFA7B2C0);
  static const Color mutedText = Color(0xFF7E8A99);
  static const Color faintText = Color(0xFF4B5462);

  // Text on dark ink surfaces
  static const Color onInk = Color(0xFFF8FAFC);
  static const Color onInkMuted = Color(0xFFA7B2C4);
  static const Color onInkFaint = Color(0xFF6C7A90);

  // ---------------------------------------------------------------------------
  // Ink surfaces - used for hero cards, sidebar and brand panels
  // ---------------------------------------------------------------------------
  static const Color ink = Color(0xFF08090C);
  static const Color inkSoft = Color(0xFF0D1015);
  static const Color inkElevated = Color(0xFF141922);
  static const Color inkBorder = Color(0xFF232A35);

  // ---------------------------------------------------------------------------
  // Borders - hairline, warm graphite
  // ---------------------------------------------------------------------------
  static const Color border = Color(0xFF262C36);
  static const Color borderSoft = Color(0xFF1B2028);
  static const Color borderStrong = Color(0xFF343C49);
  static const Color borderGold = Color(0xFFD8B66A);

  // ---------------------------------------------------------------------------
  // Semantic
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF3FBF8F);
  static const Color error = Color(0xFFF06A6A);
  static const Color warning = Color(0xFFD9A94F);
  static const Color info = Color(0xFF6AA6E8);

  static const Color successSoft = Color(0xFF0F2A22);
  static const Color errorSoft = Color(0xFF2A1416);
  static const Color warningSoft = Color(0xFF2A2113);
  static const Color infoSoft = Color(0xFF101D2E);

  // Soft gold background for premium chips and highlights
  static const Color softGoldBackground = Color(0xFF1B160D);

  // ---------------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------------
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF5E3B5), Color(0xFFD8B66A), Color(0xFFC39C52)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldPanelGradient = LinearGradient(
    colors: [Color(0xFF2A2113), Color(0xFF1E190F), Color(0xFF15110A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF050607), Color(0xFF07090C), Color(0xFF0B0E12)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xCC11161D), Color(0xCC0B0E13)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldSoftGradient = LinearGradient(
    colors: [Color(0x33D8B66A), Color(0x11B99045)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1A1509), Color(0xFF0E0C07)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundSheen = LinearGradient(
    colors: [Color(0xFF050607), Color(0xFF07090C), Color(0xFF0A0D12)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient glassBorderGradient = LinearGradient(
    colors: [Color(0xFF2A303A), Color(0xFFD8B66A), Color(0xFF2A303A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Deep, architectural graphite used for premium hero panels.
  static const LinearGradient inkGradient = LinearGradient(
    colors: [Color(0xFF0B0E14), Color(0xFF161C26), Color(0xFF090C11)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Sidebar / navigation panel gradient.
  static const LinearGradient sidebarGradient = LinearGradient(
    colors: [Color(0xFF040506), Color(0xFF090B0F), Color(0xFF040506)],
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
