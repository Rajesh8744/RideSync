import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/crash_detection_service.dart';
import '../theme/app_theme.dart';

class SosScreen extends StatelessWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CrashDetectionService>(
      builder: (context, crashService, _) {
        return Scaffold(
          backgroundColor: AppColors.dangerDark,
          body: SafeArea(
            child: Stack(
              children: [
                // Pulsing Background Rings
                Center(
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.danger.withValues(alpha: 0.3), width: 2),
                    ),
                  ).animate(onPlay: (c) => c.repeat())
                  .scale(duration: 1500.ms, begin: const Offset(0.5, 0.5), end: const Offset(1.5, 1.5))
                  .fadeOut(duration: 1500.ms),
                ),
                
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: 40),
                    // Header
                    Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.danger.withValues(alpha: 0.2),
                            border: Border.all(color: AppColors.danger, width: 2),
                          ),
                          child: const Icon(Icons.warning_rounded, color: Colors.white, size: 40),
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scale(duration: 800.ms, begin: const Offset(1, 1), end: const Offset(1.1, 1.1)),
                        const SizedBox(height: 24),
                        Text(
                          'CRASH DETECTED',
                          style: GoogleFonts.montserrat(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'SOS will be sent automatically',
                          style: GoogleFonts.inter(color: Colors.white70, fontSize: 16),
                        ),
                      ],
                    ),

                    // Countdown Circle
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: crashService.countdown / 10.0,
                            strokeWidth: 12,
                            color: Colors.white,
                            backgroundColor: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${crashService.countdown}',
                              style: GoogleFonts.montserrat(
                                fontSize: 80,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              'SECONDS',
                              style: GoogleFonts.montserrat(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 2),
                            ),
                          ],
                        ),
                      ],
                    ).animate(onPlay: (c) => c.repeat())
                     .shimmer(duration: 1200.ms, color: Colors.white30),

                    // Info text & Cancel button
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            'Your name and GPS location are being sent to your emergency contact and group.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(color: Colors.white70, fontSize: 14, height: 1.5),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                          child: SizedBox(
                            width: double.infinity,
                            height: 72,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.dangerDark,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                                elevation: 8,
                                shadowColor: Colors.black.withValues(alpha: 0.5),
                              ),
                              onPressed: () {
                                crashService.cancelCrashAlert();
                                Navigator.of(context).pop();
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_rounded, size: 28),
                                  const SizedBox(width: 12),
                                  Text(
                                    "I'M OKAY — CANCEL",
                                    style: GoogleFonts.montserrat(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
