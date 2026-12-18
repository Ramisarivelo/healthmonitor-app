// mobile_flutter/lib/features/patient/presentation/pages/edit_patient_profile_page.dart
//
// ============================================================
// edit_patient_profile_page.dart - Gestion du compte patient
// Modification des informations personnelles (nom, prénom, email, téléphone)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hm_widgets.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../auth/data/models/user_model.dart';

class EditPatientProfilePage extends StatefulWidget {
  const EditPatientProfilePage({super.key});

  @override
  State<EditPatientProfilePage> createState() => _EditPatientProfilePageState();
}

class _EditPatientProfilePageState extends State<EditPatientProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nomController;
  late TextEditingController _prenomController;
  late TextEditingController _emailController;
  late TextEditingController _telephoneController;

  bool _isLoading = false;
  UserModel? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();

    _nomController = TextEditingController(text: _currentUser?.nom ?? '');
    _prenomController = TextEditingController(text: _currentUser?.prenom ?? '');
    _emailController = TextEditingController(text: _currentUser?.email ?? '');
    _telephoneController = TextEditingController(
      text: _currentUser?.telephone ?? '',
    );
  }

  void _loadCurrentUser() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      _currentUser = authState.user;
    } else if (authState is AuthLoginSuccess) {
      _currentUser = authState.user;
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) return;

    final profileData = <String, dynamic>{};

    if (_nomController.text.trim() != _currentUser?.nom) {
      profileData['nom'] = _nomController.text.trim();
    }
    if (_prenomController.text.trim() != _currentUser?.prenom) {
      profileData['prenom'] = _prenomController.text.trim();
    }
    if (_emailController.text.trim() != _currentUser?.email) {
      profileData['email'] = _emailController.text.trim();
    }
    if (_telephoneController.text.trim() != _currentUser?.telephone) {
      profileData['telephone'] = _telephoneController.text.trim().isEmpty
          ? null
          : _telephoneController.text.trim();
    }

    if (profileData.isEmpty) {
      showHmSnackBar(
        context,
        message: 'Aucune modification détectée.',
        isError: true,
      );
      return;
    }

    context.read<PatientBloc>().add(
      UpdatePersonalInfo(
        nom: profileData['nom'],
        prenom: profileData['prenom'],
        email: profileData['email'],
        telephone: profileData['telephone'],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PatientBloc, PatientState>(
      listener: (context, state) {
        if (state is PatientLoading) {
          setState(() => _isLoading = true);
        } else {
          setState(() => _isLoading = false);
        }

        if (state is PatientSuccess) {
          showHmSnackBar(context, message: state.message, isSuccess: true);
          context.read<AuthBloc>().add(const CheckAuthStatus());
          // ✅ CORRECTION : Utiliser WidgetsBinding.instance.addPostFrameCallback
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context);
          });
        }

        if (state is PatientError) {
          showHmSnackBar(context, message: state.message, isError: true);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Modifier mon profil'), // ✅ const
            backgroundColor: Colors.white,
            foregroundColor: AppColors.textPrimary,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded), // ✅ const
              onPressed: _isLoading ? null : () => Navigator.pop(context),
            ),
            actions: [
              TextButton(
                onPressed: _isLoading ? null : _saveProfile,
                child: const Text(
                  // ✅ const
                  'Enregistrer',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20), // ✅ const
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec avatar
                  _buildHeader(),
                  const SizedBox(height: 24), // ✅ const
                  // Prénom
                  HmTextField(
                    controller: _prenomController,
                    label: 'Prénom *',
                    hint: 'Votre prénom',
                    prefixIcon: Icons.person_outline,
                    validator: AppValidators.firstName,
                    enabled: !_isLoading,
                  ),
                  const SizedBox(height: 16), // ✅ const
                  // Nom
                  HmTextField(
                    controller: _nomController,
                    label: 'Nom *',
                    hint: 'Votre nom',
                    prefixIcon: Icons.person_outline,
                    validator: AppValidators.lastName,
                    enabled: !_isLoading,
                  ),
                  const SizedBox(height: 16), // ✅ const
                  // Email
                  HmTextField(
                    controller: _emailController,
                    label: 'Adresse email *',
                    hint: 'user@example.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: AppValidators.email,
                    enabled: !_isLoading,
                  ),
                  const SizedBox(height: 16), // ✅ const
                  // Téléphone
                  HmTextField(
                    controller: _telephoneController,
                    label: 'Téléphone (optionnel)',
                    hint: '+261 XX XX XXX XX',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: AppValidators.phone,
                    enabled: !_isLoading,
                  ),

                  const SizedBox(height: 30), // ✅ const
                  // Note informative
                  Container(
                    padding: const EdgeInsets.all(14), // ✅ const
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          // ✅ const
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        SizedBox(width: 10), // ✅ const
                        Expanded(
                          child: Text(
                            'Les modifications de votre email nécessitent une nouvelle vérification.',
                            style: TextStyle(
                              // ✅ const
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24), // ✅ const
                  // Bouton d'enregistrement
                  HmLoadingButton(
                    label: 'Enregistrer les modifications',
                    isLoading: _isLoading,
                    onPressed: _saveProfile,
                    icon: Icons.save_rounded,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 34,
            backgroundColor: Colors.transparent,
            child: Text(
              _currentUser != null
                  ? '${_currentUser!.prenom[0]}${_currentUser!.nom[0]}'
                        .toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _currentUser?.nomComplet ?? 'Utilisateur',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _currentUser?.roleLabel ?? 'Patient',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _currentUser?.statut == 'actif'
                      ? AppColors.successLight
                      : AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _currentUser?.statut == 'actif'
                      ? 'Compte actif'
                      : 'Compte inactif',
                  style: TextStyle(
                    fontSize: 10,
                    color: _currentUser?.statut == 'actif'
                        ? AppColors.success
                        : AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
