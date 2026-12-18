import 'package:flutter/material.dart';
import '../../data/models/medecin_model.dart';

// ─────────────────────────────────────────────────────────────────
// Constantes de couleur alignées avec la charte HealthMonitor
// ─────────────────────────────────────────────────────────────────
const _kPrimary = Color(0xFF2D9CDB);
const _kBackground = Color(0xFFF8FAFC);
const _kTextPrimary = Color(0xFF1F2937);
const _kDanger = Color(0xFFEF4444);
const _kBorderColor = Color(0xFFE5E7EB);

/// Champ de formulaire avec validation au moment du focus-out (onBlur)
class _BlurValidatedField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?) validator;

  final TextInputAction textInputAction;
  final bool enabled;

  const _BlurValidatedField({
    super.key,
    required this.controller,
    required this.label,
    required this.prefixIcon,
    required this.validator,
    this.hint,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
  });

  @override
  State<_BlurValidatedField> createState() => _BlurValidatedFieldState();
}

class _BlurValidatedFieldState extends State<_BlurValidatedField> {
  String? _errorText;
  bool _obscure = true;
  bool _hasBeenTouched = false;

  void _onFocusChange(bool hasFocus) {
    if (!hasFocus && _hasBeenTouched) {
      setState(() {
        _errorText = widget.validator(widget.controller.text);
      });
    }
  }

  void _onChanged(String value) {
    _hasBeenTouched = true;
    // Effacer l'erreur dès que l'utilisateur retape
    if (_errorText != null) {
      setState(() => _errorText = null);
    }
  }

  /// Appel externe pour forcer la validation (ex: soumission du form)
  String? validate() {
    _hasBeenTouched = true;
    final err = widget.validator(widget.controller.text);
    setState(() => _errorText = err);
    return err;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: _onFocusChange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: widget.controller,
            obscureText: widget.isPassword && _obscure,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            enabled: widget.enabled,
            onChanged: _onChanged,
            style: const TextStyle(color: _kTextPrimary, fontSize: 15),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.hint,
              prefixIcon: Icon(
                widget.prefixIcon,
                size: 20,
                color: _errorText != null ? _kDanger : _kPrimary,
              ),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: Colors.grey[500],
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )
                  : null,
              labelStyle: TextStyle(
                color: _errorText != null ? _kDanger : const Color(0xFF6B7280),
                fontSize: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: _errorText != null ? _kDanger : _kBorderColor,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: _errorText != null ? _kDanger : _kPrimary,
                  width: 2,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: _kBorderColor.withValues(alpha: 0.5),
                ),
              ),
              filled: true,
              fillColor: widget.enabled
                  ? Colors.white
                  : const Color(0xFFF3F4F6),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              errorText: null, // On gère l'erreur manuellement en dessous
            ),
          ),
          // Message d'erreur personnalisé (apparaît après blur)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _errorText != null
                ? Padding(
                    padding: const EdgeInsets.only(top: 4, left: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 13,
                          color: _kDanger,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _errorText!,
                            style: const TextStyle(
                              color: _kDanger,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// Formulaire de création / édition d'un médecin
class MedecinForm extends StatefulWidget {
  final MedecinModel? medecin; // null = création
  final bool isLoading;
  final void Function(CreateMedecinRequest) onCreate;
  final void Function(UpdateMedecinRequest) onUpdate;
  final VoidCallback onCancel;

  const MedecinForm({
    super.key,
    this.medecin,
    required this.isLoading,
    required this.onCreate,
    required this.onUpdate,
    required this.onCancel,
  });

  @override
  State<MedecinForm> createState() => _MedecinFormState();
}

class _MedecinFormState extends State<MedecinForm> {
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _pwdConfirmCtrl = TextEditingController();

  final _nomKey = GlobalKey<_BlurValidatedFieldState>();
  final _prenomKey = GlobalKey<_BlurValidatedFieldState>();
  final _emailKey = GlobalKey<_BlurValidatedFieldState>();
  final _telKey = GlobalKey<_BlurValidatedFieldState>();
  final _pwdKey = GlobalKey<_BlurValidatedFieldState>();
  final _pwdConfirmKey = GlobalKey<_BlurValidatedFieldState>();

  bool get _isEdit => widget.medecin != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final m = widget.medecin!;
      _nomCtrl.text = m.nom;
      _prenomCtrl.text = m.prenom;
      _emailCtrl.text = m.email;
      _telCtrl.text = m.telephone ?? '';
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _pwdCtrl.dispose();
    _pwdConfirmCtrl.dispose();
    super.dispose();
  }

  // ── Validators ────────────────────────────────────────────────
  String? _validateNom(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Le nom est requis' : null;

  String? _validatePrenom(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Le prénom est requis' : null;

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'L\'email est requis';
    final emailReg = RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,}$');
    if (!emailReg.hasMatch(v.trim())) return 'Format d\'email invalide';
    return null;
  }

  String? _validateTel(String? v) {
    if (v == null || v.trim().isEmpty) return null; // optionnel
    final telReg = RegExp(r'^\+?[0-9\s\-]{8,15}$');
    if (!telReg.hasMatch(v.trim())) return 'Numéro de téléphone invalide';
    return null;
  }

  String? _validatePwd(String? v) {
    if (!_isEdit && (v == null || v.isEmpty)) {
      return 'Le mot de passe est requis';
    }
    if (v != null && v.isNotEmpty && v.length < 8) {
      return 'Minimum 8 caractères requis';
    }
    return null;
  }

  String? _validatePwdConfirm(String? v) {
    if (!_isEdit && (v == null || v.isEmpty)) {
      return 'La confirmation est requise';
    }
    if (_pwdCtrl.text.isNotEmpty && v != _pwdCtrl.text) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }

  // ── Soumission ────────────────────────────────────────────────
  void _submit() {
    // Valider tous les champs au clic du bouton
    final nomErr = _nomKey.currentState?.validate();
    final prenomErr = _prenomKey.currentState?.validate();
    final emailErr = _emailKey.currentState?.validate();
    final telErr = _telKey.currentState?.validate();
    final pwdErr = _isEdit ? null : _pwdKey.currentState?.validate();
    final pwdConfirmErr = _isEdit
        ? null
        : _pwdConfirmKey.currentState?.validate();

    final hasErrors = [
      nomErr,
      prenomErr,
      emailErr,
      telErr,
      pwdErr,
      pwdConfirmErr,
    ].any((e) => e != null);

    if (hasErrors) return;

    if (_isEdit) {
      widget.onUpdate(
        UpdateMedecinRequest(
          nom: _nomCtrl.text.trim(),
          prenom: _prenomCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          telephone: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
        ),
      );
    } else {
      widget.onCreate(
        CreateMedecinRequest(
          nom: _nomCtrl.text.trim(),
          prenom: _prenomCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          motDePasse: _pwdCtrl.text,
          motDePasseConfirmation: _pwdConfirmCtrl.text,
          telephone: _telCtrl.text.trim().isEmpty ? null : _telCtrl.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: _kBorderColor)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _kPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.medical_services_outlined,
                    color: _kPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEdit ? 'Modifier le médecin' : 'Nouveau médecin',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: _kTextPrimary,
                        ),
                      ),
                      Text(
                        _isEdit
                            ? 'Mise à jour des informations'
                            : 'Créer un compte médecin',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                  onPressed: widget.isLoading ? null : widget.onCancel,
                ),
              ],
            ),
          ),

          // Corps du formulaire
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Section identité
                  const _SectionLabel(label: 'Identité'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BlurValidatedField(
                          key: _prenomKey,
                          controller: _prenomCtrl,
                          label: 'Prénom *',
                          hint: 'Jean',
                          prefixIcon: Icons.person_outline,
                          validator: _validatePrenom,
                          textInputAction: TextInputAction.next,
                          enabled: !widget.isLoading,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _BlurValidatedField(
                          key: _nomKey,
                          controller: _nomCtrl,
                          label: 'Nom *',
                          hint: 'Dupont',
                          prefixIcon: Icons.person_outline,
                          validator: _validateNom,
                          textInputAction: TextInputAction.next,
                          enabled: !widget.isLoading,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Section contact
                  const _SectionLabel(label: 'Contact'),
                  const SizedBox(height: 12),
                  _BlurValidatedField(
                    key: _emailKey,
                    controller: _emailCtrl,
                    label: 'Adresse e-mail *',
                    hint: 'user@example.com',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: _validateEmail,
                    textInputAction: TextInputAction.next,
                    enabled: !widget.isLoading,
                  ),
                  const SizedBox(height: 16),
                  _BlurValidatedField(
                    key: _telKey,
                    controller: _telCtrl,
                    label: 'Téléphone (optionnel)',
                    hint: '+261 XX XX XXX XX',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: _validateTel,
                    textInputAction: TextInputAction.next,
                    enabled: !widget.isLoading,
                  ),

                  // Section mot de passe (création uniquement)
                  if (!_isEdit) ...[
                    const SizedBox(height: 20),
                    const _SectionLabel(label: 'Sécurité'),
                    const SizedBox(height: 12),
                    _BlurValidatedField(
                      key: _pwdKey,
                      controller: _pwdCtrl,
                      label: 'Mot de passe *',
                      hint: 'Min. 8 caractères',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: _validatePwd,
                      textInputAction: TextInputAction.next,
                      enabled: !widget.isLoading,
                    ),
                    const SizedBox(height: 16),
                    _BlurValidatedField(
                      key: _pwdConfirmKey,
                      controller: _pwdConfirmCtrl,
                      label: 'Confirmation *',
                      hint: 'Répétez le mot de passe',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: _validatePwdConfirm,
                      textInputAction: TextInputAction.done,
                      enabled: !widget.isLoading,
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),

          // Boutons d'action
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: _kBorderColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.isLoading ? null : widget.onCancel,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _kBorderColor, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Annuler',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: widget.isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: widget.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isEdit ? Icons.save_outlined : Icons.add,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isEdit ? 'Enregistrer' : 'Créer le médecin',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: _kPrimary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _kPrimary,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}
