// lib/screens/login.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'signup.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    // Manual validation to avoid form key issues
    if (_emailCtrl.text.trim().isEmpty) {
      showSnackBar(context, 'Please enter your email', isError: true);
      return;
    }
    if (_passwordCtrl.text.isEmpty) {
      showSnackBar(context, 'Please enter your password', isError: true);
      return;
    }
    setState(() => _isLoading = true);

    try {
      final user = await _authService.signIn(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );

      if (user != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MainShell(user: user)),
        );
      } else if (mounted) {
        showSnackBar(context, 'Sign in failed. Please try again.', isError: true);
      }
    } catch (e) {
      if (mounted) showSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),

                // ─── Logo & Branding ───────────────────────────────
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withOpacity(0.4),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ).animate().scale(delay: 100.ms).fadeIn(),
                ),

                const SizedBox(height: 32),

                // ─── Headline ──────────────────────────────────────
                Text(
                  'Welcome back',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Sora',
                  ),
                ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.2),

                const SizedBox(height: 6),

                Text(
                  'Sign in to manage your shared expenses',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                    fontSize: 15,
                    fontFamily: 'Sora',
                  ),
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 48),

                // ─── Form Fields ───────────────────────────────────
                AppTextField(
                  label: 'Email',
                  hint: 'you@example.com',
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icon(Icons.email_outlined,
                      color: AppTheme.textMuted, size: 20),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Email is required';
                    if (!v.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),

                const SizedBox(height: 16),

                AppTextField(
                  label: 'Password',
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  prefixIcon: Icon(Icons.lock_outline,
                      color: AppTheme.textMuted, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Password is required';
                    if (v.length < 6) return 'Minimum 6 characters';
                    return null;
                  },
                ).animate().fadeIn(delay: 450.ms).slideY(begin: 0.2),

                const SizedBox(height: 12),

                // ─── Forgot Password ───────────────────────────────
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showForgotPassword(),
                    child: Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 13,
                        fontFamily: 'Sora',
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 500.ms),

                const SizedBox(height: 32),

                // ─── Login Button ──────────────────────────────────
                GradientButton(
                  text: 'Sign In',
                  onPressed: _login,
                  isLoading: _isLoading,
                  icon: Icons.login_rounded,
                ).animate().fadeIn(delay: 550.ms).slideY(begin: 0.2),

                const SizedBox(height: 32),

                // ─── Sign Up Link ──────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                        fontSize: 14,
                        fontFamily: 'Sora',
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SignupScreen()),
                      ),
                      child: Text(
                        'Sign Up',
                        style: TextStyle(
                          color: AppTheme.primary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora',
                        ),
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 600.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showForgotPassword() {
    final emailCtrl = TextEditingController();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCard : AppTheme.bgCardWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Reset Password',
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Enter your registered email and we\'ll send a password reset link.',
                style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, fontFamily: 'Sora'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Email',
                hint: 'you@example.com',
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icon(Icons.email_outlined,
                    color: AppTheme.textMuted, size: 20),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: isSending
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (email.isEmpty) {
                        showSnackBar(context, 'Please enter your email', isError: true);
                        return;
                      }
                      if (!email.contains('@')) {
                        showSnackBar(context, 'Enter a valid email', isError: true);
                        return;
                      }

                      setDialogState(() => isSending = true);

                      try {
                        await _authService.sendPasswordResetEmail(email);
                        if (mounted) {
                          Navigator.pop(ctx);
                          showSnackBar(
                            context,
                            '✅ Reset link sent to $email — check your inbox!',
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSending = false);
                        if (mounted) {
                          showSnackBar(context, e.toString(), isError: true);
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
              ),
              child: isSending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text('Send Link',
                      style: TextStyle(fontFamily: 'Sora')),
            ),
          ],
        ),
      ),
    );
  }
}