import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text styles that match the HTML design (DM Sans).
class AppText {
  AppText._();

  static const font = 'DMSans';

  static const h1 = TextStyle(
    fontFamily: font,
    fontSize: 29,
    height: 1.15,
    letterSpacing: -1,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
  );
  static const h2 = TextStyle(
    fontFamily: font,
    fontSize: 21,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w800,
    color: AppColors.text,
  );
  static const h3 = TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const title = TextStyle(
    fontFamily: font,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontFamily: font,
    fontSize: 12,
    height: 1.5,
    color: AppColors.muted,
  );
  static const small = TextStyle(
    fontFamily: font,
    fontSize: 10,
    color: AppColors.muted,
  );
  static const eyebrow = TextStyle(
    fontFamily: font,
    fontSize: 10,
    letterSpacing: 1.8,
    fontWeight: FontWeight.w800,
    color: AppColors.accentSoft,
  );
  static const label = TextStyle(
    fontFamily: font,
    fontSize: 10,
    letterSpacing: 0.8,
    fontWeight: FontWeight.w800,
    color: AppColors.label,
  );
  static const link = TextStyle(
    fontFamily: font,
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    color: AppColors.accentSoft,
  );
  static const button = TextStyle(
    fontFamily: font,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent2,
      tertiary: AppColors.accent3,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.borderStrong),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: AppText.font,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
      textTheme: const TextTheme(
        headlineLarge: AppText.h1,
        headlineMedium: AppText.h2,
        titleMedium: AppText.h3,
        bodyMedium: AppText.body,
        bodySmall: AppText.small,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppText.h3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.field,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 15,
        ),
        hintStyle: const TextStyle(color: Color(0xFF777777), fontSize: 12),
        errorStyle: const TextStyle(color: AppColors.danger, fontSize: 10.5),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: Color(0x558B5CF6),
        selectionHandleColor: AppColors.accent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
          side: const BorderSide(color: AppColors.border),
        ),
        titleTextStyle: AppText.h3.copyWith(fontSize: 17),
        contentTextStyle: AppText.body.copyWith(fontSize: 13),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface2,
        contentTextStyle: const TextStyle(
          fontFamily: AppText.font,
          color: AppColors.text,
          fontSize: 12.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.navBorder),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentSoft,
          textStyle: const TextStyle(
            fontFamily: AppText.font,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: Color(0xFF777777)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.accent
              : Colors.transparent,
        ),
      ),
      datePickerTheme: const DatePickerThemeData(
        backgroundColor: AppColors.surface,
        headerBackgroundColor: AppColors.selectedBg,
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surface,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 24,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
    );
  }
}
