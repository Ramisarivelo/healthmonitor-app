// lib/injection_container.dart
// ════════════════════════════════════════════════════════════════════════════

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Core
import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'core/utils/api_service.dart';

// Auth
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

// Dashboard Patient
import 'features/dashboard/data/repositories/dashboard_repository.dart';
import 'features/dashboard/presentation/bloc/dashboard_bloc.dart';

// Dashboard Médecin
import 'features/dashboard_medecin/data/repositories/dashboard_medecin_repository.dart';
import 'features/dashboard_medecin/presentation/bloc/dashboard_medecin_bloc.dart';

// Dashboard Admin
import 'features/administration/data/datasources/admin_dashboard_remote_data_source.dart';
import 'features/administration/data/repositories/admin_dashboard_repository.dart';
import 'features/administration/domain/repositories/i_admin_dashboard_repository.dart';
import 'features/administration/presentation/bloc/dashboard/admin_dashboard_bloc.dart';

// Administration (logs, config)
import 'features/administration/data/repositories/administration_repository.dart';
import 'features/administration/presentation/bloc/admin_bloc.dart';

// Famille
import 'features/famille/data/repositories/famille_repository.dart';
import 'features/famille/presentation/bloc/famille_bloc.dart';

// Patient (dashboard patient)
import 'features/patient/data/repositories/patient_repository.dart';
import 'features/patient/data/repositories/affectation_repository.dart';
import 'features/patient/presentation/bloc/patient_bloc.dart';
import 'features/patient/presentation/bloc/affectation_bloc.dart';

// Profil Médical
import 'features/profil_medical/data/repositories/profil_medical_repository.dart';
import 'features/profil_medical/presentation/bloc/profil_medical_bloc.dart';

// Paramètres Vitaux
import 'features/parametres_vitaux/data/repositories/parametre_vital_repository.dart';
import 'features/parametres_vitaux/presentation/bloc/parametre_vital_bloc.dart';

// Alertes
import 'features/alertes_intelligentes/data/repositories/alerte_repository.dart';
import 'features/alertes_intelligentes/presentation/bloc/alerte_list_bloc.dart';
import 'features/alertes_intelligentes/presentation/bloc/alerte_action_bloc.dart';

// Notifications
import 'features/notifications/data/repositories/notification_repository.dart';
import 'features/notifications/presentation/bloc/notification_bloc.dart';

// Rapports
import 'features/rapports/data/repositories/rapport_repository.dart';
import 'features/rapports/presentation/bloc/rapport_bloc.dart';

// Users CRUD Admin
import 'features/users/admin/data/repositories/admin_repository.dart';
import 'features/users/famille/data/repositories/famille_user_repository.dart';
import 'features/users/medecin/data/repositories/medecin_repository.dart';
import 'features/users/medecin/data/repositories/utilisateur_repository.dart';
import 'features/users/medecin/presentation/bloc/medecin_bloc.dart';
import 'features/users/medecin/presentation/bloc/utilisateur_bloc.dart';
import 'features/users/patient/data/repositories/patient_repository.dart'
    as users_patient_repo;
import 'features/users/patient/presentation/bloc/patient_bloc.dart'
    as users_patient_bloc;

// Recommandations
import 'features/recommandations/data/datasources/recommandation_remote_data_source.dart';
import 'features/recommandations/data/repositories/recommandation_repository_impl.dart';
import 'features/recommandations/domain/repositories/i_recommandation_repository.dart';
import 'features/recommandations/presentation/bloc/recommandation_bloc.dart';

// Messaging
import 'features/messaging/data/repositories/messaging_repository.dart';
import 'features/messaging/presentation/bloc/messaging_bloc.dart';

final GetIt sl = GetIt.instance;

Future<void> init() async {
  // ===========================================================================
  // 1. EXTERNAL
  // ===========================================================================

  final sharedPrefs = await SharedPreferences.getInstance();
  // Clear the former unscoped cache once when upgrading a shared device.
  if (sharedPrefs.containsKey('cachedParametresVitaux')) {
    await sharedPrefs.remove('cachedParametresVitaux');
  }

  // Dio partagé depuis ApiService.instance
  sl.registerLazySingleton<Dio>(() => ApiService.instance.dio);

  // ✅ ApiClient avec baseUrl
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(baseUrl: AppConstants.baseUrl),
  );

  // ===========================================================================
  // 2. AUTH
  // ===========================================================================

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl<AuthRemoteDataSource>()),
  );
  sl.registerLazySingleton<AuthBloc>(() => AuthBloc());

  // ===========================================================================
  // 3. DASHBOARD PATIENT
  // ===========================================================================

  sl.registerLazySingleton<DashboardRepository>(() => DashboardRepository());
  sl.registerFactory<DashboardBloc>(
    () => DashboardBloc(repository: sl<DashboardRepository>()),
  );

  // ===========================================================================
  // 4. DASHBOARD MÉDECIN
  // ===========================================================================

  sl.registerLazySingleton<DashboardMedecinRepository>(
    () => DashboardMedecinRepositoryImpl(),
  );
  sl.registerFactory<DashboardMedecinBloc>(
    () => DashboardMedecinBloc(repository: sl<DashboardMedecinRepository>()),
  );

  // ===========================================================================
  // 5. DASHBOARD ADMIN
  // ===========================================================================

  sl.registerLazySingleton<IAdminDashboardDataSource>(
    () => AdminDashboardRemoteDataSource(dio: sl<Dio>()),
  );
  sl.registerLazySingleton<IAdminDashboardRepository>(
    () => AdminDashboardRepository(dataSource: sl<IAdminDashboardDataSource>()),
  );
  sl.registerFactory<AdminDashboardBloc>(
    () => AdminDashboardBloc(repository: sl<IAdminDashboardRepository>()),
  );

  // ===========================================================================
  // 6. ADMINISTRATION
  // ===========================================================================

  // ✅ BUG-DI-08 FIX : AdministrationRepository avec injection de Dio
  sl.registerLazySingleton<AdministrationRepository>(
    () => AdministrationRepository(dio: sl<Dio>()),
  );
  sl.registerFactory<AdminBloc>(
    () => AdminBloc(repository: sl<AdministrationRepository>()),
  );

  // ===========================================================================
  // 7. FAMILLE
  // ===========================================================================

  final familleRepo = FamilleRepository();
  sl.registerSingleton<FamilleRepository>(familleRepo);
  sl.registerSingleton<IFamilleRepository>(familleRepo);

  sl.registerFactory<FamilleBloc>(
    () => FamilleBloc(repository: sl<IFamilleRepository>()),
  );

  // ===========================================================================
  // 8. PATIENT (dashboard patient)
  // ===========================================================================

  sl.registerLazySingleton<PatientRepository>(() => PatientRepositoryImpl());
  sl.registerLazySingleton<AffectationRepository>(
    () => AffectationRepository(),
  );
  sl.registerFactory<PatientBloc>(
    () => PatientBloc(repository: sl<PatientRepository>()),
  );

  sl.registerFactory<AffectationBloc>(
    () => AffectationBloc(
      medecinRepo: sl<MedecinRepository>(),
      affectationRepo: sl<AffectationRepository>(),
    ),
  );

  // ===========================================================================
  // 9. PROFIL MÉDICAL
  // ===========================================================================

  sl.registerLazySingleton<ProfilMedicalRepository>(
    () => ProfilMedicalRepository(),
  );
  sl.registerFactory<ProfilMedicalBloc>(
    () => ProfilMedicalBloc(repository: sl<ProfilMedicalRepository>()),
  );

  // ===========================================================================
  // 10. PARAMÈTRES VITAUX
  // ===========================================================================

  sl.registerLazySingleton<ParametreVitalRepository>(
    () => ParametreVitalRepositoryImpl(),
  );
  sl.registerFactory<ParametreVitalBloc>(
    () => ParametreVitalBloc(repository: sl<ParametreVitalRepository>()),
  );

  // ===========================================================================
  // 11. ALERTES
  // ===========================================================================

  sl.registerLazySingleton<AlertesRepository>(() => AlertesRepositoryImpl());
  sl.registerFactory<AlerteListBloc>(
    () => AlerteListBloc(repository: sl<AlertesRepository>()),
  );
  sl.registerFactory<AlerteActionBloc>(
    () => AlerteActionBloc(repository: sl<AlertesRepository>()),
  );

  // ===========================================================================
  // 12. NOTIFICATIONS
  // ===========================================================================

  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepository(),
  );
  sl.registerFactory<NotificationBloc>(
    () => NotificationBloc(repository: sl<NotificationRepository>()),
  );

  // ===========================================================================
  // 13. RAPPORTS
  // ===========================================================================

  sl.registerLazySingleton<RapportRepository>(() => RapportRepository());
  sl.registerFactory<RapportBloc>(
    () => RapportBloc(repository: sl<RapportRepository>()),
  );

  // ===========================================================================
  // 14. USERS — CRUD Admin
  // ===========================================================================

  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepository(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<FamilleUserRepository>(
    () => FamilleUserRepository(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<MedecinRepository>(() => MedecinRepository());
  sl.registerLazySingleton<UtilisateurRepository>(
    () => UtilisateurRepository(),
  );
  sl.registerLazySingleton<users_patient_repo.PatientRepository>(
    () => users_patient_repo.PatientRepository(),
  );

  sl.registerFactory<MedecinBloc>(
    () => MedecinBloc(repository: sl<MedecinRepository>()),
  );
  sl.registerFactory<UtilisateurBloc>(
    () => UtilisateurBloc(repository: sl<UtilisateurRepository>()),
  );
  sl.registerFactory<users_patient_bloc.PatientBloc>(
    () => users_patient_bloc.PatientBloc(
      repository: sl<users_patient_repo.PatientRepository>(),
    ),
  );

  // ===========================================================================
  // 15. RECOMMANDATIONS
  // ===========================================================================

  sl.registerLazySingleton<RecommandationRemoteDataSource>(
    () => RecommandationRemoteDataSource(),
  );
  sl.registerLazySingleton<IRecommandationRepository>(
    () => RecommandationRepositoryImpl(
      dataSource: sl<RecommandationRemoteDataSource>(),
    ),
  );
  sl.registerFactory<RecommandationBloc>(
    () => RecommandationBloc(repository: sl<IRecommandationRepository>()),
  );

  // ===========================================================================
  // 16. MESSAGING
  // ===========================================================================

  sl.registerLazySingleton<MessagingRepository>(() => MessagingRepository());
  sl.registerFactory<MessagingBloc>(
    () => MessagingBloc(repository: sl<MessagingRepository>()),
  );
}
