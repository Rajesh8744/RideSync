import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/database_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class RouteDiscoveryScreen extends StatefulWidget {
  const RouteDiscoveryScreen({super.key});
  @override
  State<RouteDiscoveryScreen> createState() => _RouteDiscoveryScreenState();
}

class _RouteDiscoveryScreenState extends State<RouteDiscoveryScreen> {
  final DatabaseService _db = DatabaseService();
  List<Map<String, dynamic>> _routes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final routes = await _db.getRoutes();
    if (mounted) setState(() { _routes = routes; _loading = false; });
  }

  void _openInMaps(Map<String, dynamic> route) async {
    final startLat = route['startLat'] ?? 0.0;
    final startLng = route['startLng'] ?? 0.0;
    final endLat = route['endLat'] ?? 0.0;
    final endLng = route['endLng'] ?? 0.0;
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$startLat,$startLng'
      '&destination=$endLat,$endLng'
      '&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Background glow
          Positioned(
            top: -100,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.indigo.withValues(alpha: 0.08),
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
                        'ROUTE DISCOVERY',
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
                      child: Center(
                          child: CircularProgressIndicator(color: AppColors.gold)))
                else if (_routes.isEmpty)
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
                            child: const Icon(Icons.explore_rounded,
                                color: AppColors.gold, size: 36),
                          ),
                          const SizedBox(height: 20),
                          Text('No Routes Found',
                              style: GoogleFonts.montserrat(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 8),
                          Text('Routes appear here after a convoy finishes',
                              style: GoogleFonts.inter(
                                  color: AppColors.textSecondary, fontSize: 14)),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _routes.length,
                      itemBuilder: (ctx, i) {
                        final route = _routes[i];
                        final dist = (route['distanceKm'] as num?)?.toDouble() ?? 0.0;
                        final riders = (route['riderCount'] as int?) ?? 1;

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
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.indigo.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.indigo.withValues(alpha: 0.3)),
                                      ),
                                      child: const Icon(Icons.turn_right_rounded, color: AppColors.indigoLight, size: 24),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            route['destinationName'] ?? 'Unknown Destination',
                                            style: GoogleFonts.montserrat(
                                              color: AppColors.textPrimary,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'By ${route['groupName'] ?? 'Convoy'}',
                                            style: GoogleFonts.inter(
                                                color: AppColors.textHint, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    _statChip('${dist.toStringAsFixed(1)} KM', Icons.route_rounded, AppColors.gold),
                                    const SizedBox(width: 10),
                                    _statChip('$riders RIDERS', Icons.group_rounded, AppColors.success),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.textPrimary,
                                      side: const BorderSide(color: AppColors.borderMedium),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: () => _openInMaps(route),
                                    icon: const Icon(Icons.map_rounded, size: 18),
                                    label: Text('OPEN IN MAPS',
                                        style: GoogleFonts.montserrat(
                                            fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: Duration(milliseconds: 100 * i)).slideY(begin: 0.1, end: 0);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String text, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(text, style: GoogleFonts.montserrat(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
