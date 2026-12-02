import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/constants.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  bool _isLoading = false;
  bool _keyObscured = true;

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
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).login(
            name: _nameCtrl.text.trim(),
            mobile: _mobileCtrl.text.trim(),
            email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
            activationKey: _keyCtrl.text.trim(),
          );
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
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _langLabel(String code) {
    switch (code) {
<<<<<<< HEAD
      case 'hi': return 'हिंदी';
      case 'mr': return 'मराठी';
      case 'ta': return 'தமிழ்';
      default:   return 'English';
=======
      case 'hi':
        return 'हिंदी';
      case 'mr':
        return 'मराठी';
      case 'ta':
        return 'தமிழ்';
      default:
        return 'English';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(languageProvider);
    final langCode = locale.languageCode;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Stack(
        children: [
          // Curved Sky Blue Executive Backdrop
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 290,
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    top: -40,
                    right: -40,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -30,
                    left: -30,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
<<<<<<< HEAD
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
=======
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Language Selector Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          PopupMenuButton<String>(
                            initialValue: langCode,
                            onSelected: (code) =>
                                ref.read(languageProvider.notifier).setLanguage(code),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'en', child: Text('English')),
                              PopupMenuItem(value: 'hi', child: Text('हिंदी (Hindi)')),
                              PopupMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
                              PopupMenuItem(value: 'ta', child: Text('தமிழ் (Tamil)')),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.language_rounded, size: 15, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text(
                                    _langLabel(langCode),
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Brand Header
                      Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: AppTheme.floatingShadow,
                              ),
                              child: const Icon(
                                Icons.how_to_vote_rounded,
                                size: 32,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'VOTER PRO',
                            style: GoogleFonts.inter(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n?.login_subtitle ?? 'Official Administrative Portal',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Main Login Card
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
<<<<<<< HEAD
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
=======
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.brand100, width: 1),
                          boxShadow: AppTheme.floatingShadow,
                        ),
                        padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppTheme.brand50,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: AppTheme.brand200),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.verified_user_rounded,
                                          size: 13,
                                          color: AppTheme.primaryDark,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'AUTHORIZED ACCESS ONLY',
                                          style: GoogleFonts.inter(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                            color: AppTheme.primaryDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                l10n?.login_welcome ?? 'Welcome Back',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.inkPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 22),
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

                              // Full Name
                              TextFormField(
                                controller: _nameCtrl,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: l10n?.login_fullName ?? 'Full Name',
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: AppTheme.primaryDark,
                                    size: 20,
                                  ),
                                  hintText: l10n?.login_fullNamePlaceholder ?? 'Enter your full name',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                              ),
                              const SizedBox(height: 14),

                              // Mobile
                              TextFormField(
                                controller: _mobileCtrl,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: l10n?.login_mobile ?? 'Mobile Number',
                                  prefixIcon: const Icon(
                                    Icons.phone_outlined,
                                    color: AppTheme.primaryDark,
                                    size: 20,
                                  ),
                                  hintText: l10n?.login_mobilePlaceholder ?? 'Enter mobile number',
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty) ? 'Mobile is required' : null,
                              ),
                              const SizedBox(height: 14),

                              // Email (optional)
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: l10n?.login_email ?? 'Email Address (Optional)',
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: AppTheme.primaryDark,
                                    size: 20,
                                  ),
                                  hintText: l10n?.login_emailPlaceholder ?? 'Enter email (optional)',
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Security Key
                              TextFormField(
                                controller: _keyCtrl,
                                obscureText: _keyObscured,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _isLoading ? null : _submit(),
                                decoration: InputDecoration(
                                  labelText: l10n?.login_activationKey ?? 'Security Key',
                                  prefixIcon: const Icon(
                                    Icons.vpn_key_outlined,
                                    color: AppTheme.primaryDark,
                                    size: 20,
                                  ),
                                  hintText: l10n?.login_activationKeyPlaceholder ?? 'Enter access key',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _keyObscured
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppTheme.inkMuted,
                                      size: 20,
                                    ),
                                    onPressed: () => setState(() => _keyObscured = !_keyObscured),
                                  ),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Security key is required'
                                    : null,
                              ),
                              const SizedBox(height: 24),

                              // Submit button
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _submit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.successColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              l10n?.login_submit ?? 'Authenticate',
                                              style: GoogleFonts.inter(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(Icons.arrow_forward_rounded, size: 18),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
<<<<<<< HEAD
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
=======
                        ),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        '$kAppName v$kAppVersion • Encrypted Session',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
