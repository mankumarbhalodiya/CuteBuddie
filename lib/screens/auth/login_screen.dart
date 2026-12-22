import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../repositories/assessment_repository.dart';
import '../../services/api_service.dart';
import '../../services/course_tracking_service.dart';
import '../../services/local_session_service.dart';
import '../../services/quiz_report_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/google_logo.dart';
import '../main_nav_container.dart';
import 'onboarding_preferences_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _oauthChannel = MethodChannel('com.cutebuddie.app/oauth');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  bool _showWakeUpHint = false;
  bool _awaitingOAuthCallback = false;
  String? _pendingOAuthNonce;
  Timer? _wakeUpTimer;

  void _setLoadingState(bool loading) {
    _wakeUpTimer?.cancel();
    _wakeUpTimer = null;
    if (!mounted) return;
    setState(() {
      _isLoading = loading;
      _showWakeUpHint = false;
    });
    if (loading) {
      _wakeUpTimer = Timer(const Duration(seconds: 3), () {
        if (mounted && _isLoading) {
          setState(() => _showWakeUpHint = true);
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Silently pre-wake Render free tier while user types
    ApiService.instance.checkHealth();
    _oauthChannel.setMethodCallHandler((call) async {
      if (call.method == 'onOAuthCallback' && call.arguments is String) {
        await _handleOAuthCallbackUrl(call.arguments as String);
      }
    });
    if (!kIsWeb) {
      _oauthChannel.invokeMethod<String>('getInitialCallbackUrl').then((url) {
        if (url != null && url.isNotEmpty) {
          _handleOAuthCallbackUrl(url);
        }
      }).catchError((_) {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingOAuthCallback) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted && _awaitingOAuthCallback) {
          _awaitingOAuthCallback = false;
          _setLoadingState(false);
        }
      });
    }
  }

  @override
  void dispose() {
    _wakeUpTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _oauthChannel.setMethodCallHandler(null);
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _completeAuthSuccess(
    Map<String, dynamic> res, {
    required String fallbackEmail,
    required String fallbackName,
    required String message,
  }) async {
    final user = res['user'] as Map<String, dynamic>;
    final userId = (user['id'] as num).toInt();
    final resolvedName = (user['username'] as String?) ?? fallbackName;
    final resolvedEmail = (user['email'] as String?) ?? fallbackEmail;

    await LocalSessionService.instance.saveUserSession(
      userId: userId,
      username: resolvedName,
      email: resolvedEmail,
      authToken: res['token'] as String?,
    );

    await Future.wait([
      SettingsService.instance.loadLocalCache(),
      CourseTrackingService.instance.initFromLocal(userId),
      AssessmentRepository.instance.initFromLocal(userId),
      QuizReportService.instance.initFromLocal(userId),
    ]);

    SettingsService.instance.applyAuthenticatedUser(
      username: resolvedName,
      email: resolvedEmail,
      remoteAvatarUrl: user['avatarUrl'] as String?,
    );

    // Sync from backend; wait up to 2.5s so warm responses populate immediately without blocking cold starts
    final syncFuture = Future.wait([
      SettingsService.instance.syncFromBackend(userId),
      CourseTrackingService.instance.syncFromBackend(userId),
      AssessmentRepository.instance.syncFromBackend(userId),
      QuizReportService.instance.syncFromBackend(userId),
    ]).then((_) {
      SettingsService.instance.recalculateLearningLevel();
    }).catchError((_) {});

    await Future.any([
      syncFuture,
      Future.delayed(const Duration(milliseconds: 2500)),
    ]);

    if (!mounted) return;
    _setLoadingState(false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.matchaBrew,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    final isNewUser = res['isNewUser'] == true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => isNewUser
            ? OnboardingPreferencesScreen(
                userId: userId,
                displayName: resolvedName,
              )
            : const MainNavContainer(),
      ),
    );
  }

  void _showAuthError(String errorMsg) {
    if (!mounted) return;
    _setLoadingState(false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(errorMsg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _submitForm() async {
    if (_formKey.currentState?.validate() ?? false) {
      _setLoadingState(true);

      final email = _isSignUp
          ? _emailController.text.trim()
          : _usernameController.text.trim();
      final password = _passwordController.text;
      final username = _usernameController.text.trim().isNotEmpty
          ? _usernameController.text.trim()
          : (email.contains('@') ? email.split('@')[0] : 'Learner');

      final res = _isSignUp
          ? await ApiService.instance.register(
              username: username,
              email: email,
              password: password,
            )
          : await ApiService.instance.login(
              email: email,
              password: password,
            );

      if (!mounted) return;

      if (res['success'] == true) {
        await _completeAuthSuccess(
          res,
          fallbackEmail: email,
          fallbackName: username,
          message: _isSignUp ? 'Account created successfully!' : 'Welcome back!',
        );
      } else {
        _showAuthError((res['error'] as String?) ?? 'Authentication failed');
      }
    }
  }

  Future<void> _handleOAuthCallbackUrl(String callbackResult) async {
    final uri = Uri.parse(callbackResult);
    final callbackNonce = uri.queryParameters['nonce'];
    if (_pendingOAuthNonce == null ||
        callbackNonce == null ||
        callbackNonce != _pendingOAuthNonce) {
      return;
    }
    _pendingOAuthNonce = null;
    _awaitingOAuthCallback = false;
    final oauthError = uri.queryParameters['error'];
    if (oauthError != null) {
      if (oauthError == 'cancelled' || oauthError == 'access_denied') {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      _showAuthError('Google sign-in failed: $oauthError');
      return;
    }

    final token = uri.queryParameters['token'];
    final userId = int.tryParse(uri.queryParameters['userId'] ?? '');
    final email = uri.queryParameters['email'] ?? '';
    final username = uri.queryParameters['username'] ?? '';
    final avatarUrl = uri.queryParameters['avatarUrl'] ?? '';
    final isNewUser = uri.queryParameters['isNewUser'] == '1';

    if (token == null || token.isEmpty || userId == null) {
      _showAuthError('Google sign-in did not return a valid session');
      return;
    }

    if (mounted) _setLoadingState(true);
    ApiService.instance.setCurrentUserId(userId);
    ApiService.instance.setAuthToken(token);
    await _completeAuthSuccess(
      {
        'success': true,
        'isNewUser': isNewUser,
        'token': token,
        'user': {
          'id': userId,
          'username': username,
          'email': email,
          'avatarUrl': avatarUrl,
        },
      },
      fallbackEmail: email,
      fallbackName: username.isNotEmpty ? username : 'Learner',
      message: 'Signed in with Google',
    );
  }

  void _handleSocialAuth(String provider) async {
    _setLoadingState(true);
    try {
      if (provider == 'Google') {
        if (!kIsWeb) {
          final rng = Random.secure();
          final nonce = List.generate(
            16,
            (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
          _pendingOAuthNonce = nonce;
          final authUrl =
              '${ApiService.instance.baseUrl}/auth/google/start?redirect=${Uri.encodeComponent('cutebuddie://auth')}&nonce=${Uri.encodeComponent(nonce)}';
          _awaitingOAuthCallback = true;
          await _oauthChannel.invokeMethod('openOAuthUrl', {'url': authUrl});
          return;
        }

        // Web fallback using GoogleSignIn
        final googleSignIn = GoogleSignIn(
          clientId:
              '891467144805-vth4nkvol73mj1mts9bgv2563ojqu0hu.apps.googleusercontent.com',
          scopes: ['email', 'profile'],
        );
        try {
          await googleSignIn.signOut();
        } catch (_) {}
        final account = await googleSignIn.signIn();
        if (account == null) {
          if (mounted) setState(() => _isLoading = false);
          return;
        }
        if (!mounted) return;
        setState(() => _isLoading = false);

        final confirmed = await _showGoogleConfirmDialog(account);
        if (confirmed != true) {
          try {
            await googleSignIn.signOut();
          } catch (_) {}
          return;
        }
        if (!mounted) return;
        setState(() => _isLoading = true);

        final auth = await account.authentication;
        final res = await ApiService.instance.loginWithGoogle(
          idToken: auth.idToken,
          accessToken: auth.accessToken,
        );
        if (res['success'] == true) {
          await _completeAuthSuccess(
            res,
            fallbackEmail: account.email,
            fallbackName: account.displayName ?? account.email.split('@')[0],
            message: 'Signed in with Google',
          );
        } else {
          _showAuthError((res['error'] as String?) ?? 'Google sign-in failed');
        }
      }
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      _showAuthError('$provider sign-in error: ${e.message ?? e.code}');
    } catch (e) {
      _showAuthError('$provider sign-in error: $e');
    }
  }

  Future<bool?> _showGoogleConfirmDialog(GoogleSignInAccount account) {
    final displayName =
        (account.displayName?.trim().isNotEmpty ?? false)
            ? account.displayName!.trim()
            : account.email.split('@')[0];

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        backgroundColor: AppTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const GoogleLogo(size: 18),
                    const SizedBox(width: 8),
                    const Text(
                      'Sign in with Google',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: AppTheme.borderLight),
                Row(
                  children: [
                    const AppLogo(size: 36, showText: false),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Sign in to CuteBuddie',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: AppTheme.matchaBrew.withValues(alpha: 0.15),
                        backgroundImage: (account.photoUrl != null && account.photoUrl!.isNotEmpty)
                            ? NetworkImage(account.photoUrl!)
                            : null,
                        child: (account.photoUrl == null || account.photoUrl!.isEmpty)
                            ? Text(
                                displayName[0].toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.matchaBrew,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          account.email,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  "You'll share this info about you",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded, size: 20, color: AppTheme.textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            'Name and profile picture',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.email_outlined, size: 20, color: AppTheme.textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.email,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            'Email address',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: AppTheme.borderLight),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () => Navigator.of(dialogCtx).pop(false),
                        child: const Text('Cancel', style: TextStyle(color: AppTheme.textPrimary)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.matchaBrew,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        ),
                        onPressed: () => Navigator.of(dialogCtx).pop(true),
                        child: const Text('Continue', style: TextStyle(color: AppTheme.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showForgotPasswordDialog() {
    final resetController = TextEditingController(
      text: _isSignUp ? _emailController.text : _usernameController.text,
    );
    final dialogKey = GlobalKey<FormState>();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.lock_reset_rounded, color: AppTheme.matchaBrew, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'Reset Password',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Form(
                key: dialogKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter your registered email address (including Google sign-up emails). We will send a Change Password link valid for 15 minutes.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: resetController,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !isSending,
                      decoration: const InputDecoration(
                        hintText: 'Enter your email address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        if (value == null || !value.trim().contains('@')) {
                          return 'Please enter a valid email address';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSending ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.matchaBrew,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: isSending
                      ? null
                      : () async {
                          if (!(dialogKey.currentState?.validate() ?? false)) return;
                          setDialogState(() => isSending = true);
                          final res = await ApiService.instance.forgotPassword(
                            resetController.text.trim(),
                          );
                          if (!dialogContext.mounted || !mounted) return;
                          Navigator.of(dialogContext).pop();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res['success'] == true
                                    ? (res['message'] as String?) ??
                                        'Reset link sent! Valid for 15 minutes.'
                                    : (res['error'] as String?) ?? 'Could not send reset email',
                              ),
                              backgroundColor: res['success'] == true
                                  ? AppTheme.matchaBrew
                                  : Colors.redAccent,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          );
                        },
                  child: isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.white,
                          ),
                        )
                      : const Text('Send Reset Link', style: TextStyle(color: AppTheme.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo & Header
                  const AppLogo(size: 38),
                  const SizedBox(height: 12),
                  Text(
                    _isSignUp ? 'Create an Account' : 'Welcome Back',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isSignUp
                        ? 'Join Evidence-Based Skill Roadmap Platform'
                        : 'Sign in to access your customized learning roadmaps',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Main Auth Form Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderLight, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.matchaBrew.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Username / Email Field
                          Text(
                            _isSignUp ? 'Username' : 'Username or Email',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: _isSignUp ? 'e.g. alex_dev' : 'Enter username or email',
                              prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your ${_isSignUp ? 'username' : 'username or email'}';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // Email Field (If Sign Up)
                          if (_isSignUp) ...[
                            const Text(
                              'Email Address',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              style: const TextStyle(fontSize: 14),
                              decoration: const InputDecoration(
                                hintText: 'alex@example.com',
                                prefixIcon: Icon(Icons.email_outlined, size: 20),
                                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter your email';
                                }
                                if (!value.contains('@') || !value.contains('.')) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Password Field
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              if (!_isSignUp)
                                GestureDetector(
                                  onTap: _showForgotPasswordDialog,
                                  child: const Text(
                                    'Forgot Password?',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.matchaBrew,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
                            onFieldSubmitted: _isSignUp ? null : (_) => _submitForm(),
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                ),
                                onPressed: () {
                                  setState(() => _obscurePassword = !_obscurePassword);
                                },
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }
                              if (_isSignUp && value.length < 8) {
                                return 'Password must be at least 8 characters';
                              }
                              return null;
                            },
                          ),

                          // Confirm Password (If Sign Up)
                          if (_isSignUp) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Confirm Password',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submitForm(),
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                prefixIcon: const Icon(Icons.lock_clock_outlined),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                                  },
                                ),
                              ),
                              validator: (value) {
                                if (value != _passwordController.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 24),

                          // Action Button
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.matchaBrew,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: AppTheme.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      _isSignUp ? 'Sign Up' : 'Sign In',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.white,
                                      ),
                                    ),
                            ),
                          ),
                          if (_isLoading && _showWakeUpHint) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Waking up cloud server, please wait (up to 45s)...',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Divider
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppTheme.borderLight)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          _isSignUp ? 'OR SIGN UP WITH' : 'OR SIGN IN WITH',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppTheme.borderLight)),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Google Sign-In Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : () => _handleSocialAuth('Google'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.borderLight, width: 1.2),
                        backgroundColor: AppTheme.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const GoogleLogo(size: 20),
                      label: const Text(
                        'Continue with Google',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Toggle Login / Sign Up mode
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isSignUp ? 'Already have an account?' : "Don't have an account?",
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isSignUp = !_isSignUp;
                            _formKey.currentState?.reset();
                          });
                        },
                        child: Text(
                          _isSignUp ? 'Sign In' : 'Sign Up',
                          style: const TextStyle(
                            color: AppTheme.matchaBrew,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            decoration: TextDecoration.underline,
                            decorationColor: AppTheme.matchaBrew,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
