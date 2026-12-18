import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hm_widgets.dart';
import '../../../../core/constants/app_constants.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class RegisterPage extends StatefulWidget {
  final VoidCallback onGoToLogin;
  final VoidCallback? onRegisterSuccess;

  const RegisterPage({
    super.key,
    required this.onGoToLogin,
    this.onRegisterSuccess,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedRole = AppConstants.rolePatient;
  bool _isLoading = false;
  bool _acceptTerms = false;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      // Scroll vers le haut pour voir les erreurs
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
    if (!_acceptTerms) {
      showHmSnackBar(
        context,
        message: 'Veuillez accepter les conditions d\'utilisation.',
        isError: true,
      );
      return;
    }

    context.read<AuthBloc>().add(
      RegisterRequested(
        nom: _nomController.text.trim(),
        prenom: _prenomController.text.trim(),
        email: _emailController.text.trim(),
        motDePasse: _passwordController.text,
        motDePasseConfirmation: _confirmPasswordController.text,
        telephone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        role: _selectedRole,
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

        if (state is AuthRegisterSuccess) {
          showHmSnackBar(
            context,
            message: state.message,
            isSuccess: true,
            duration: const Duration(seconds: 6),
          );
          Future.delayed(const Duration(milliseconds: 800), widget.onGoToLogin);
        }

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
              icon: const Icon(Icons.arrow_back_ios_rounded),
              onPressed: _isLoading ? null : widget.onGoToLogin,
            ),
            title: const Text('Créer un compte'),
          ),
          body: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Entête ────────────────────────────────────────────────
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.monitor_heart_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Rejoignez HealthMonitor',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Votre santé, surveillée et sécurisée',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Section : Informations personnelles ─────────────────
                  const _SectionHeader(
                    icon: Icons.person_outline_rounded,
                    label: 'Informations personnelles',
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 16),

                  // Prénom + Nom en ligne
                  Row(
                    children: [
                      Expanded(
                        child: HmTextField(
                          controller: _prenomController,
                          label: 'Prénom *',
                          hint: 'Jean',
                          prefixIcon: Icons.badge_outlined,
                          validator: AppValidators.firstName,
                          enabled: !_isLoading,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: HmTextField(
                          controller: _nomController,
                          label: 'Nom *',
                          hint: 'Dupont',
                          validator: AppValidators.lastName,
                          enabled: !_isLoading,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  HmTextField(
                    controller: _emailController,
                    label: 'Adresse email *',
                    hint: 'user@example.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: AppValidators.email,
                    enabled: !_isLoading,
                  ),
                  const SizedBox(height: 14),

                  HmTextField(
                    controller: _phoneController,
                    label: 'Téléphone (optionnel)',
                    hint: '+261 XX XX XXX XX',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: AppValidators.phone,
                    enabled: !_isLoading,
                  ),

                  const SizedBox(height: 24),

                  // ── Section : Rôle ──────────────────────────────────────
                  const _SectionHeader(
                    icon: Icons.medical_services_outlined,
                    label: 'Type de compte',
                    color: AppColors.ai,
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _RoleCard(
                          label: 'Patient',
                          description: 'Je souhaite suivre ma santé',
                          icon: Icons.personal_injury_outlined,
                          isSelected: _selectedRole == AppConstants.rolePatient,
                          onTap: _isLoading
                              ? null
                              : () => setState(
                                  () =>
                                      _selectedRole = AppConstants.rolePatient,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RoleCard(
                          label: 'Famille',
                          description: 'Je surveille un proche',
                          icon: Icons.family_restroom_rounded,
                          isSelected: _selectedRole == AppConstants.roleFamille,
                          onTap: _isLoading
                              ? null
                              : () => setState(
                                  () =>
                                      _selectedRole = AppConstants.roleFamille,
                                ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Section : Sécurité ──────────────────────────────────
                  const _SectionHeader(
                    icon: Icons.lock_outlined,
                    label: 'Sécurité',
                    color: AppColors.success,
                  ),
                  const SizedBox(height: 16),

                  HmTextField(
                    controller: _passwordController,
                    label: 'Mot de passe *',
                    hint: 'Minimum 8 caractères',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                    validator: AppValidators.strongPassword,
                    enabled: !_isLoading,
                    helperText: 'Maj, min, chiffre et caractère spécial requis',
                  ),
                  const SizedBox(height: 14),

                  HmTextField(
                    controller: _confirmPasswordController,
                    label: 'Confirmer le mot de passe *',
                    prefixIcon: Icons.lock_reset_outlined,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: AppValidators.confirmPassword(
                      _passwordController.text,
                    ),
                    onSubmitted: (_) => _submit(),
                    enabled: !_isLoading,
                  ),

                  // ── Indicateur force MDP ────────────────────────────────
                  const SizedBox(height: 12),
                  _PasswordStrengthIndicator(
                    password: _passwordController.text,
                  ),

                  const SizedBox(height: 24),

                  // ── Conditions d'utilisation ────────────────────────────
                  InkWell(
                    onTap: _isLoading
                        ? null
                        : () => setState(() => _acceptTerms = !_acceptTerms),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _acceptTerms
                            ? AppColors.successLight
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _acceptTerms
                              ? AppColors.success
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _acceptTerms,
                            onChanged: _isLoading
                                ? null
                                : (v) =>
                                      setState(() => _acceptTerms = v ?? false),
                            activeColor: AppColors.success,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'J\'accepte les conditions d\'utilisation et la politique de confidentialité.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Bouton inscription ──────────────────────────────────
                  HmLoadingButton(
                    label: 'Créer mon compte',
                    isLoading: _isLoading,
                    onPressed: _submit,
                    icon: Icons.how_to_reg_rounded,
                  ),

                  const SizedBox(height: 16),

                  // ── Lien connexion ─────────────────────────────────────
                  const HmDividerWithText(text: 'Déjà inscrit ?'),
                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: _isLoading ? null : widget.onGoToLogin,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.login_rounded, size: 16),
                        SizedBox(width: 6),
                        Text('Se connecter'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback? onTap;

  const _RoleCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textTertiary,
                  size: 22,
                ),
                const Spacer(),
                if (isSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const _PasswordStrengthIndicator({required this.password});

  int get _strength {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 8) score++;
    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) score++;
    return score;
  }

  Color get _color {
    if (_strength <= 1) return AppColors.danger;
    if (_strength <= 3) return AppColors.warning;
    return AppColors.success;
  }

  String get _label {
    if (password.isEmpty) return '';
    if (_strength <= 1) return 'Faible';
    if (_strength <= 3) return 'Moyen';
    if (_strength == 4) return 'Fort';
    return 'Très fort';
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _strength / 5,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(_color),
                  minHeight: 5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
