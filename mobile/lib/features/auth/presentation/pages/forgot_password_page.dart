// ============================================================
// FICHIER : mobile_flutter/lib/features/auth/presentation/pages/forgot_password_page.dart
//
// PAGE NOUVELLE — Étape 1 du flux "mot de passe oublié".
// L'utilisateur saisit son email et reçoit un lien par email.
// Après succès, redirige vers ResetPasswordPage.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hm_widgets.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import 'reset_password_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  /// Callback vers la page de connexion (bouton retour).
  final VoidCallback onGoToLogin;

  const ForgotPasswordPage({super.key, required this.onGoToLogin});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      ForgotPasswordRequested(email: _emailController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        // Synchronisation de l'état de chargement
        if (state is AuthLoading) {
          setState(() => _isLoading = true);
        } else {
          setState(() => _isLoading = false);
        }

        // Succès : afficher le message puis naviguer vers la page de reset
        if (state is AuthForgotPasswordSuccess) {
          showHmSnackBar(
            context,
            message: state.message,
            isSuccess: true,
            duration: const Duration(seconds: 5),
          );
          // Naviguer vers l'étape 2 en passant l'email pré-rempli
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: context.read<AuthBloc>(),
                child: ResetPasswordPage(
                  emailPrerempli: _emailController.text.trim(),
                  onGoToLogin: widget.onGoToLogin,
                ),
              ),
            ),
          );
        }

        // Erreur
        if (state is AuthError) {
          showHmSnackBar(context, message: state.message, isError: true);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_rounded,
                color: AppColors.textPrimary,
              ),
              onPressed: _isLoading ? null : widget.onGoToLogin,
            ),
            title: const Text(
              'Mot de passe oublié',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),

                  // ── Illustration ──────────────────────────────────────────
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.lock_reset_rounded,
                        size: 48,
                        color: AppColors.primary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Titre + description ───────────────────────────────────
                  Text(
                    'Réinitialiser votre mot de passe',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Saisissez l\'adresse email associée à votre compte. Nous vous enverrons un lien pour créer un nouveau mot de passe.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ── Formulaire ────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Champ email
                          HmTextField(
                            controller: _emailController,
                            label: 'Adresse email',
                            hint: 'user@example.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            validator: AppValidators.email,
                            onSubmitted: (_) => _submit(),
                            enabled: !_isLoading,
                          ),

                          const SizedBox(height: 24),

                          // Bouton envoyer
                          HmLoadingButton(
                            label: 'Envoyer le lien',
                            isLoading: _isLoading,
                            onPressed: _submit,
                            icon: Icons.send_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Info sécurité ─────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pour des raisons de sécurité, nous ne confirmons pas si l\'adresse email est enregistrée dans notre système.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Retour connexion ──────────────────────────────────────
                  Center(
                    child: TextButton.icon(
                      onPressed: _isLoading ? null : widget.onGoToLogin,
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('Retour à la connexion'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
