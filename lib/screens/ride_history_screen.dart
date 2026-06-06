import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/auth_provider.dart' as ap;
import '../services/database_service.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});
  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  final DatabaseService _db = DatabaseService();
  List<Map<String, dynamic>> _rides = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Provider.of<ap.AuthProvider>(context, listen: false).uid;
    final rides = await _db.getRideHistory(uid);
    if (mounted) setState(() { _rides = rides; _loading = false; });
  }

  String _formatDuration(int ms) {
    final d = Duration(milliseconds: ms);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  String _formatDate(int timestamp) {
    return DateFormat('dd MMM yyyy, h:mm a').format(
      DateTime.fromMillisecondsSinceEpoch(timestamp),
    );
  }

  double _totalDistance() =>
      _rides.fold(0.0, (sum, r) => sum + ((r['distanceKm'] as num?)?.toDouble() ?? 0.0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Background glow
          Positioned(
            top: -100,
            right: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.success.withValues(alpha: 0.06),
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
                        'RIDE HISTORY',
                        style: GoogleFonts.montserrat(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48), // balance spacing
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderSubtle),

                if (_loading)
                  const Expanded(
                      child: Center(
                          child: CircularProgressIndicator(color: AppColors.gold)))
                else if (_rides.isEmpty)
                  Expanded(
                    child: Center(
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
                            child: const Icon(Icons.history_rounded,
                                color: AppColors.gold, size: 36),
                          ),
                          const SizedBox(height: 20),
                          Text('No Rides Yet',
                              style: GoogleFonts.montserrat(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 8),
                          Text('Join a convoy and start riding!',
                              style: GoogleFonts.inter(
                                  color: AppColors.textSecondary, fontSize: 14)),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                _statBox('TOTAL RIDES', '${_rides.length}', Icons.motorcycle_rounded, AppColors.gold),
                                const SizedBox(width: 14),
                                _statBox('DISTANCE', '${_totalDistance().toStringAsFixed(1)} KM', Icons.route_rounded, AppColors.success),
                              ],
                            ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.1, end: 0),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) {
                                final ride = _rides[i];
                                final dist = (ride['distanceKm'] as num?)?.toDouble() ?? 0.0;
                                final dur = (ride['durationMs'] as int?) ?? 0;
                                final members = (ride['memberCount'] as int?) ?? 1;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: AppColors.bg1,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.borderSubtle),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: AppColors.gold.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Icon(Icons.motorcycle_rounded, color: AppColors.gold, size: 20),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    ride['groupName'] ?? 'Convoy',
                                                    style: GoogleFonts.montserrat(
                                                        color: AppColors.textPrimary,
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w700),
                                                  ),
                                                  Text(
                                                    _formatDate(ride['startTime'] as int? ?? 0),
                                                    style: GoogleFonts.inter(
                                                        color: AppColors.textSecondary, fontSize: 12),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            _rideChip('${dist.toStringAsFixed(1)} km', Icons.route_rounded),
                                            const SizedBox(width: 8),
                                            _rideChip(_formatDuration(dur), Icons.timer_outlined),
                                            const SizedBox(width: 8),
                                            _rideChip('$members riders', Icons.group_rounded),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ).animate().fadeIn(delay: Duration(milliseconds: 100 * i));
                              },
                              childCount: _rides.length,
                            ),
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

  Widget _statBox(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.bg1,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 14),
            Text(value,
                style: GoogleFonts.montserrat(
                    color: color, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.inter(color: AppColors.textHint, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _rideChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 14),
          const SizedBox(width: 6),
          Text(text, style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
