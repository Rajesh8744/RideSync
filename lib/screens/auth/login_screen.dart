import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/auth_provider.dart' as ap;
import '../../theme/app_theme.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<ap.AuthProvider>(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Deep gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.4, -0.6),
                radius: 1.2,
                colors: [Color(0xFF1A2645), AppColors.bg0],
              ),
            ),
          ),

          // Subtle radial glow behind hero text
          Positioned(
            top: size.height * 0.08,
            left: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.gold.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Bottom decorative arc
          Positioned(
            bottom: -80,
            right: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.indigo.withValues(alpha: 0.1),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 56),

                  // Badge chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.borderGold),
                      borderRadius: BorderRadius.circular(20),
                      color: AppColors.gold.withValues(alpha: 0.08),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'REAL-TIME CONVOY TRACKING',
                          style: GoogleFonts.inter(
                            color: AppColors.gold,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms),

                  const SizedBox(height: 28),

                  // App name
                  Text(
                    'RIDE',
                    style: GoogleFonts.montserrat(
                      fontSize: 76,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      height: 0.9,
                      letterSpacing: -2,
                    ),
                  ).animate().slideY(begin: 0.3, end: 0, duration: 700.ms).fadeIn(),

                  ShaderMask(
                    shaderCallback: (bounds) => AppGradients.goldShimmer.createShader(bounds),
                    child: Text(
                      'SYNC',
                      style: GoogleFonts.montserrat(
                        fontSize: 76,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 0.9,
                        letterSpacing: -2,
                      ),
                    ),
                  ).animate(delay: 100.ms).slideY(begin: 0.3, end: 0, duration: 700.ms).fadeIn(),

                  const SizedBox(height: 20),

                  Text(
                    'Ride together.\nArrive together.',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      color: AppColors.textSecondary,
                      height: 1.6,
                      fontWeight: FontWeight.w400,
                    ),
                  ).animate(delay: 250.ms).fadeIn(duration: 700.ms),

                  const Spacer(),

                  // Feature highlights
                  ...[
                    [Icons.gps_fixed_rounded, 'Live GPS for every rider in your convoy'],
                    [Icons.forum_rounded, 'Real-time encrypted group messaging'],
                    [Icons.shield_rounded, 'Crash detection & emergency SOS'],
                  ].asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18.0),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: AppColors.gold.withValues(alpha: 0.1),
                              border: Border.all(color: AppColors.borderGold),
                            ),
                            child: Icon(item[0] as IconData, color: AppColors.gold, size: 20),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              item[1] as String,
                              style: GoogleFonts.inter(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ).animate(delay: Duration(milliseconds: 350 + idx * 120))
                          .slideX(begin: -0.15, end: 0, duration: 600.ms, curve: Curves.easeOut)
                          .fadeIn(),
                    );
                  }),

                  const SizedBox(height: 36),

                  // Error message
                  if (auth.errorMessage.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: AppColors.danger, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              auth.errorMessage,
                              style: GoogleFonts.inter(
                                  color: AppColors.danger, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Google Sign-In button
                  GestureDetector(
                    onTap: auth.isLoading ? null : () => auth.signInWithGoogle(),
                    child: Container(
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.18),
                            blurRadius: 28,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: auth.isLoading
                          ? const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: AppColors.bg0,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.network(
                                  'https://developers.google.com/identity/images/g-logo.png',
                                  width: 22,
                                  height: 22,
                                  errorBuilder: (ctx, err, st) =>
                                      const Icon(Icons.g_mobiledata,
                                          color: Colors.red, size: 26),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  'Continue with Google',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF1A1A2E),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                    ).animate(delay: 750.ms)
                        .slideY(begin: 0.25, end: 0, duration: 600.ms)
                        .fadeIn(),
                  ),

                  const SizedBox(height: 24),

                  Center(
                    child: Text(
                      'Your identity & ride history sync to\nyour Google Account securely.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: AppColors.textHint,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ).animate(delay: 950.ms).fadeIn(),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
