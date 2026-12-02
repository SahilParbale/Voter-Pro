import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/auth_provider.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _nameCtrl      = TextEditingController();
  final _mobileCtrl    = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _keyCtrl       = TextEditingController();
  bool _isLoading      = false;
  bool _keyObscured    = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).login(
        name: _nameCtrl.text.trim(),
        mobile: _mobileCtrl.text.trim(),
        email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        activationKey: _keyCtrl.text.trim());
      if (mounted) context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        final message = e is InvalidActivationKeyException
            ? l10n.login_invalidKey
            : e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _langLabel(String code) {
    switch (code) {
      case 'hi': return 'हिंदी';
      case 'mr': return 'मराठी';
      case 'ta': return 'தமிழ்';
      default:   return 'English';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(languageProvider);
    final langCode = locale.languageCode;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Sky Blue Header Background with Curve
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.primaryDark,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Top Bar with Language Selector
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      PopupMenuButton<String>(
                        initialValue: langCode,
                        onSelected: (code) =>
                            ref.read(languageProvider.notifier).setLanguage(code),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.language_rounded, size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                              Text(
                                _langLabel(langCode),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                              const Icon(Icons.arrow_drop_down_rounded, size: 18, color: Colors.white),
                            ])),
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'en', child: Text(l10n.language_english)),
                          PopupMenuItem(value: 'hi', child: Text(l10n.language_hindi)),
                          PopupMenuItem(value: 'mr', child: Text(l10n.language_marathi)),
                          PopupMenuItem(value: 'ta', child: Text(l10n.language_tamil)),
                        ]),
                    ],
                  ),
                ),
                
                // Welcome Text
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 20),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                          ]),
                        child: const Icon(Icons.how_to_vote_rounded, size: 36, color: AppTheme.primaryDark)),
                      const SizedBox(height: 16),
                      Text(
                        l10n.appName.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 28, 
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        l10n.login_portalSubtitle,
                        style: GoogleFonts.inter(
                          fontSize: 14, 
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.9))),
                    ],
                  ),
                ),

                // Main login card
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(28),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.login_submit,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 22, 
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87)),
                                const SizedBox(height: 8),
                                Text(
                                  l10n.login_authorizedOnly,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 13, 
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black54)),
                                const SizedBox(height: 32),

                                // Full Name
                                TextFormField(
                                  controller: _nameCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: InputDecoration(
                                    labelText: l10n.login_fullName,
                                    prefixIcon: const Icon(Icons.person_outline_rounded, color: Colors.black45),
                                    hintText: l10n.login_fullNamePlaceholder),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty) ? l10n.login_nameRequired : null),
                                const SizedBox(height: 16),

                                // Mobile
                                TextFormField(
                                  controller: _mobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: InputDecoration(
                                    labelText: l10n.login_mobile,
                                    prefixIcon: const Icon(Icons.phone_outlined, color: Colors.black45),
                                    hintText: l10n.login_mobilePlaceholder),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty) ? l10n.login_mobileRequired : null),
                                const SizedBox(height: 16),

                                // Email (optional)
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: InputDecoration(
                                    labelText: l10n.login_email,
                                    prefixIcon: const Icon(Icons.email_outlined, color: Colors.black45),
                                    hintText: l10n.login_emailPlaceholder)),
                                const SizedBox(height: 16),

                                // Activation Key
                                TextFormField(
                                  controller: _keyCtrl,
                                  obscureText: _keyObscured,
                                  decoration: InputDecoration(
                                    labelText: l10n.login_activationKey,
                                    prefixIcon: const Icon(Icons.vpn_key_outlined, color: Colors.black45),
                                    hintText: l10n.login_activationKeyPlaceholder,
                                    suffixIcon: IconButton(
                                      icon: Icon(_keyObscured
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined, color: Colors.black45),
                                      onPressed: () =>
                                          setState(() => _keyObscured = !_keyObscured))),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty) ? l10n.login_keyRequired : null),
                                const SizedBox(height: 32),

                                // Submit button
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.successColor,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16)
                                      )
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 3,
                                              color: Colors.white))
                                        : Text(
                                            l10n.login_authenticate,
                                            style: GoogleFonts.inter(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5)))),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          l10n.login_copyright(L10nFormat.digits(context, '2026')),
                          style: GoogleFonts.inter(
                            fontSize: 12, 
                            color: Colors.black38, 
                            fontWeight: FontWeight.w500)),
                        const SizedBox(height: 24),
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
