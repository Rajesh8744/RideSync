import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/group_provider.dart';
import '../theme/app_theme.dart';
import 'map_screen.dart';
import 'chat_screen.dart';
import 'dashboard_screen.dart';

class StagingScreen extends StatefulWidget {
  const StagingScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _StagingScreenState createState() => _StagingScreenState();
}

class _StagingScreenState extends State<StagingScreen> {
  bool _isReady = false;
  String _statusMessage = 'Acquiring GPS Lock...';

  @override
  void initState() {
    super.initState();
    _initRide();
  }

  void _initRide() async {
    final gp = Provider.of<GroupProvider>(context, listen: false);
    bool success = await gp.initializeRide();
    if (mounted) {
      if (success) {
        setState(() {
          _isReady = true;
          _statusMessage = 'GPS Locked. Ready to Ride.';
        });
      } else {
        setState(() {
          _statusMessage = 'Location permissions denied. Cannot start.';
        });
      }
    }
  }

  void _shareInviteCode(String code) {
    SharePlus.instance.share(
      ShareParams(
        text: 'Join my RideSync Convoy! Access Code: $code\n\nLet\'s ride together safely.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gp = Provider.of<GroupProvider>(context);
    final group = gp.currentGroup;

    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Decorative bg glow
          Positioned(
            top: -120,
            left: -120,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.gold.withValues(alpha: 0.06),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ── App bar ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: AppColors.textSecondary, size: 20),
                        onPressed: () {
                          gp.leaveGroup();
                          Navigator.pushReplacement(context,
                              MaterialPageRoute(builder: (_) => DashboardScreen()));
                        },
                      ),
                      const Spacer(),
                      Text(
                        'CONVOY LOBBY',
                        style: GoogleFonts.montserrat(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      if (group != null)
                        IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: AppColors.bg2,
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: const Icon(Icons.chat_bubble_outline_rounded,
                                color: AppColors.gold, size: 18),
                          ),
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => const ChatSheet(),
                            );
                          },
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                ),

                const SizedBox(height: 4),
                Divider(height: 1, color: AppColors.borderSubtle),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        // ── Access code card ────────────────────
                        if (group != null)
                          GlassCard(
                            goldBorder: true,
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Text(
                                  'CONVOY ACCESS CODE',
                                  style: GoogleFonts.montserrat(
                                    color: AppColors.textHint,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ShaderMask(
                                  shaderCallback: (bounds) =>
                                      AppGradients.goldShimmer.createShader(bounds),
                                  child: Text(
                                    group.id,
                                    style: GoogleFonts.montserrat(
                                      color: Colors.white,
                                      fontSize: 52,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.gold,
                                    side: const BorderSide(color: AppColors.borderGold, width: 1.5),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12)),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 10),
                                  ),
                                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                                  label: Text('SHARE INVITE',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.5,
                                      )),
                                  onPressed: () => _shareInviteCode(group.id),
                                ),
                              ],
                            ),
                          ).animate().slideY(begin: -0.15, end: 0, duration: 600.ms).fadeIn(),

                        const SizedBox(height: 24),

                        // ── Riders section label ─────────────────
                        Row(
                          children: [
                            const Icon(Icons.people_outline_rounded,
                                color: AppColors.gold, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'RIDERS IN LOBBY',
                              style: GoogleFonts.montserrat(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                            const Spacer(),
                            if (group != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  color: AppColors.gold.withValues(alpha: 0.12),
                                ),
                                child: Text(
                                  '${group.members.length}',
                                  style: GoogleFonts.montserrat(
                                    color: AppColors.gold,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // ── Member list ──────────────────────────
                        Expanded(
                          child: group == null
                              ? const Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.gold))
                              : ListView.separated(
                                  itemCount: group.members.length,
                                  separatorBuilder: (c, i) =>
                                      Divider(height: 1, color: AppColors.borderSubtle),
                                  itemBuilder: (context, index) {
                                    final member =
                                        group.members.values.elementAt(index);
                                    final isMe = member.id == gp.mySessionId;
                                    return ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 4, vertical: 6),
                                      leading: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: isMe
                                              ? AppGradients.goldButton
                                              : null,
                                          color: isMe ? null : AppColors.bg2,
                                          border: Border.all(
                                            color: isMe
                                                ? Colors.transparent
                                                : AppColors.borderSubtle,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.motorcycle_rounded,
                                          color: isMe
                                              ? AppColors.bg0
                                              : AppColors.textSecondary,
                                          size: 22,
                                        ),
                                      ),
                                      title: Text(
                                        '${member.name}${isMe ? ' • You' : ''}',
                                        style: GoogleFonts.inter(
                                          color: isMe
                                              ? AppColors.gold
                                              : AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'In Lobby',
                                        style: GoogleFonts.inter(
                                          color: AppColors.textHint,
                                          fontSize: 12,
                                        ),
                                      ),
                                      trailing: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ).animate().fadeIn(
                                        delay: Duration(
                                            milliseconds: 80 * index));
                                  },
                                ),
                        ),

                        // ── Status & launch ──────────────────────
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.bg1,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _isReady
                                        ? AppColors.success.withValues(alpha: 0.4)
                                        : AppColors.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _isReady
                                        ? const Icon(Icons.check_circle_rounded,
                                            color: AppColors.success, size: 18)
                                        : const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              color: AppColors.gold,
                                              strokeWidth: 2,
                                            ),
                                          ),
                                    const SizedBox(width: 10),
                                    Text(
                                      _statusMessage,
                                      style: GoogleFonts.inter(
                                        color: _isReady
                                            ? AppColors.success
                                            : AppColors.textSecondary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              GoldButton(
                                label: 'START RIDE',
                                onPressed: _isReady
                                    ? () {
                                        Navigator.pushReplacement(
                                          context,
                                          PageRouteBuilder(
                                            transitionDuration:
                                                const Duration(milliseconds: 800),
                                            pageBuilder: (c, a, s) =>
                                                MapScreen(),
                                            transitionsBuilder:
                                                (c, animation, s, child) =>
                                                    FadeTransition(
                                                        opacity: animation,
                                                        child: child),
                                          ),
                                        );
                                      }
                                    : null,
                                icon: Icons.play_arrow_rounded,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
