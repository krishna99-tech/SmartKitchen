import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<KitchenStore>();
    final info = store.auth.userInfo();
    final currentName = store.userName.isEmpty ? (info['name'] ?? '') : store.userName;
    final currentEmail = store.userEmail.isEmpty ? (info['email'] ?? '') : store.userEmail;
    
    _nameController = TextEditingController(text: currentName);
    _emailController = TextEditingController(text: currentEmail);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() {
      _isSaving = true;
    });
    
    // Simulate API delay
    await Future.delayed(const Duration(seconds: 1));
    
    if (mounted) {
      final store = context.read<KitchenStore>();
      store.userName = _nameController.text;
      // Normally we would also save this via the /kitchenos/v1/user/profile endpoint
      // and update Cognito attributes.
      
      setState(() {
        _isSaving = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Personal Information updated', style: GoogleFonts.workSans()),
          backgroundColor: kFigmaSage,
        )
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? kFigmaWhite : kFigmaCharcoal),
        title: Text(
          'Personal Information',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Manage your basic account details.',
                style: GoogleFonts.workSans(
                  fontSize: 16,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                ),
              ).animate().fade().slideY(begin: 0.1),
              
              const SizedBox(height: 32),
              
              // Name Field
              Text(
                'Full Name',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ).animate().fade(delay: 100.ms).slideX(begin: 0.05),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                style: GoogleFonts.workSans(
                  fontSize: 16,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? kFigmaCharcoal : kFigmaWhite,
                  prefixIcon: Icon(Icons.person_outline_rounded, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: kFigmaTerracotta, width: 2),
                  ),
                ),
              ).animate().fade(delay: 150.ms).slideX(begin: 0.05),
              
              const SizedBox(height: 24),
              
              // Email Field
              Text(
                'Email Address',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ).animate().fade(delay: 200.ms).slideX(begin: 0.05),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                readOnly: true, // Email usually requires verification to change
                style: GoogleFonts.workSans(
                  fontSize: 16,
                  color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.5),
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? kFigmaCharcoal.withValues(alpha: 0.5) : kFigmaWhite.withValues(alpha: 0.5),
                  prefixIcon: Icon(Icons.email_outlined, color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.5)),
                  helperText: 'Email address cannot be changed currently.',
                  helperStyle: GoogleFonts.workSans(color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
                  ),
                ),
              ).animate().fade(delay: 250.ms).slideX(begin: 0.05),
              const SizedBox(height: 32),
              
              Text(
                'Security Settings',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ).animate().fade(delay: 300.ms).slideX(begin: 0.05),
              const SizedBox(height: 16),
              
              _buildSecurityItem(
                context: context,
                icon: Icons.password_rounded,
                title: 'Change Password',
                subtitle: 'Update your account password',
                isDark: isDark,
                delayMs: 350,
              ),
              const SizedBox(height: 12),
              _buildSecurityItem(
                context: context,
                icon: Icons.security_rounded,
                title: 'Two-Factor Auth (2FA)',
                subtitle: 'Add an extra layer of security',
                isDark: isDark,
                delayMs: 400,
              ),
              const SizedBox(height: 12),
              _buildSecurityItem(
                context: context,
                icon: Icons.devices_rounded,
                title: 'Active Sessions',
                subtitle: 'Manage devices logged into your account',
                isDark: isDark,
                delayMs: 450,
              ),
              
              const SizedBox(height: 48),
              // Save Button
              GestureDetector(
                onTap: _isSaving ? null : _saveProfile,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: _isSaving ? (isDark ? kFigmaCharcoal : kFigmaCream2) : kFigmaTerracotta,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: _isSaving ? null : [
                      BoxShadow(
                        color: kFigmaTerracotta.withValues(alpha: 0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isSaving 
                      ? const SizedBox(
                          width: 24, 
                          height: 24, 
                          child: CircularProgressIndicator(color: kFigmaWhite, strokeWidth: 3)
                        )
                      : Text(
                          'Save Changes',
                          style: GoogleFonts.workSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: kFigmaWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                  ),
                ),
              ).animate().fade(delay: 350.ms).slideY(begin: 0.1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required int delayMs,
  }) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title is coming soon...')),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kFigmaSage.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: kFigmaSage, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.fraunces(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: kFigmaGold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'SOON',
                          style: GoogleFonts.workSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: kFigmaGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
          ],
        ),
      ).animate().fade(delay: delayMs.ms).slideX(begin: 0.05),
    );
  }
}
