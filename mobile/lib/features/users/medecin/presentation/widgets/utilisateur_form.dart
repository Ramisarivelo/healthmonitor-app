// ============================================================
// utilisateur_form.dart — Formulaire partagé création/édition
// Validation au blur (onFocusOut), PAS au bouton.
// ============================================================

import 'package:flutter/material.dart';
import '../../data/models/utilisateur_model.dart';
import 'user_widgets.dart';

class UtilisateurForm extends StatefulWidget {
  final UtilisateurModel? utilisateur; // null = création
  final String role; // 'patient', 'medecin', 'famille', 'admin'
  final bool isLoading;
  final void Function(CreerUtilisateurRequest) onCreate;
  final void Function(MettreAJourUtilisateurRequest) onUpdate;
  final VoidCallback onCancel;

  const UtilisateurForm({
    super.key,
    this.utilisateur,
    required this.role,
    required this.isLoading,
    required this.onCreate,
    required this.onUpdate,
    required this.onCancel,
  });

  @override
  State<UtilisateurForm> createState() => _UtilisateurFormState();
}

class _UtilisateurFormState extends State<UtilisateurForm> {
  late final TextEditingController _nomCtrl;
  late final TextEditingController _prenomCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _mdpCtrl;

  final _nomKey = GlobalKey<BlurFieldState>();
  final _prenomKey = GlobalKey<BlurFieldState>();
  final _emailKey = GlobalKey<BlurFieldState>();
  final _mdpKey = GlobalKey<BlurFieldState>();

  bool get _isEdit => widget.utilisateur != null;

  String get _roleLabel {
    switch (widget.role) {
      case 'medecin':
        return 'Médecin';
      case 'famille':
        return 'Proche / Famille';
      case 'admin':
        return 'Administrateur';
      default:
        return 'Patient';
    }
  }

  IconData get _roleIcon {
    switch (widget.role) {
      case 'medecin':
        return Icons.medical_services_outlined;
      case 'famille':
        return Icons.family_restroom_outlined;
      case 'admin':
        return Icons.admin_panel_settings_outlined;
      default:
        return Icons.person_outline;
    }
  }

  @override
  void initState() {
    super.initState();
    final u = widget.utilisateur;
    _nomCtrl = TextEditingController(text: u?.nom ?? '');
    _prenomCtrl = TextEditingController(text: u?.prenom ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _telCtrl = TextEditingController(text: u?.telephone ?? '');
    _mdpCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _mdpCtrl.dispose();
    super.dispose();
  }

  // ── Validators ──────────────────────────────────────────────────────────────

  String? _validateNom(String? v) {
    if (v == null || v.trim().isEmpty) return 'Le nom est obligatoire.';
    if (v.trim().length < 2) return 'Le nom doit faire au moins 2 caractères.';
    return null;
  }

  String? _validatePrenom(String? v) {
    if (v == null || v.trim().isEmpty) return 'Le prénom est obligatoire.';
    if (v.trim().length < 2) {
      return 'Le prénom doit faire au moins 2 caractères.';
    }
    return null;
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'L\'adresse email est obligatoire.';
    }
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!regex.hasMatch(v.trim())) return 'Adresse email invalide.';
    return null;
  }

  String? _validateMotDePasse(String? v) {
    if (_isEdit) return null; // Pas requis en mode édition
    if (v == null || v.isEmpty) return 'Le mot de passe est obligatoire.';
    if (v.length < 8) return 'Au moins 8 caractères requis.';
    if (!v.contains(RegExp(r'[A-Za-z]'))) {
      return 'Doit contenir au moins une lettre.';
    }
    if (!v.contains(RegExp(r'[0-9]'))) {
      return 'Doit contenir au moins un chiffre.';
    }
    return null;
  }

  // ── Soumission ───────────────────────────────────────────────────────────────

  void _submit() {
    // Forcer la validation de tous les champs avant soumission
    final errNom = _nomKey.currentState?.forceValidate();
    final errPrenom = _prenomKey.currentState?.forceValidate();
    final errEmail = _emailKey.currentState?.forceValidate();
    final errMdp = _isEdit ? null : _mdpKey.currentState?.forceValidate();

    if (errNom != null ||
        errPrenom != null ||
        errEmail != null ||
        errMdp != null) {
      return;
    }

    if (_isEdit) {
      widget.onUpdate(
        MettreAJourUtilisateurRequest(
          nom: _nomCtrl.text.trim(),
          prenom: _prenomCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          telephone: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
        ),
      );
    } else {
      widget.onCreate(
        CreerUtilisateurRequest(
          nom: _nomCtrl.text.trim(),
          prenom: _prenomCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          motDePasse: _mdpCtrl.text,
          telephone: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
          role: widget.role,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // ── En-tête ──────────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: kBorderGray)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kPrimaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(_roleIcon, color: kPrimary, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEdit
                            ? 'Modifier $_roleLabel'
                            : 'Nouveau $_roleLabel',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: kTextPrimary,
                        ),
                      ),
                      if (_isEdit)
                        Text(
                          widget.utilisateur!.nomComplet,
                          style: const TextStyle(
                            fontSize: 12,
                            color: kTextSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: widget.onCancel,
                  icon: const Icon(Icons.close, color: kTextSecondary),
                  tooltip: 'Fermer',
                ),
              ],
            ),
          ),

          // ── Formulaire scrollable ─────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Prénom
                  BlurField(
                    key: _prenomKey,
                    controller: _prenomCtrl,
                    label: 'Prénom *',
                    hint: 'Ex: Jean',
                    prefixIcon: Icons.person_outline,
                    validator: _validatePrenom,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Nom
                  BlurField(
                    key: _nomKey,
                    controller: _nomCtrl,
                    label: 'Nom *',
                    hint: 'Ex: Rakoto',
                    prefixIcon: Icons.badge_outlined,
                    validator: _validateNom,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Email
                  BlurField(
                    key: _emailKey,
                    controller: _emailCtrl,
                    label: 'Adresse email *',
                    hint: 'user@example.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: _validateEmail,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // Téléphone (optionnel)
                  BlurField(
                    controller: _telCtrl,
                    label: 'Téléphone (optionnel)',
                    hint: '+261 34 ...',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (_) => null,
                    textInputAction: _isEdit
                        ? TextInputAction.done
                        : TextInputAction.next,
                  ),

                  // Mot de passe (création seulement)
                  if (!_isEdit) ...[
                    const SizedBox(height: 16),
                    BlurField(
                      key: _mdpKey,
                      controller: _mdpCtrl,
                      label: 'Mot de passe *',
                      hint: 'Min. 8 caractères, lettres + chiffres',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: _validateMotDePasse,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 8),
                    // Indicateur de complexité
                    _PasswordStrength(controller: _mdpCtrl),
                  ],

                  const SizedBox(height: 8),

                  // Info rôle
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kPrimaryLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: kPrimaryDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Rôle attribué : $_roleLabel',
                            style: const TextStyle(
                              fontSize: 13,
                              color: kPrimaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Boutons
                  BoutonPrincipal(
                    label: _isEdit
                        ? 'Enregistrer les modifications'
                        : 'Créer le compte',
                    onPressed: _submit,
                    isLoading: widget.isLoading,
                    icon: _isEdit
                        ? Icons.save_outlined
                        : Icons.person_add_outlined,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: widget.isLoading ? null : widget.onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kTextSecondary,
                        side: const BorderSide(color: kBorderGray),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Indicateur de force du mot de passe ──────────────────────────────────────────

class _PasswordStrength extends StatefulWidget {
  final TextEditingController controller;
  const _PasswordStrength({required this.controller});

  @override
  State<_PasswordStrength> createState() => _PasswordStrengthState();
}

class _PasswordStrengthState extends State<_PasswordStrength> {
  String _mdp = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (mounted) setState(() => _mdp = widget.controller.text);
    });
  }

  int get _score {
    int s = 0;
    if (_mdp.length >= 8) s++;
    if (_mdp.contains(RegExp(r'[A-Z]'))) s++;
    if (_mdp.contains(RegExp(r'[a-z]'))) s++;
    if (_mdp.contains(RegExp(r'[0-9]'))) s++;
    if (_mdp.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) s++;
    return s;
  }

  Color get _color {
    if (_score <= 1) return kDanger;
    if (_score <= 3) return kWarning;
    return kSuccess;
  }

  String get _label {
    if (_mdp.isEmpty) return '';
    if (_score <= 1) return 'Faible';
    if (_score <= 3) return 'Moyen';
    return 'Fort';
  }

  @override
  Widget build(BuildContext context) {
    if (_mdp.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _score / 5,
                backgroundColor: kBorderGray,
                valueColor: AlwaysStoppedAnimation(_color),
                minHeight: 4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _color,
            ),
          ),
        ],
      ),
    );
  }
}
