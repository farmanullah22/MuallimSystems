import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// Typographic scale for the product. Inter keeps the UI crisp and modern;
/// display sizes use tight tracking so large numbers feel editorial.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _inter({
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    double? height,
    Color? color,
  }) {
    final base = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
    if (!GoogleFonts.config.allowRuntimeFetching) return base;
    return GoogleFonts.inter(textStyle: base);
  }

  static TextStyle get display => _inter(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.4,
        height: 1.05,
        color: AppColors.primaryText,
      );

  static TextStyle get h1 => _inter(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
        height: 1.12,
        color: AppColors.primaryText,
      );

  static TextStyle get h2 => _inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: AppColors.primaryText,
      );

  static TextStyle get metricLarge => _inter(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
        color: AppColors.primaryText,
      );

  static TextStyle get metric => _inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.primaryText,
      );

  static TextStyle get sectionTitle => _inter(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.primaryText,
      );

  static TextStyle get cardTitle => _inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryText,
      );

  static TextStyle get label => _inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.secondaryText,
      );

  static TextStyle get caption => _inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.mutedText,
      );

  /// Uppercase micro-label used above titles and on hero panels.
  static TextStyle get overline => _inter(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
        color: AppColors.mutedText,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final fontTheme = GoogleFonts.config.allowRuntimeFetching
        ? GoogleFonts.interTextTheme(base.textTheme)
        : base.textTheme;
    final textTheme = fontTheme.apply(
      bodyColor: AppColors.primaryText,
      displayColor: AppColors.primaryText,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryGold,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.primaryGold,
      onPrimary: const Color(0xFF171104),
      secondary: AppColors.secondaryGold,
      onSecondary: const Color(0xFF171104),
      surface: AppColors.cardBackground,
      onSurface: AppColors.primaryText,
      error: AppColors.error,
      onError: const Color(0xFF1A0A0A),
      outline: AppColors.border,
      outlineVariant: AppColors.borderSoft,
      surfaceContainerHighest: AppColors.elevatedCard,
      surfaceContainerHigh: AppColors.cardBackground,
      surfaceContainer: AppColors.secondaryBackground,
      surfaceContainerLow: AppColors.primaryBackground,
      surfaceContainerLowest: AppColors.surfaceSubtle,
      inverseSurface: AppColors.primaryText,
      onInverseSurface: AppColors.ink,
      shadow: Colors.black,
      scrim: const Color(0xCC000000),
    );

    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.primaryBackground,
      primaryColor: AppColors.primaryGold,
      canvasColor: AppColors.primaryBackground,
      colorScheme: scheme,
      splashColor: AppColors.primaryGold.withValues(alpha: 0.08),
      highlightColor: AppColors.primaryGold.withValues(alpha: 0.05),
      hoverColor: AppColors.primaryGold.withValues(alpha: 0.04),
      focusColor: AppColors.primaryGold.withValues(alpha: 0.10),
      textTheme: textTheme.copyWith(
        headlineLarge: textTheme.headlineLarge?.copyWith(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1.0, color: AppColors.primaryText),
        headlineMedium: textTheme.headlineMedium?.copyWith(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: AppColors.primaryText),
        titleLarge: textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: AppColors.primaryText),
        titleMedium: textTheme.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.primaryText),
        titleSmall: textTheme.titleSmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryText),
        bodyLarge: textTheme.bodyLarge?.copyWith(fontSize: 15, color: AppColors.secondaryText, height: 1.5),
        bodyMedium: textTheme.bodyMedium?.copyWith(fontSize: 14, color: AppColors.secondaryText, height: 1.45),
        bodySmall: textTheme.bodySmall?.copyWith(fontSize: 12, color: AppColors.mutedText),
        labelLarge: textTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryText),
        labelMedium: textTheme.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.secondaryText),
        labelSmall: textTheme.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.mutedText),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primaryBackground,
        foregroundColor: AppColors.primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 64,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: AppColors.primaryBackground,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarDividerColor: AppColors.borderSoft,
        ),
        titleTextStyle: GoogleFonts.inter(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: AppColors.primaryText),
        iconTheme: const IconThemeData(color: AppColors.primaryText, size: 22),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: const BorderSide(color: AppColors.borderSoft),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.borderSoft, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.primaryText),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          highlightColor: AppColors.primaryGold.withValues(alpha: 0.10),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceSubtle,
        hintStyle: GoogleFonts.inter(color: AppColors.mutedText, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: AppColors.secondaryText, fontSize: 14),
        floatingLabelStyle: GoogleFonts.inter(color: AppColors.primaryGold, fontSize: 13.5),
        prefixIconColor: AppColors.secondaryText,
        suffixIconColor: AppColors.secondaryText,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: const BorderSide(color: AppColors.primaryGold, width: 1.4)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: const BorderSide(color: AppColors.error)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: const BorderSide(color: AppColors.error, width: 1.4)),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSpacing.inputRadius), borderSide: BorderSide(color: AppColors.borderSoft.withValues(alpha: 0.6))),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          foregroundColor: const Color(0xFF1A1405),
          backgroundColor: AppColors.primaryGold,
          disabledBackgroundColor: AppColors.elevatedCard,
          disabledForegroundColor: AppColors.mutedText,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.buttonRadius)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          minimumSize: const Size.fromHeight(56),
          side: const BorderSide(color: AppColors.borderStrong),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.buttonRadius)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryGold,
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryGold,
        foregroundColor: Color(0xFF171104),
        elevation: 4,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.elevatedCard,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.elevatedCard,
        dragHandleColor: AppColors.borderStrong,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.elevatedCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppColors.border)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.elevatedCard,
        surfaceTintColor: Colors.transparent,
        textStyle: GoogleFonts.inter(color: AppColors.primaryText, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.secondaryBackground,
        selectedColor: AppColors.primaryGold.withValues(alpha: 0.18),
        side: const BorderSide(color: AppColors.borderSoft),
        labelStyle: GoogleFonts.inter(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primaryGold.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.inter(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.brightGold : AppColors.mutedText);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? AppColors.primaryGold : AppColors.mutedText, size: 24);
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.ink,
        indicatorColor: AppColors.primaryGold.withValues(alpha: 0.16),
        selectedIconTheme: const IconThemeData(color: AppColors.primaryGold),
        unselectedIconTheme: const IconThemeData(color: AppColors.onInkFaint),
        selectedLabelTextStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryGold),
        unselectedLabelTextStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.onInkFaint),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.brightGold,
        unselectedLabelColor: AppColors.mutedText,
        indicatorColor: AppColors.primaryGold,
        dividerColor: Colors.transparent,
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.inkElevated,
        contentTextStyle: GoogleFonts.inter(color: AppColors.primaryText),
        actionTextColor: AppColors.primaryGold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.inkElevated,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        textStyle: GoogleFonts.inter(fontSize: 12, color: AppColors.primaryText),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.18)),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.secondaryText,
        textColor: AppColors.primaryText,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const Color(0xFF171104);
          return AppColors.secondaryText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primaryGold;
          return AppColors.elevatedCard;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return AppColors.borderStrong;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primaryGold;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Color(0xFF171104)),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primaryGold;
          return AppColors.secondaryText;
        }),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primaryGold,
        linearTrackColor: AppColors.elevatedCard,
        circularTrackColor: AppColors.elevatedCard,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primaryGold,
        selectionColor: AppColors.primaryGold.withValues(alpha: 0.30),
        selectionHandleColor: AppColors.primaryGold,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.primaryGold,
        inactiveTrackColor: AppColors.borderStrong,
        thumbColor: AppColors.primaryGold,
        overlayColor: Color(0x33D8B66A),
      ),
      bottomAppBarTheme: const BottomAppBarThemeData(
        color: AppColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.secondaryBackground,
        surfaceTintColor: Colors.transparent,
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.elevatedCard,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.ink,
        headerForegroundColor: AppColors.primaryText,
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.elevatedCard,
      ),
    );
  }
}
