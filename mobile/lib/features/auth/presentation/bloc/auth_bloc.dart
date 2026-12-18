// lib/features/auth/presentation/bloc/auth_bloc.dart
// ✅ CORRECTIONS : Gestion robuste de l'authentification (BUG-AUTH-01 à 05)
// ✅ AJOUT : Handlers pour Mot de Passe Oublié

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart'
    show ApiService, ApiException, AuthResponse;
import '../../data/models/user_model.dart' hide AuthResponse;
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final ApiService _apiService;

  AuthBloc({ApiService? apiService})
    : _apiService = apiService ?? ApiService.instance,
      super(const AuthInitial()) {
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginRequested>(_onLoginRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<ForgotPasswordRequested>(_onForgotPasswordRequested);
    on<ResetPasswordRequested>(_onResetPasswordRequested);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CHECK AUTH STATUS
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthCheckingStatus());

    try {
      final hasToken = await _apiService.hasToken();

      if (!hasToken) {
        emit(const AuthUnauthenticated());
        return;
      }

      final data = await _apiService.getMe();
      final userJson = _extractUserJson(data);

      if (userJson == null || (userJson['id']?.toString() ?? '').isEmpty) {
        await _safelearToken();
        emit(const AuthUnauthenticated());
        return;
      }

      final user = UserModel.fromJson(userJson);
      emit(AuthAuthenticated(user: user));
    } catch (e) {
      await _safelearToken();
      emit(const AuthUnauthenticated());
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOGIN
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final data = await _apiService.login(
        email: event.email,
        motDePasse: event.password,
      );

      final authResponse = AuthResponse.fromJson(data);

      if (authResponse.token.isEmpty) {
        emit(const AuthError(message: 'Token non reçu. Réessayez.'));
        return;
      }

      try {
        await _apiService.saveToken(authResponse.token);
      } catch (storageError) {
        emit(const AuthError(message: 'Impossible de sauvegarder la session.'));
        return;
      }

      emit(AuthLoginSuccess(user: authResponse.utilisateur));
    } on DioException catch (e) {
      final apiException = ApiException.fromDioException(e);
      emit(AuthError(message: apiException.message));
    } on ApiException catch (e) {
      emit(AuthError(message: e.message));
    } catch (e) {
      emit(const AuthError(message: 'Une erreur inattendue est survenue.'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // REGISTER
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onRegisterRequested(
    RegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final data = await _apiService.register(
        nom: event.nom,
        prenom: event.prenom,
        email: event.email,
        motDePasse: event.motDePasse,
        motDePasseConfirmation: event.motDePasseConfirmation,
        telephone: event.telephone,
        role: event.role,
      );

      final message =
          data['message']?.toString() ??
          'Inscription réussie ! Vérifiez votre e-mail.';
      emit(AuthRegisterSuccess(message: message));
    } on DioException catch (e) {
      final apiException = ApiException.fromDioException(e);
      emit(AuthError(message: apiException.message));
    } on ApiException catch (e) {
      emit(AuthError(message: e.message));
    } catch (e) {
      emit(const AuthError(message: 'Une erreur inattendue est survenue.'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOGOUT
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _apiService.logout();
    } catch (_) {
      // Ignorer les erreurs réseau
    } finally {
      await _safelearToken();
      emit(const AuthLoggedOut());
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // FORGOT PASSWORD
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onForgotPasswordRequested(
    ForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final data = await _apiService.forgotPassword(email: event.email);
      final message =
          data['message']?.toString() ??
          'Si un compte correspond à cet email, un lien a été envoyé.';
      emit(AuthForgotPasswordSuccess(message: message));
    } on DioException catch (e) {
      final apiException = ApiException.fromDioException(e);
      emit(AuthError(message: apiException.message));
    } catch (e) {
      emit(const AuthError(message: 'Impossible d\'envoyer le lien.'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // RESET PASSWORD
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _onResetPasswordRequested(
    ResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final data = await _apiService.resetPassword(
        email: event.email,
        token: event.token,
        motDePasse: event.motDePasse,
        motDePasseConfirmation: event.motDePasseConfirmation,
      );

      final message =
          data['message']?.toString() ??
          'Mot de passe réinitialisé avec succès.';
      emit(AuthResetPasswordSuccess(message: message));
    } on DioException catch (e) {
      final apiException = ApiException.fromDioException(e);
      emit(AuthError(message: apiException.message));
    } catch (e) {
      emit(const AuthError(message: 'Le lien est peut-être expiré.'));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────────────────────────────
  Map<String, dynamic>? _extractUserJson(Map<String, dynamic> data) {
    final donnees = data['donnees'];
    if (donnees is Map<String, dynamic>) {
      final u = donnees['utilisateur'];
      if (u is Map<String, dynamic>) return u;
    }

    final direct = data['utilisateur'];
    if (direct is Map<String, dynamic>) return direct;

    if (data.containsKey('id') && data.containsKey('role')) return data;

    return null;
  }

  Future<void> _safelearToken() async {
    try {
      await _apiService.clearToken();
    } catch (_) {}
  }
}
