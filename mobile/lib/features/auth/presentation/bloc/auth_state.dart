// lib/features/auth/presentation/bloc/auth_state.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIFS APPLIQUÉS
// ════════════════════════════════════════════════════════════════════════════
//
// ERREUR CORRIGÉE (hot reload rejeté) :
//   "Const class cannot remove fields:
//    Class: AuthAuthenticated / Class: AuthLoginSuccess"
//
// CAUSE : Le fichier précédent introduisait une classe abstraite AuthWithUser
//   dont AuthAuthenticated et AuthLoginSuccess héritaient. Cela modifiait
//   la liste des champs des classes const → hot reload impossible.
//   Flutter interdit la suppression/déplacement de champs dans les classes
//   const lors d'un hot reload (nécessite un hot restart complet).
//
// SOLUTION : Revenir à la structure PLATE originale (pas d'héritage ajouté).
//   Les deux classes gardent exactement les mêmes champs qu'avant.
//   Le seul ajout est un getter d'extension (fichier séparé non const) →
//   aucun champ supprimé, hot reload compatible.
//
// AJOUTS [MOT DE PASSE OUBLIÉ] — 2 nouveaux états
//   - AuthForgotPasswordSuccess  → email envoyé avec succès
//   - AuthResetPasswordSuccess   → mot de passe réinitialisé
//
// NOTE IMPORTANTE : Après application de ce fichier, faites :
//   flutter hot restart  (Shift+R dans le terminal, pas Ctrl+S)
//   Une seule fois suffit. Ensuite le hot reload fonctionnera normalement.
// ════════════════════════════════════════════════════════════════════════════

import 'package:equatable/equatable.dart';
import '../../data/models/user_model.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

// ── États neutres ─────────────────────────────────────────────────────────────

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthCheckingStatus extends AuthState {
  const AuthCheckingStatus();
}

// ── États authentifiés ────────────────────────────────────────────────────────

/// Émis par [CheckAuthStatus] quand le token JWT stocké est valide.
/// Champs identiques à la version originale — hot reload compatible.
class AuthAuthenticated extends AuthState {
  final UserModel user;
  final String? successMessage;

  const AuthAuthenticated({required this.user, this.successMessage});

  @override
  List<Object?> get props => [user, successMessage];
}

/// Émis par [LoginRequested] après une connexion manuelle réussie.
/// Champs identiques à la version originale — hot reload compatible.
class AuthLoginSuccess extends AuthState {
  final UserModel user;

  const AuthLoginSuccess({required this.user});

  @override
  List<Object?> get props => [user];
}

// ── États non authentifiés ────────────────────────────────────────────────────

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

// ── Inscription ───────────────────────────────────────────────────────────────

class AuthRegisterSuccess extends AuthState {
  final String message;

  const AuthRegisterSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}

// ── Erreur ────────────────────────────────────────────────────────────────────

class AuthError extends AuthState {
  final String message;

  const AuthError({required this.message});

  @override
  List<Object?> get props => [message];
}

// ── NOUVEAUX états — Mot de passe oublié ─────────────────────────────────────

/// Émis quand le lien de réinitialisation a bien été envoyé par email.
/// [message] : message de confirmation provenant du backend.
class AuthForgotPasswordSuccess extends AuthState {
  final String message;

  const AuthForgotPasswordSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Émis quand le mot de passe a été réinitialisé avec succès.
/// La page de reset redirige vers la connexion après cet état.
class AuthResetPasswordSuccess extends AuthState {
  final String message;

  const AuthResetPasswordSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}
