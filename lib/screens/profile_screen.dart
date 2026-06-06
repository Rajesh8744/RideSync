import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/auth_provider.dart' as ap;
import '../theme/app_theme.dart';
import '../main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emergencyNameCtrl = TextEditingController();
  final _emergencyPhoneCtrl = TextEditingController();
  final _bloodTypeCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _bikeRegCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final auth = Provider.of<ap.AuthProvider>(context, listen: false);
    try {
      final snap = await FirebaseDatabase.instance
          .ref('users/${auth.uid}/profile')
          .get();
      if (snap.exists && snap.value != null) {
        final data = Map<dynamic, dynamic>.from(snap.value as Map);
        _emergencyNameCtrl.text = data['emergencyContactName'] ?? '';
        _emergencyPhoneCtrl.text = data['emergencyContactPhone'] ?? '';
        _bloodTypeCtrl.text = data['bloodType'] ?? '';
        _allergiesCtrl.text = data['allergies'] ?? '';
        _bikeRegCtrl.text = data['bikeRegistration'] ?? '';
      }
    } catch (e) {
      debugPrint('[Profile] Load error: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final auth = Provider.of<ap.AuthProvider>(context, listen: false);
    try {
      await FirebaseDatabase.instance.ref('users/${auth.uid}/profile').set({
        'emergencyContactName': _emergencyNameCtrl.text.trim(),
        'emergencyContactPhone': _emergencyPhoneCtrl.text.trim(),
        'bloodType': _bloodTypeCtrl.text.trim(),
        'allergies': _allergiesCtrl.text.trim(),
        'bikeRegistration': _bikeRegCtrl.text.trim(),
        'displayName': auth.displayName,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 18),
              const SizedBox(width: 10),
              Text('Profile saved!',
                  style: GoogleFonts.inter(color: AppColors.textPrimary)),
            ]),
            backgroundColor: AppColors.bg2,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e',
              style: GoogleFonts.inter(color: AppColors.danger)),
          backgroundColor: AppColors.bg2,
        ));
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.bg1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.danger.withValues(alpha: 0.12),
                ),
                child: const Icon(Icons.logout_rounded,
                    color: AppColors.danger, size: 28),
              ),
              const SizedBox(height: 20),
              Text(
                'Sign Out',
                style: GoogleFonts.montserrat(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to sign out of RideSync?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: AppColors.textSecondary, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.borderMedium),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('Cancel',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppGradients.dangerButton,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('Sign Out',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) {
      final auth = Provider.of<ap.AuthProvider>(context, listen: false);
      final nav = Navigator.of(context, rootNavigator: true);
      try {
        await auth.signOut();
      } catch (e) {
        debugPrint('Logout error: $e');
      }
      if (mounted) {
        nav.pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (c, a, s) => const AppRouter(),
            transitionsBuilder: (c, animation, s, child) =>
                FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 600),
          ),
          (route) => false,
        );
      }
    }
  }

  void _showQrCard(BuildContext context) {
    final auth = Provider.of<ap.AuthProvider>(context, listen: false);
    final qrData = jsonEncode({
      'name': auth.displayName,
      'blood': _bloodTypeCtrl.text.trim(),
      'allergies': _allergiesCtrl.text.trim(),
      'emergency': _emergencyPhoneCtrl.text.trim(),
      'bike': _bikeRegCtrl.text.trim(),
    });

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.bg1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: AppColors.danger.withValues(alpha: 0.12),
                    ),
                    child: const Icon(Icons.local_hospital_rounded,
                        color: AppColors.danger, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Emergency Medical Card',
                          style: GoogleFonts.montserrat(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          )),
                      Text('Scan to view rider info',
                          style: GoogleFonts.inter(
                              color: AppColors.textHint, fontSize: 11)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 220,
                ),
              ),
              const SizedBox(height: 20),
              _qrInfoRow('Blood Type', _bloodTypeCtrl.text),
              _qrInfoRow('Allergies', _allergiesCtrl.text),
              _qrInfoRow('Emergency', _emergencyPhoneCtrl.text),
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.borderGold),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text('Close',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _qrInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text('$label: ',
              style: GoogleFonts.inter(
                  color: AppColors.textSecondary, fontSize: 13)),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.inter(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl, {
    TextInputType keyboardType = TextInputType.text,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle:
              GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
          prefixIcon:
              icon != null ? Icon(icon, color: AppColors.textHint, size: 20) : null,
          filled: true,
          fillColor: AppColors.bg2,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
      ),
    );
  }

  Widget _sectionCard({
    required String label,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.bg1,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                label.toUpperCase(),
                style: GoogleFonts.montserrat(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...children,
        ],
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
          // Top glow accent
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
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
                // Custom App Bar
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
                        'MY PROFILE',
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
                            color: AppColors.danger.withValues(alpha: 0.1),
                            border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.2)),
                          ),
                          child: const Icon(Icons.logout_rounded,
                              color: AppColors.danger, size: 18),
                        ),
                        onPressed: _logout,
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderSubtle),

                _loading
                    ? const Expanded(
                        child: Center(
                          child: CircularProgressIndicator(color: AppColors.gold),
                        ),
                      )
                    : Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Profile header ──────────────────────
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [AppColors.bg1, AppColors.bg2],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.borderGold),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: AppColors.gold,
                                              width: 2),
                                        ),
                                        child: CircleAvatar(
                                          radius: 34,
                                          backgroundImage: auth.photoUrl != null
                                              ? NetworkImage(auth.photoUrl!)
                                              : null,
                                          backgroundColor: AppColors.bg2,
                                          child: auth.photoUrl == null
                                              ? const Icon(Icons.person_rounded,
                                                  color: AppColors.gold, size: 32)
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              auth.displayName,
                                              style: GoogleFonts.montserrat(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 18,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              auth.email ?? '',
                                              style: GoogleFonts.inter(
                                                color: AppColors.textSecondary,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                color:
                                                    AppColors.gold.withValues(alpha: 0.1),
                                                border: Border.all(
                                                    color: AppColors.borderGold),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                      Icons.verified_rounded,
                                                      color: AppColors.gold,
                                                      size: 12),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Verified Rider',
                                                    style: GoogleFonts.inter(
                                                      color: AppColors.gold,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ).animate().fadeIn(duration: 500.ms),

                                const SizedBox(height: 20),

                                // ── Emergency contact ───────────────────
                                _sectionCard(
                                  label: 'Emergency Contact',
                                  icon: Icons.emergency_rounded,
                                  color: AppColors.danger,
                                  children: [
                                    _buildField('Contact Name', _emergencyNameCtrl,
                                        icon: Icons.person_outline_rounded),
                                    _buildField(
                                        'Contact Phone', _emergencyPhoneCtrl,
                                        keyboardType: TextInputType.phone,
                                        icon: Icons.phone_outlined),
                                  ],
                                ).animate(delay: 100.ms).slideY(begin: 0.1, end: 0, duration: 400.ms).fadeIn(),

                                // ── Medical info ────────────────────────
                                _sectionCard(
                                  label: 'Medical Info',
                                  icon: Icons.local_hospital_rounded,
                                  color: AppColors.warning,
                                  children: [
                                    _buildField('Blood Type (e.g. O+)',
                                        _bloodTypeCtrl,
                                        icon: Icons.bloodtype_outlined),
                                    _buildField(
                                        'Allergies (or "None")', _allergiesCtrl,
                                        icon: Icons.warning_amber_rounded),
                                  ],
                                ).animate(delay: 180.ms).slideY(begin: 0.1, end: 0, duration: 400.ms).fadeIn(),

                                // ── Bike info ───────────────────────────
                                _sectionCard(
                                  label: 'Bike Info',
                                  icon: Icons.motorcycle_rounded,
                                  color: AppColors.indigo,
                                  children: [
                                    _buildField('Registration No.', _bikeRegCtrl,
                                        icon: Icons.confirmation_number_outlined),
                                  ],
                                ).animate(delay: 250.ms).slideY(begin: 0.1, end: 0, duration: 400.ms).fadeIn(),

                                const SizedBox(height: 8),

                                // ── Action buttons ──────────────────────
                                GoldButton(
                                  label: 'SAVE PROFILE',
                                  onPressed: _saving ? null : _saveProfile,
                                  isLoading: _saving,
                                  icon: Icons.save_rounded,
                                ),

                                const SizedBox(height: 12),

                                SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.danger,
                                      side: BorderSide(
                                          color: AppColors.danger.withValues(alpha: 0.5),
                                          width: 1.5),
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14)),
                                    ),
                                    onPressed: () => _showQrCard(context),
                                    icon: const Icon(Icons.qr_code_rounded, size: 20),
                                    label: Text('EMERGENCY CARD',
                                        style: GoogleFonts.montserrat(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          letterSpacing: 1.5,
                                        )),
                                  ),
                                ),

                                const SizedBox(height: 40),
                              ],
                            ),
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

  @override
  void dispose() {
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _bloodTypeCtrl.dispose();
    _allergiesCtrl.dispose();
    _bikeRegCtrl.dispose();
    super.dispose();
  }
}
