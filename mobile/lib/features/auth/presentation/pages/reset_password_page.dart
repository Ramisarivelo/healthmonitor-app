// ============================================================
// FICHIER : mobile_flutter/lib/features/auth/presentation/pages/reset_password_page.dart
//
// PAGE NOUVELLE — Étape 2 du flux "mot de passe oublié".
// L'utilisateur saisit le token reçu par email + son nouveau mdp.
// Après succès, retourne à la page de connexion.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hm_widgets.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class ResetPasswordPage extends StatefulWidget {
  /// Email pré-rempli depuis ForgotPasswordPage.
  final String emailPrerempli;

  /// Callback de retour vers la page de connexion après succès.
  final VoidCallback onGoToLogin;

  const ResetPasswordPage({
    super.key,
    required this.emailPrerempli,
    required this.onGoToLogin,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _emailController;
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _tokenObscure =
      false; // le token est visible par défaut pour faciliter la saisie

  @override
  void initState() {
    super.initState();
    // Pré-remplir l'email depuis l'étape précédente
    _emailController = TextEditingController(text: widget.emailPrerempli);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      ResetPasswordRequested(
        email: _emailController.text.trim(),
        token: _tokenController.text.trim(),
        motDePasse: _passwordController.text,
        motDePasseConfirmation: _confirmPasswordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthLoading) {
          setState(() => _isLoading = true);
        } else {
          setState(() => _isLoading = false);
        }

        // Succès : snackbar + retour connexion
        if (state is AuthResetPasswordSuccess) {
          showHmSnackBar(
            context,
            message: state.message,
            isSuccess: true,
            duration: const Duration(seconds: 5),
          );
          // Délai court pour que l'utilisateur lise le message
          Future.delayed(
            const Duration(milliseconds: 1200),
            widget.onGoToLogin,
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
              'Nouveau mot de passe',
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
                  const SizedBox(height: 16),

                  // ── Bandeau d'instruction ─────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.mark_email_read_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Vérifiez votre boîte email',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Un code de réinitialisation a été envoyé à ${widget.emailPrerempli}. Copiez-le ci-dessous.',
                                style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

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
                          // ── Email (pré-rempli, modifiable) ───────────────
                          HmTextField(
                            controller: _emailController,
                            label: 'Adresse email',
                            hint: 'user@example.com',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.email,
                            enabled: !_isLoading,
                          ),

                          const SizedBox(height: 16),

                          // ── Token reçu par email ─────────────────────────
                          TextFormField(
                            controller: _tokenController,
                            enabled: !_isLoading,
                            obscureText: _tokenObscure,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.text,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              letterSpacing: 1.5,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Code de réinitialisation',
                              hintText: 'Collez le code reçu par email',
                              prefixIcon: const Icon(Icons.vpn_key_outlined),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _tokenObscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  color: AppColors.textTertiary,
                                ),
                                onPressed: () => setState(
                                  () => _tokenObscure = !_tokenObscure,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Le code de réinitialisation est obligatoire.';
                              }
                              if (value.trim().length < 6) {
                                return 'Le code doit contenir au moins 6 caractères.';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          // ── Nouveau mot de passe ─────────────────────────
                          HmTextField(
                            controller: _passwordController,
                            label: 'Nouveau mot de passe',
                            hint: '••••••••',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.strongPassword,
                            enabled: !_isLoading,
                          ),

                          const SizedBox(height: 16),

                          // ── Confirmation ─────────────────────────────────
                          HmTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirmer le mot de passe',
                            hint: '••••••••',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            validator: AppValidators.confirmPassword(
                              _passwordController.text,
                            ),
                            onSubmitted: (_) => _submit(),
                            enabled: !_isLoading,
                          ),

                          const SizedBox(height: 8),

                          // ── Règles de sécurité ───────────────────────────
                          _PasswordRulesInfo(controller: _passwordController),

                          const SizedBox(height: 24),

                          // ── Bouton soumettre ─────────────────────────────
                          HmLoadingButton(
                            label: 'Réinitialiser le mot de passe',
                            isLoading: _isLoading,
                            onPressed: _submit,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Lien retour connexion ─────────────────────────────────
                  Center(
                    child: Column(
                      children: [
                        const Text(
                          'Vous n\'avez pas reçu le code ?',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Renvoyer un nouveau lien'),
                        ),
                      ],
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

// ─────────────────────────────────────────────────────────────────────────────
// Widget interne : indicateur visuel des règles de mot de passe
// ─────────────────────────────────────────────────────────────────────────────

class _PasswordRulesInfo extends StatefulWidget {
  final TextEditingController controller;

  const _PasswordRulesInfo({required this.controller});

  @override
  State<_PasswordRulesInfo> createState() => _PasswordRulesInfoState();
}

class _PasswordRulesInfoState extends State<_PasswordRulesInfo> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.controller.text;
    final rules = [
      _Rule('Au moins 8 caractères', v.length >= 8),
      _Rule('Une majuscule (A–Z)', v.contains(RegExp(r'[A-Z]'))),
      _Rule('Une minuscule (a–z)', v.contains(RegExp(r'[a-z]'))),
      _Rule('Un chiffre (0–9)', v.contains(RegExp(r'[0-9]'))),
      _Rule(
        'Un caractère spécial (!@#...)',
        v.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]')),
      ),
    ];

    if (v.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rules
            .map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      r.ok
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 14,
                      color: r.ok ? AppColors.success : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      r.label,
                      style: TextStyle(
                        fontSize: 11,
                        color: r.ok
                            ? AppColors.success
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _Rule {
  final String label;
  final bool ok;
  const _Rule(this.label, this.ok);
}
