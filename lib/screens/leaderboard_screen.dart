import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart' as ap;
import '../services/database_service.dart';
import '../theme/app_theme.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});
  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final DatabaseService _db = DatabaseService();
  List<Map<String, dynamic>> _leaders = [];
  bool _loading = true;
  String _myUid = '';

  @override
  void initState() {
    super.initState();
    _myUid = Provider.of<ap.AuthProvider>(context, listen: false).uid;
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getLeaderboard();
    if (mounted) setState(() { _leaders = list; _loading = false; });
  }

  Color _rankColor(int rank) {
    if (rank == 0) return const Color(0xFFFFD700);
    if (rank == 1) return const Color(0xFFE0E0E0);
    if (rank == 2) return const Color(0xFFCD7F32);
    return AppColors.textSecondary;
  }

  String _rankLabel(int rank) {
    if (rank == 0) return '1ST';
    if (rank == 1) return '2ND';
    if (rank == 2) return '3RD';
    return '${rank + 1}TH';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Decorative glow
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.gold.withValues(alpha: 0.07),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // App bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: AppColors.textSecondary, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      Text(
                        'LEADERBOARD',
                        style: GoogleFonts.montserrat(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: AppColors.bg2,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: const Icon(Icons.refresh_rounded,
                              color: AppColors.gold, size: 18),
                        ),
                        onPressed: () {
                          setState(() => _loading = true);
                          _load();
                        },
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderSubtle),

                // Body
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: AppColors.gold))
                      : _leaders.isEmpty
                          ? _emptyState()
                          : _buildContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.bg1,
              border: Border.all(color: AppColors.borderGold),
            ),
            child: const Icon(Icons.emoji_events_rounded,
                color: AppColors.gold, size: 38),
          ),
          const SizedBox(height: 20),
          Text('No Riders Yet',
              style: GoogleFonts.montserrat(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 8),
          Text('Complete rides to appear here!',
              style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      slivers: [
        // ── Podium ───────────────────────────────────────────────
        if (_leaders.length >= 3)
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.bg1,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.borderGold),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded,
                          color: AppColors.gold, size: 18),
                      const SizedBox(width: 8),
                      Text('TOP RIDERS',
                          style: GoogleFonts.montserrat(
                            color: AppColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          )),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _podiumCol(_leaders[1], 1, barHeight: 70)),
                      const SizedBox(width: 12),
                      Expanded(child: _podiumCol(_leaders[0], 0, barHeight: 100)),
                      const SizedBox(width: 12),
                      Expanded(child: _podiumCol(_leaders[2], 2, barHeight: 55)),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1, end: 0),
          ),

        // ── List ─────────────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((ctx, i) {
              final entry = _leaders[i];
              final isMe = entry['userId'] == _myUid;
              final dist = (entry['totalDistanceKm'] as num?)?.toDouble() ?? 0.0;
              final rides = (entry['totalRides'] as int?) ?? 0;
              final rankColor = _rankColor(i);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: isMe
                      ? AppColors.gold.withValues(alpha: 0.06)
                      : AppColors.bg1,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isMe ? AppColors.borderGold : AppColors.borderSubtle,
                    width: isMe ? 1.5 : 1.0,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      // Rank badge
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: rankColor.withValues(alpha: 0.12),
                          border: Border.all(color: rankColor.withValues(alpha: 0.4)),
                        ),
                        child: Center(
                          child: Text(
                            _rankLabel(i),
                            style: GoogleFonts.montserrat(
                              color: rankColor,
                              fontSize: i < 3 ? 10 : 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Name & stats
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  entry['name'] ?? 'Rider',
                                  style: GoogleFonts.inter(
                                    color: isMe
                                        ? AppColors.gold
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: AppColors.gold.withValues(alpha: 0.12),
                                      border: Border.all(
                                          color: AppColors.borderGold, width: 1),
                                    ),
                                    child: Text('YOU',
                                        style: GoogleFonts.montserrat(
                                          color: AppColors.gold,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1,
                                        )),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$rides rides · ${dist.toStringAsFixed(1)} km total',
                              style: GoogleFonts.inter(
                                color: AppColors.textHint,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Distance badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: rankColor.withValues(alpha: 0.08),
                        ),
                        child: Text(
                          '${dist.toStringAsFixed(0)} km',
                          style: GoogleFonts.montserrat(
                            color: rankColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(delay: Duration(milliseconds: 60 * i));
            }, childCount: _leaders.length),
          ),
        ),
      ],
    );
  }

  Widget _podiumCol(Map<String, dynamic> entry, int rank, {required double barHeight}) {
    final dist = (entry['totalDistanceKm'] as num?)?.toDouble() ?? 0.0;
    final color = _rankColor(rank);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
          ),
          child: Center(
            child: Text(
              _rankLabel(rank),
              style: GoogleFonts.montserrat(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry['name'] ?? 'Rider',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          '${dist.toStringAsFixed(1)} km',
          style: GoogleFonts.montserrat(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: barHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.4), color.withValues(alpha: 0.1)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
        ),
      ],
    );
  }
}
