import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/group_provider.dart';
import '../providers/auth_provider.dart' as ap;
import '../theme/app_theme.dart';
import 'staging_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _joinController = TextEditingController();
  final TextEditingController _createController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  int _activeTab = 0; // 0 = Create, 1 = Join

  void _createGroup() async {
    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (_createController.text.isEmpty) return;
    bool success = await gp.createGroup(_createController.text,
        destination: _destinationController.text);
    if (!mounted) return;
    if (success) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => StagingScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to create group.',
            style: GoogleFonts.inter(color: AppColors.textPrimary)),
        backgroundColor: AppColors.bg2,
      ));
    }
  }

  void _joinGroup() async {
    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (_joinController.text.isEmpty) return;
    bool success = await gp.joinGroup(_joinController.text.toUpperCase());
    if (!mounted) return;
    if (success) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => StagingScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 18),
          const SizedBox(width: 8),
          Text('Invalid Group ID.', style: GoogleFonts.inter(color: AppColors.textPrimary)),
        ]),
        backgroundColor: AppColors.bg2,
      ));
    }
  }

  Widget _buildInput(TextEditingController controller, String hint, {IconData? prefixIcon}) {
    return TextField(
      controller: controller,
      style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: AppColors.textHint, fontSize: 15),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppColors.textSecondary, size: 20)
            : null,
        filled: true,
        fillColor: AppColors.bg2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderMedium),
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
    );
  }

  Widget _featureTile({
    required IconData icon,
    required String label,
    required String sublabel,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    final color = accentColor ?? AppColors.gold;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bg1,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(label,
                style: GoogleFonts.inter(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(sublabel,
                style: GoogleFonts.inter(
                    color: AppColors.textHint, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<ap.AuthProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: AppColors.bg0,
      body: Stack(
        children: [
          // Decorative top accent
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [AppColors.gold.withValues(alpha: 0.06), Colors.transparent],
                ),
              ),
            ),
          ),

          SafeArea(
            child: CustomScrollView(
              slivers: [
                // ── Top bar ──────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Row(
                      children: [
                        // Logo mark
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderGold),
                            gradient: LinearGradient(
                              colors: [AppColors.gold.withValues(alpha: 0.12), Colors.transparent],
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.route, color: AppColors.gold, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                'RIDESYNC',
                                style: GoogleFonts.montserrat(
                                  color: AppColors.gold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ProfileScreen())),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.borderGold, width: 1.5),
                            ),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundImage: auth.photoUrl != null
                                  ? NetworkImage(auth.photoUrl!)
                                  : null,
                              backgroundColor: AppColors.bg2,
                              child: auth.photoUrl == null
                                  ? const Icon(Icons.person, color: AppColors.gold, size: 20)
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Hero greeting ─────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back,',
                          style: GoogleFonts.inter(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ).animate().fadeIn(duration: 500.ms),
                        const SizedBox(height: 4),
                        Text(
                          auth.displayName.split(' ').first,
                          style: GoogleFonts.montserrat(
                            color: AppColors.textPrimary,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        )
                            .animate()
                            .slideY(begin: 0.2, end: 0, duration: 600.ms, curve: Curves.easeOut)
                            .fadeIn(),
                        const SizedBox(height: 8),
                        Text(
                          'Ready to sync your convoy?',
                          style: GoogleFonts.inter(
                            color: AppColors.textHint,
                            fontSize: 13,
                          ),
                        ).animate(delay: 150.ms).fadeIn(),
                      ],
                    ),
                  ),
                ),

                // ── Tab toggle ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.bg1,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          _tabButton('Create Convoy', 0),
                          _tabButton('Join Convoy', 1),
                        ],
                      ),
                    ).animate(delay: 200.ms).slideY(begin: 0.15, end: 0, duration: 500.ms).fadeIn(),
                  ),
                ),

                // ── Form card ─────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _activeTab == 0
                          ? _createCard()
                          : _joinCard(),
                    ),
                  ),
                ),

                // ── Quick actions ─────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'QUICK ACCESS',
                              style: GoogleFonts.montserrat(
                                color: AppColors.textHint,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 1.55,
                          children: [
                            _featureTile(
                              icon: Icons.emoji_events_rounded,
                              label: 'Leaderboard',
                              sublabel: 'Top riders',
                              onTap: () => Navigator.pushNamed(context, '/leaderboard'),
                              accentColor: AppColors.gold,
                            ),
                            _featureTile(
                              icon: Icons.explore_rounded,
                              label: 'Routes',
                              sublabel: 'Discover roads',
                              onTap: () => Navigator.pushNamed(context, '/route-discovery'),
                              accentColor: AppColors.indigo,
                            ),
                            _featureTile(
                              icon: Icons.history_rounded,
                              label: 'Ride History',
                              sublabel: 'Past convoys',
                              onTap: () => Navigator.pushNamed(context, '/ride-history'),
                              accentColor: AppColors.success,
                            ),
                            _featureTile(
                              icon: Icons.military_tech_rounded,
                              label: 'Challenges',
                              sublabel: 'Earn badges',
                              onTap: () => Navigator.pushNamed(context, '/challenges'),
                              accentColor: AppColors.warning,
                            ),
                          ],
                        ),
                      ],
                    ).animate(delay: 400.ms).fadeIn(),
                  ),
                ),

                // ── Recent convoys ────────────────────────────────
                Consumer<GroupProvider>(
                  builder: (context, gp, _) {
                    if (gp.recentGroups.isEmpty) return const SliverToBoxAdapter(child: SizedBox());
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RECENT CONVOYS',
                              style: GoogleFonts.montserrat(
                                color: AppColors.textHint,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 90,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: gp.recentGroups.length,
                                itemBuilder: (context, index) {
                                  final group = gp.recentGroups[index];
                                  return GestureDetector(
                                    onTap: () async {
                                      final navigator = Navigator.of(context);
                                      final messenger = ScaffoldMessenger.of(context);
                                      bool success = await gp.joinGroup(group['id']!);
                                      if (mounted && success) {
                                        navigator.push(MaterialPageRoute(
                                            builder: (_) => StagingScreen()));
                                      } else if (mounted) {
                                        messenger.showSnackBar(
                                          const SnackBar(content: Text('Failed to join.')),
                                        );
                                      }
                                    },
                                    child: Container(
                                      width: 170,
                                      margin: const EdgeInsets.only(right: 12),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: AppColors.bg1,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: AppColors.borderGold),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.route, color: AppColors.gold, size: 14),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  group['name']!,
                                                  style: GoogleFonts.inter(
                                                    color: AppColors.textPrimary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            'CODE: ${group['id']}',
                                            style: GoogleFonts.montserrat(
                                              color: AppColors.gold,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ).animate().fadeIn(delay: 600.ms),
                      ),
                    );
                  },
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 48)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            gradient: isActive ? AppGradients.goldButton : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                color: isActive ? AppColors.bg0 : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _createCard() {
    return GlassCard(
      key: const ValueKey('create'),
      goldBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.gold.withValues(alpha: 0.12),
                ),
                child: const Icon(Icons.add_road_rounded, color: AppColors.gold, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Start New Convoy',
                      style: GoogleFonts.montserrat(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  Text('You\'ll get a sharable access code',
                      style: GoogleFonts.inter(
                          color: AppColors.textHint, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildInput(_createController, 'Convoy Name', prefixIcon: Icons.group_rounded),
          const SizedBox(height: 12),
          _buildInput(_destinationController, 'Destination (optional)',
              prefixIcon: Icons.location_on_rounded),
          const SizedBox(height: 20),
          GoldButton(
            label: 'CREATE & STAGE',
            onPressed: _createGroup,
            icon: Icons.rocket_launch_rounded,
          ),
        ],
      ),
    );
  }

  Widget _joinCard() {
    return GlassCard(
      key: const ValueKey('join'),
      borderColor: AppColors.indigo.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.indigo.withValues(alpha: 0.12),
                ),
                child: const Icon(Icons.link_rounded, color: AppColors.indigoLight, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Join Existing Convoy',
                      style: GoogleFonts.montserrat(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  Text('Enter the 6-letter access code',
                      style: GoogleFonts.inter(
                          color: AppColors.textHint, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _joinController,
            style: GoogleFonts.montserrat(
              color: AppColors.gold,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 6,
            ),
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'XXXXXX',
              hintStyle: GoogleFonts.montserrat(
                color: AppColors.textHint,
                fontSize: 22,
                letterSpacing: 6,
              ),
              filled: true,
              fillColor: AppColors.bg2,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borderMedium),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borderMedium),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.indigoLight, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.indigo, Color(0xFF3A50C8)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.indigo.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _joinGroup,
                icon: const Icon(Icons.login_rounded, size: 20),
                label: Text('JOIN CONVOY',
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 1.5,
                    )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _joinController.dispose();
    _createController.dispose();
    _destinationController.dispose();
    super.dispose();
  }
}
