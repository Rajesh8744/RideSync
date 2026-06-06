import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart' as ap;
import '../services/database_service.dart';
import '../theme/app_theme.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});
  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final DatabaseService _db = DatabaseService();
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Provider.of<ap.AuthProvider>(context, listen: false).uid;
    final stats = await _db.getChallengeProgress(uid);
    if (mounted) setState(() { _stats = stats; _loading = false; });
  }

  double _getCurrentValue(Map<String, dynamic> challenge) {
    final type = challenge['type'] as String;
    if (type == 'rides') {
      return (_stats['totalRides'] as num?)?.toDouble() ?? 0;
    } else {
      return (_stats['totalDistanceKm'] as num?)?.toDouble() ?? 0;
    }
  }

  int _completedCount() {
    return DatabaseService.allChallenges.where((c) {
      return _getCurrentValue(c) >= (c['goal'] as int);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final challenges = DatabaseService.allChallenges;

    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Background decorative glow
          Positioned(
            top: -100,
            left: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.warning.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top App Bar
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
                        'CHALLENGES',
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

                if (_loading)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
                  )
                else
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.all(20),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.bg1, AppColors.bg2],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.borderGold),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.05),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                                  ),
                                  child: const Center(
                                    child: Text('🎯', style: TextStyle(fontSize: 32)),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PROGRESS',
                                        style: GoogleFonts.montserrat(
                                          color: AppColors.gold,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 2,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${_completedCount()}/${challenges.length} Complete',
                                        style: GoogleFonts.inter(
                                            color: AppColors.textPrimary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: challenges.isEmpty
                                              ? 0
                                              : _completedCount() / challenges.length,
                                          backgroundColor: AppColors.bg0,
                                          color: AppColors.gold,
                                          minHeight: 8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0),
                        ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) {
                              final c = challenges[i];
                              final current = _getCurrentValue(c);
                              final goal = (c['goal'] as int).toDouble();
                              final percent = (current / goal).clamp(0.0, 1.0);
                              final done = current >= goal;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 16, left: 20, right: 20),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: done ? AppColors.gold.withValues(alpha: 0.06) : AppColors.bg1,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: done ? AppColors.borderGold : AppColors.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: done ? AppColors.gold.withValues(alpha: 0.2) : AppColors.bg2,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Center(
                                        child: Text(
                                          done ? '🏅' : c['emoji'] as String,
                                          style: const TextStyle(fontSize: 24),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  c['title'] as String,
                                                  style: GoogleFonts.inter(
                                                    color: done ? AppColors.gold : AppColors.textPrimary,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                              if (done) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.success.withValues(alpha: 0.15),
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Text(
                                                    'DONE',
                                                    style: GoogleFonts.montserrat(
                                                        color: AppColors.success,
                                                        fontSize: 9,
                                                        fontWeight: FontWeight.w800,
                                                        letterSpacing: 1),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            c['desc'] as String,
                                            style: GoogleFonts.inter(color: AppColors.textHint, fontSize: 13),
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ClipRRect(
                                                  borderRadius: BorderRadius.circular(4),
                                                  child: LinearProgressIndicator(
                                                    value: percent,
                                                    backgroundColor: AppColors.bg0,
                                                    color: done ? AppColors.success : AppColors.gold,
                                                    minHeight: 6,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Text(
                                                c['type'] == 'distance'
                                                    ? '${current.toStringAsFixed(0)}/${goal.toInt()} km'
                                                    : '${current.toInt()}/${goal.toInt()}',
                                                style: GoogleFonts.inter(
                                                    color: done ? AppColors.success : AppColors.textSecondary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(delay: Duration(milliseconds: 100 * i));
                            },
                            childCount: challenges.length,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 40)),
                      ],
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
