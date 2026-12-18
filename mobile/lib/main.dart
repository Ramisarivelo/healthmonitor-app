import 'dart:async';
import 'package:flutter/foundation.dart'; // ← AJOUT pour defaultTargetPlatform, TargetPlatform, kIsWeb
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'core/notifications/push_config.dart';
import 'core/theme/app_theme.dart';
import 'injection_container.dart' as di;
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/auth/presentation/pages/splash_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/register_page.dart';
import 'features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'features/dashboard/presentation/pages/dashboard_page.dart';
import 'features/dashboard_medecin/presentation/bloc/dashboard_medecin_bloc.dart';
import 'features/dashboard_medecin/presentation/pages/dashboard_medecin_page.dart';
import 'features/famille/presentation/bloc/famille_bloc.dart';
import 'features/famille/presentation/pages/dashboard_famille_page.dart';
import 'features/administration/presentation/pages/administration_dashboard_page.dart';
import 'features/patient/presentation/bloc/patient_bloc.dart';
import 'features/notifications/presentation/bloc/notification_bloc.dart';
import 'features/alertes_intelligentes/presentation/bloc/alerte_list_bloc.dart';
import 'features/alertes_intelligentes/presentation/bloc/alerte_action_bloc.dart';
import 'features/profil_medical/presentation/bloc/profil_medical_bloc.dart';
import 'features/parametres_vitaux/presentation/bloc/parametre_vital_bloc.dart';
import 'features/rapports/presentation/bloc/rapport_bloc.dart';
import 'features/administration/presentation/bloc/admin_bloc.dart';
import 'features/administration/presentation/bloc/admin_event.dart';
import 'features/recommandations/presentation/bloc/recommandation_bloc.dart';
import 'features/administration/presentation/bloc/dashboard/admin_dashboard_bloc.dart';
import 'features/users/medecin/presentation/bloc/medecin_bloc.dart';
import 'features/users/medecin/presentation/bloc/utilisateur_bloc.dart';
import 'features/users/patient/presentation/bloc/patient_bloc.dart'
    as users_patient_bloc;

// ✅ Import du repository pour enregistrer le token
import 'features/notifications/data/repositories/notification_repository.dart';
// ✅ Import de UserModel
import 'features/auth/data/models/user_model.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (PushConfig.enabled) {
    await Firebase.initializeApp(options: PushConfig.options);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (PushConfig.enabled) {
    try {
      await Firebase.initializeApp(options: PushConfig.options);
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler,
        );
      }
      await FirebaseMessaging.instance.requestPermission();
      PushConfig.ready = true;
    } catch (_) {
      debugPrint('Notifications push indisponibles.');
    }
  }

  await di.init();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  runApp(const HealthMonitorApp());
}

class HealthMonitorApp extends StatelessWidget {
  const HealthMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => di.sl<AuthBloc>()..add(const CheckAuthStatus()),
        ),
        BlocProvider(create: (_) => di.sl<DashboardBloc>()),
        BlocProvider(create: (_) => di.sl<DashboardMedecinBloc>()),
        BlocProvider(create: (_) => di.sl<FamilleBloc>()),
        BlocProvider(create: (_) => di.sl<AdminDashboardBloc>()),
        BlocProvider(create: (_) => di.sl<AdminBloc>()),
        BlocProvider(create: (_) => di.sl<PatientBloc>()),
        BlocProvider(create: (_) => di.sl<NotificationBloc>()),
        BlocProvider(create: (_) => di.sl<AlerteListBloc>()),
        BlocProvider(create: (_) => di.sl<AlerteActionBloc>()),
        BlocProvider(create: (_) => di.sl<ProfilMedicalBloc>()),
        BlocProvider(create: (_) => di.sl<ParametreVitalBloc>()),
        BlocProvider(create: (_) => di.sl<RapportBloc>()),
        BlocProvider(create: (_) => di.sl<RecommandationBloc>()),
        BlocProvider(create: (_) => di.sl<MedecinBloc>()),
        BlocProvider(create: (_) => di.sl<UtilisateurBloc>()),
        BlocProvider(create: (_) => di.sl<users_patient_bloc.PatientBloc>()),
      ],
      child: MaterialApp(
        title: 'HealthMonitor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        home: const _AppNavigator(),
      ),
    );
  }
}

class _AppNavigator extends StatefulWidget {
  const _AppNavigator();

  @override
  State<_AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<_AppNavigator> {
  StreamSubscription<String>? _tokenRefresh;
  bool _showRegister = false;
  bool _adminDataLoaded = false;

  @override
  void initState() {
    super.initState();
    if (!PushConfig.ready) return;
    _tokenRefresh = FirebaseMessaging.instance.onTokenRefresh.listen((
      newToken,
    ) {
      _enregistrerTokenFcm(newToken);
    });
  }

  @override
  void dispose() {
    _tokenRefresh?.cancel();
    super.dispose();
  }

  void _enregistrerTokenFcm(String token) async {
    if (!mounted || !PushConfig.ready) return;
    final authState = context.read<AuthBloc>().state;
    String? userId;
    if (authState is AuthAuthenticated) {
      userId = authState.user.id;
    } else if (authState is AuthLoginSuccess) {
      userId = authState.user.id;
    }
    if (userId != null) {
      await NotificationRepository().enregistrerTokenFcm(
        userId,
        token,
        kIsWeb
            ? 'web'
            : (defaultTargetPlatform == TargetPlatform.android
                  ? 'android'
                  : 'ios'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthLoggedOut) {
          setState(() {
            _showRegister = false;
            _adminDataLoaded = false;
          });
        }
        if (state is AuthRegisterSuccess) {
          setState(() => _showRegister = false);
        }
        if (state is AuthAuthenticated) {
          _chargerAdminSiNecessaire(context, state.user);
          _enregistrerTokenFcmSiDisponible();
        }
        if (state is AuthLoginSuccess) {
          _chargerAdminSiNecessaire(context, state.user);
          _enregistrerTokenFcmSiDisponible();
        }
      },
      builder: (context, state) {
        if (state is AuthInitial || state is AuthCheckingStatus) {
          return const SplashPage();
        }

        if (state is AuthAuthenticated) {
          return _dashboardPourRole(state.user);
        }

        if (state is AuthLoginSuccess) {
          return _dashboardPourRole(state.user);
        }

        if (state is AuthLoggedOut || state is AuthUnauthenticated) {
          return _showRegister ? _registerPage() : _loginPage();
        }

        if (state is AuthRegisterSuccess) {
          return _loginPage();
        }

        if (state is AuthLoading || state is AuthError) {
          return _showRegister ? _registerPage() : _loginPage();
        }

        return _loginPage();
      },
    );
  }

  Future<void> _enregistrerTokenFcmSiDisponible() async {
    if (!PushConfig.ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken(
        vapidKey: kIsWeb ? PushConfig.vapidKey : null,
      );
      if (token != null && mounted) _enregistrerTokenFcm(token);
    } catch (_) {
      debugPrint('Notifications push indisponibles.');
    }
  }

  Widget _dashboardPourRole(UserModel user) {
    return switch (user.role) {
      'admin' => AdministrationDashboardPage(user: user),
      'medecin' => DashboardMedecinPage(user: user),
      'patient' => DashboardPage(user: user),
      'famille' => DashboardFamillePage(user: user),
      _ => DashboardPage(user: user),
    };
  }

  Widget _loginPage() {
    return LoginPage(
      onGoToRegister: () => setState(() => _showRegister = true),
      onLoginSuccess: () {},
    );
  }

  Widget _registerPage() {
    return RegisterPage(
      onGoToLogin: () => setState(() => _showRegister = false),
      onRegisterSuccess: () => setState(() => _showRegister = false),
    );
  }

  void _chargerAdminSiNecessaire(BuildContext context, UserModel user) {
    if (user.role == 'admin' && !_adminDataLoaded) {
      _adminDataLoaded = true;
      context.read<AdminBloc>().add(const LoadAdminDataEvent());
    }
  }
}
