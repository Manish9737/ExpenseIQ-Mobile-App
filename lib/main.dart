import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/finance_provider.dart';
import 'core/services/network_check_service.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/dashboard/root_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Connect to Supabase using credentials from environment
  await Supabase.initialize(
    url: 'https://hyobkkouxpuwawvhocad.supabase.co',
    anonKey: 'sb_publishable_JTgiGuiMSYlKGs2VnurX5g_lAgt5Syn',
  );

  runApp(
    // Wrap entire app in ProviderScope for Riverpod state management
    const ProviderScope(
      child: ExpenseIQApp(),
    ),
  );
}

class ExpenseIQApp extends ConsumerWidget {
  const ExpenseIQApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watches global theme state changes reactively
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'ExpenseIQ Personal Finance Tracker',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      home: const NetworkAwareRouter(),
    );
  }
}

/// Wraps the auth router with a network connectivity check.
/// On first build, verifies internet is available and prompts the user if not.
class NetworkAwareRouter extends StatefulWidget {
  const NetworkAwareRouter({super.key});

  @override
  State<NetworkAwareRouter> createState() => _NetworkAwareRouterState();
}

class _NetworkAwareRouterState extends State<NetworkAwareRouter> with WidgetsBindingObserver {
  bool _networkChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_networkChecked) {
      _networkChecked = true;
      // Run network check + permission requests after first frame renders
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          // 1. Check internet connectivity first
          await NetworkCheckService.checkAndPromptNetwork(context);
          // 2. Request notification + storage permissions
          if (mounted) {
            await NetworkCheckService.requestAllPermissions(context);
          }
        }
      });
    }
  }

  /// Re-check connectivity when app comes back to foreground
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted) {
          await NetworkCheckService.checkAndPromptNetwork(context);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return const AuthShellRouter();
  }
}

class AuthShellRouter extends ConsumerStatefulWidget {
  const AuthShellRouter({super.key});

  @override
  ConsumerState<AuthShellRouter> createState() => _AuthShellRouterState();
}

class _AuthShellRouterState extends ConsumerState<AuthShellRouter> {
  bool _hasCompletedOnboarding = false;
  bool _isCheckingOnboarding = true;
  
  // Custom auth screens toggle states
  String _activeAuthView = 'login'; // 'login', 'register', 'forgot'

  @override
  void initState() {
    super.initState();
    _checkOnboardingState();
  }

  Future<void> _checkOnboardingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _hasCompletedOnboarding = prefs.getBool('completed_onboarding') ?? false;
        _isCheckingOnboarding = false;
      });
    } catch (_) {
      setState(() {
        _isCheckingOnboarding = false;
      });
    }
  }

  Future<void> _completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('completed_onboarding', true);
    } catch (_) {}
    setState(() {
      _hasCompletedOnboarding = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    if (_isCheckingOnboarding) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return authState.when(
      data: (user) {
        // If user is authenticated, route immediately to Root Shell
        if (user != null) {
          return const RootShell();
        }

        // If user is unauthenticated, check onboarding
        if (!_hasCompletedOnboarding) {
          return OnboardingScreen(onFinish: _completeOnboarding);
        }

        // Route between unauthenticated auth wizard panels
        if (_activeAuthView == 'register') {
          return RegisterScreen(
            onLoginRedirect: () => setState(() => _activeAuthView = 'login'),
          );
        } else if (_activeAuthView == 'forgot') {
          return ForgotPasswordScreen(
            onBackToLogin: () => setState(() => _activeAuthView = 'login'),
          );
        } else {
          return LoginScreen(
            onRegisterRedirect: () => setState(() => _activeAuthView = 'register'),
            onForgotPasswordRedirect: () => setState(() => _activeAuthView = 'forgot'),
          );
        }
      },
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      ),
      error: (err, _) => Scaffold(
        body: Center(
          child: Text("Connection/Auth Session Error: ${err.toString()}"),
        ),
      ),
    );
  }
}
