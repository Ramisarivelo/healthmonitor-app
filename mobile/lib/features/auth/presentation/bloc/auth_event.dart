// lib/features/auth/presentation/bloc/auth_event.dart
//
// ════════════════════════════════════════════════════════════════════════════
// MODIFICATIONS
// ════════════════════════════════════════════════════════════════════════════
//
// AJOUTS [MOT DE PASSE OUBLIÉ] — 2 nouveaux événements
//   - ForgotPasswordRequested  → POST /api/auth/mot-de-passe-oublie
//   - ResetPasswordRequested   → POST /api/auth/reinitialiser-mot-de-passe
//
// Tous les événements existants sont conservés sans modification.
// ════════════════════════════════════════════════════════════════════════════

import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

// ── Événements existants (inchangés) ────────────────────────────────────────

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class RegisterRequested extends AuthEvent {
  final String nom;
  final String prenom;
  final String email;
  final String motDePasse;
  final String motDePasseConfirmation;
  final String? telephone;
  final String role;

  const RegisterRequested({
    required this.nom,
    required this.prenom,
    required this.email,
    required this.motDePasse,
    required this.motDePasseConfirmation,
    this.telephone,
    this.role = 'patient',
  });

  @override
  List<Object?> get props => [nom, prenom, email, motDePasse, role];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();
}

// ── NOUVEAUX événements — Mot de passe oublié ────────────────────────────────

/// Étape 1 : l'utilisateur saisit son email pour recevoir le lien de reset.
/// Déclenche POST /api/auth/mot-de-passe-oublie
class ForgotPasswordRequested extends AuthEvent {
  final String email;

  const ForgotPasswordRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

/// Étape 2 : l'utilisateur saisit le token reçu par email + son nouveau mdp.
/// Déclenche POST /api/auth/reinitialiser-mot-de-passe
class ResetPasswordRequested extends AuthEvent {
  final String email;
  final String token;
  final String motDePasse;
  final String motDePasseConfirmation;

  const ResetPasswordRequested({
    required this.email,
    required this.token,
    required this.motDePasse,
    required this.motDePasseConfirmation,
  });

  @override
  List<Object?> get props => [email, token, motDePasse];
}
