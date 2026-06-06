import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ════════════════════════════════════════════════════════════════
///  RideSync — Premium Design System
///  Palette: Midnight Navy + Burnished Gold + Rose emergency accent
/// ════════════════════════════════════════════════════════════════

class AppColors {
  // Core background layers
  static const bg0 = Color(0xFF080C14); // deepest navy-black
  static const bg1 = Color(0xFF0D1525); // card/surface
  static const bg2 = Color(0xFF131D35); // elevated card

  // Primary accent — burnished gold
  static const gold = Color(0xFFE8B84B);
  static const goldLight = Color(0xFFF5D080);
  static const goldDark = Color(0xFFB8892A);

  // Secondary — electric indigo
  static const indigo = Color(0xFF5B72E8);
  static const indigoLight = Color(0xFF8090FF);

  // Status
  static const success = Color(0xFF3DDC84);
  static const danger = Color(0xFFFF4D6D);
  static const dangerDark = Color(0xFF990022);
  static const warning = Color(0xFFFFB347);

  // Text
  static const textPrimary = Color(0xFFF0F2FF);
  static const textSecondary = Color(0xFF8892B0);
  static const textHint = Color(0xFF4A5578);

  // Borders & dividers
  static const borderSubtle = Color(0x1AFFFFFF);
  static const borderGold = Color(0x33E8B84B);
  static const borderMedium = Color(0x26FFFFFF);

  // Gradient stops
  static const gradStart = Color(0xFF0A0F1E);
  static const gradEnd = Color(0xFF0D1A32);
}

class AppGradients {
  static const heroBackground = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.gradStart, AppColors.gradEnd],
    stops: [0.0, 1.0],
  );

  static const goldShimmer = LinearGradient(
    colors: [AppColors.goldDark, AppColors.gold, AppColors.goldLight, AppColors.gold],
    stops: [0.0, 0.4, 0.6, 1.0],
  );

  static const cardGlass = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x14FFFFFF), Color(0x06FFFFFF)],
  );

  static const goldButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.gold, AppColors.goldDark],
  );

  static const dangerButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF4D6D), Color(0xFFCC2244)],
  );

  static const warningButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.warning, Color(0xFFCC8400)],
  );

  static const glassGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x33E8B84B), Color(0x0AE8B84B)],
  );

  static const successBadge = LinearGradient(
    colors: [Color(0xFF1A5F3D), Color(0xFF0D3D26)],
  );
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg0,
      colorScheme: ColorScheme.dark(
        primary: AppColors.gold,
        secondary: AppColors.indigo,
        surface: AppColors.bg1,
        error: AppColors.danger,
        onPrimary: AppColors.bg0,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.montserrat(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
        ),
        displayMedium: GoogleFonts.montserrat(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineMedium: GoogleFonts.montserrat(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
        titleLarge: GoogleFonts.inter(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        bodyLarge: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 16),
        bodyMedium: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14),
        labelSmall: GoogleFonts.inter(
          color: AppColors.textSecondary,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.montserrat(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
          letterSpacing: 2,
        ),
        iconTheme: const IconThemeData(color: AppColors.gold),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.bg0,
          elevation: 0,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.montserrat(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 1.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.gold,
          side: const BorderSide(color: AppColors.gold, width: 1.5),
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.montserrat(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 1.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bg2,
        hintStyle: GoogleFonts.inter(color: AppColors.textHint, fontSize: 15),
        labelStyle: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderMedium),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
      ),
      dividerColor: AppColors.borderSubtle,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
      ),
      iconTheme: const IconThemeData(color: AppColors.gold),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bg2,
        contentTextStyle: GoogleFonts.inter(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// ─── Reusable Widgets ──────────────────────────────────────────

/// Glass card with gold border
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool goldBorder;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 20,
    this.goldBorder = false,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppGradients.cardGlass,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? (goldBorder ? AppColors.borderGold : AppColors.borderSubtle),
          width: goldBorder ? 1.5 : 1.0,
        ),
        color: AppColors.bg1,
      ),
      padding: padding ?? const EdgeInsets.all(24),
      child: child,
    );
  }
}

/// Gold gradient primary button
class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;

  const GoldButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: onPressed == null
              ? const LinearGradient(colors: [Color(0xFF2A2E3A), Color(0xFF1E2130)])
              : AppGradients.goldButton,
          borderRadius: BorderRadius.circular(14),
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  )
                ]
              : [],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: onPressed == null ? AppColors.textHint : AppColors.bg0,
            shadowColor: Colors.transparent,
            minimumSize: Size(double.infinity, height),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: isLoading ? null : onPressed,
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: AppColors.bg0,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      label,
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: 1.5,
                        color: onPressed == null ? AppColors.textHint : AppColors.bg0,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Section label chip
class SectionLabel extends StatelessWidget {
  final String text;
  final Color? color;

  const SectionLabel(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.montserrat(
        color: color ?? AppColors.gold,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 2,
      ),
    );
  }
}

/// ─── App-wide AppBar ───────────────────────────────────────────
PreferredSizeWidget rsAppBar(
  String title, {
  List<Widget>? actions,
  Widget? leading,
  bool noBorder = false,
}) {
  return AppBar(
    title: Text(
      title.toUpperCase(),
      style: GoogleFonts.montserrat(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
        fontSize: 16,
        letterSpacing: 3,
      ),
    ),
    backgroundColor: Colors.transparent,
    elevation: 0,
    centerTitle: true,
    leading: leading,
    actions: actions,
    bottom: noBorder
        ? null
        : PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, AppColors.borderGold, Colors.transparent],
                ),
              ),
            ),
          ),
  );
}
