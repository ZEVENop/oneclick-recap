import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF09090B);
  static const card = Color(0xFF131317);
  static const cardBorder = Color(0xFF23232B);
  static const redAccent = Color(0xFFFF173A);
  static const orangeAccent = Color(0xFFFF6D00);
  static const textPrimary = Color(0xFFF5F5F7);
  static const textMuted = Color(0xFF9494A3);
  static const greenReady = Color(0xFF22C55E);
  static const blueProgress = Color(0xFF3B82F6);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [redAccent, orangeAccent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AmbientScaffold extends StatelessWidget {
  final Widget? appBarTitle;
  final List<Widget>? actions;
  final bool showBack;
  final Widget body;
  final Widget? floatingActionButton;

  const AmbientScaffold({
    super.key,
    this.appBarTitle,
    this.actions,
    this.showBack = false,
    required this.body,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          // Top-right warm orange glow
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.orangeAccent.withOpacity(0.22),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Bottom-left deep red glow
          Positioned(
            bottom: -110,
            left: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.redAccent.withOpacity(0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                if (appBarTitle != null || showBack)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        if (showBack) ...[
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                            ),
                          ),
                          const SizedBox(width: 14),
                        ],
                        if (appBarTitle != null) Expanded(child: appBarTitle!),
                        if (actions != null) ...actions!,
                      ],
                    ),
                  ),
                Expanded(child: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

ThemeData buildProDarkTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.orangeAccent,
      secondary: AppColors.redAccent,
      surface: AppColors.card,
    ),
    textTheme: GoogleFonts.notoSansMyanmarTextTheme(ThemeData.dark().textTheme),
    useMaterial3: true,
  );
}
