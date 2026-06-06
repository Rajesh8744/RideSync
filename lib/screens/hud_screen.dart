import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/group_provider.dart';
import '../services/staleness_service.dart';
import 'chat_screen.dart';
import 'sos_screen.dart';
import '../theme/app_theme.dart';

class HudScreen extends StatefulWidget {
  const HudScreen({super.key});

  @override
  State<HudScreen> createState() => _HudScreenState();
}

class _HudScreenState extends State<HudScreen> {
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _showChat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gp = Provider.of<GroupProvider>(context);

    final activeCount = gp.currentGroup?.members.values
            .where((u) => u.status == 'active')
            .length ??
        0;

    final bool hasDestination =
        gp.currentGroup?.destinationLat != null &&
        gp.currentGroup?.destinationLng != null;

    String centerLabel = 'NO DESTINATION';
    if (hasDestination && gp.myPosition != null) {
      final dist = (gp.currentGroup!.destinationLat != null)
          ? ((Offset(
                  gp.myPosition!.latitude - gp.currentGroup!.destinationLat!,
                  gp.myPosition!.longitude - gp.currentGroup!.destinationLng!,
                ).distance *
                111) // rough km per degree
            )
          : 0.0;
      centerLabel = '${dist.toStringAsFixed(1)} KM';
    }

    final bool hasSOS =
        gp.currentGroup?.members.values.any((u) => u.status == 'emergency') ??
        false;

    return GestureDetector(
      onVerticalDragEnd: (details) {
        if (details.primaryVelocity != null &&
            details.primaryVelocity! < -300) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bg0,
        body: Stack(
          children: [
            // Background Glow
            Positioned.fill(
              child: CustomPaint(
                painter: _HudGlowPainter(hasSOS ? AppColors.danger : AppColors.gold),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // ── Top Strip ──────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg1.withValues(alpha: 0.8),
                      border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          gp.currentGroup?.name.toUpperCase() ?? 'CONVOY',
                          style: GoogleFonts.montserrat(
                            color: AppColors.gold,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$activeCount RIDER${activeCount == 1 ? '' : 'S'} ACTIVE',
                              style: GoogleFonts.inter(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (hasSOS)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      color: AppColors.danger.withValues(alpha: 0.9),
                      child: Text(
                        '🚨 EMERGENCY — RIDER NEEDS HELP!',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat())
                    .shimmer(duration: 800.ms, color: Colors.white.withValues(alpha: 0.5)),

                  // ── Center Distance ─────────────────────────
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'DESTINATION',
                            style: GoogleFonts.montserrat(
                              color: AppColors.textHint,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            centerLabel,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.montserrat(
                              color: AppColors.textPrimary,
                              fontSize: 64,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
                    ),
                  ),

                  // ── Rider status pills ──────────────────────
                  if (gp.currentGroup != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: gp.currentGroup!.members.values.map((u) {
                          final status = StalenessService.getSignalStatus(u.timestamp);
                          final color = StalenessService.getSignalColor(status);
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.bg1,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: color,
                                    boxShadow: [
                                      BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 4),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  u.name,
                                  style: GoogleFonts.inter(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                  // ── Bottom 3 Action Buttons ─────────────────
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    decoration: BoxDecoration(
                      color: AppColors.bg1.withValues(alpha: 0.9),
                      border: Border(top: BorderSide(color: AppColors.borderSubtle)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            // SOS
                            Expanded(
                              child: _hudButton(
                                label: 'SOS',
                                icon: Icons.warning_rounded,
                                color: AppColors.danger,
                                onTap: () {
                                  gp.crashService.triggerManualSOS();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const SosScreen()),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Stop / Resume
                            Expanded(
                              flex: 2,
                              child: _hudPlayButton(gp),
                            ),
                            const SizedBox(width: 12),
                            // Chat
                            Expanded(
                              child: _hudButton(
                                label: 'CHAT',
                                icon: Icons.chat_bubble_rounded,
                                color: AppColors.indigo,
                                onTap: () => _showChat(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.keyboard_arrow_up_rounded, color: AppColors.textHint, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'SWIPE UP FOR MAP',
                              style: GoogleFonts.montserrat(color: AppColors.textHint, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                            ),
                          ],
                        ).animate(onPlay: (c) => c.repeat()).slideY(begin: 0.5, end: -0.5, duration: 1500.ms).fadeIn().fadeOut(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.montserrat(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudPlayButton(GroupProvider gp) {
    final isActive = gp.myStatus == 'active';
    final color = isActive ? AppColors.warning : AppColors.success;
    
    return GestureDetector(
      onTap: () => gp.toggleStatus(),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          gradient: isActive ? AppGradients.warningButton : AppGradients.glassGold,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.8), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ]
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isActive ? Icons.pause_rounded : Icons.play_arrow_rounded, color: AppColors.bg0, size: 28),
            const SizedBox(width: 8),
            Text(
              isActive ? 'I STOPPED' : 'RESUME RIDE',
              style: GoogleFonts.montserrat(
                color: AppColors.bg0,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudGlowPainter extends CustomPainter {
  final Color color;
  _HudGlowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.08), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: size.width));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(_HudGlowPainter old) => old.color != color;
}
