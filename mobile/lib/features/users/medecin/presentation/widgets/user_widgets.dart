// ============================================================
// user_widgets.dart — Widgets partagés gestion utilisateurs
// Charte : vert médical (#16A34A) + blanc
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';

// ── Palette ────────────────────────────────────────────────────────────────────
const kPrimary = Color(0xFF16A34A);
const kPrimaryDark = Color(0xFF15803D);
const kPrimaryLight = Color(0xFFDCFCE7);
const kSuccess = Color(0xFF16A34A);
const kDanger = Color(0xFFDC2626);
const kDangerLight = Color(0xFFFEE2E2);
const kWarning = Color(0xFFF59E0B);
const kWarningLight = Color(0xFFFEF3C7);
const kTextPrimary = Color(0xFF111827);
const kTextSecondary = Color(0xFF6B7280);
const kBackground = Color(0xFFF0FDF4);
const kSurface = Colors.white;
const kBorder = Color(0xFFBBF7D0);
const kBorderGray = Color(0xFFE5E7EB);

// ── Snack Bars ─────────────────────────────────────────────────────────────────

void showSuccessSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      backgroundColor: kSuccess,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 4),
    ),
  );
}

void showErrorSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      backgroundColor: kDanger,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 5),
    ),
  );
}

// ── Champ avec validation au blur (onFocusOut) ──────────────────────────────────
/// Valide quand l'utilisateur quitte le champ, PAS sur bouton valider.

class BlurField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData prefixIcon;
  final bool isPassword;
  final bool enabled;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?) validator;
  final void Function(String)? onChanged;
  final int maxLines;

  const BlurField({
    super.key,
    required this.controller,
    required this.label,
    required this.prefixIcon,
    required this.validator,
    this.hint,
    this.isPassword = false,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.maxLines = 1,
  });

  @override
  State<BlurField> createState() => BlurFieldState();
}

class BlurFieldState extends State<BlurField> {
  String? _error;
  bool _obscure = true;
  bool _touched = false;

  void _onFocus(bool hasFocus) {
    if (!hasFocus && _touched) {
      setState(() => _error = widget.validator(widget.controller.text));
    }
  }

  void _onChange(String v) {
    _touched = true;
    if (_error != null) setState(() => _error = null);
    widget.onChanged?.call(v);
  }

  /// Appel depuis le formulaire parent pour valider avant soumission
  String? forceValidate() {
    _touched = true;
    final err = widget.validator(widget.controller.text);
    setState(() => _error = err);
    return err;
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _error != null;
    return Focus(
      onFocusChange: _onFocus,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: widget.controller,
            obscureText: widget.isPassword && _obscure,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            enabled: widget.enabled,
            maxLines: widget.isPassword ? 1 : widget.maxLines,
            onChanged: _onChange,
            style: const TextStyle(color: kTextPrimary, fontSize: 15),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.hint,
              prefixIcon: Icon(
                widget.prefixIcon,
                size: 20,
                color: hasError
                    ? kDanger
                    : (widget.enabled ? kPrimary : kTextSecondary),
              ),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: kTextSecondary,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )
                  : null,
              filled: true,
              fillColor: widget.enabled
                  ? Colors.white
                  : const Color(0xFFF9FAFB),
              errorText: _error,
              errorMaxLines: 2,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: hasError ? kDanger : kBorderGray,
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: hasError ? kDanger : kBorderGray,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: hasError ? kDanger : kPrimary,
                  width: 2,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kBorderGray),
              ),
              labelStyle: TextStyle(
                color: hasError ? kDanger : kTextSecondary,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Barre de recherche ──────────────────────────────────────────────────────────

class SearchBarUser extends StatefulWidget {
  final String hint;
  final void Function(String) onChanged;

  const SearchBarUser({super.key, required this.hint, required this.onChanged});

  @override
  State<SearchBarUser> createState() => _SearchBarUserState();
}

class _SearchBarUserState extends State<SearchBarUser> {
  final _ctrl = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _ctrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => widget.onChanged(v),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: _ctrl,
        onChanged: _onChanged,
        style: const TextStyle(fontSize: 14, color: kTextPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: const TextStyle(color: kTextSecondary, fontSize: 14),
          prefixIcon: const Icon(Icons.search, size: 20, color: kTextSecondary),
          suffixIcon: _ctrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: kTextSecondary,
                  ),
                  onPressed: () {
                    _ctrl.clear();
                    widget.onChanged('');
                    setState(() {});
                  },
                )
              : null,
          filled: true,
          fillColor: kBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kBorderGray),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kBorderGray),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}

// ── Badge statut compte ──────────────────────────────────────────────────────────

class StatutBadge extends StatelessWidget {
  final String statut;

  const StatutBadge({super.key, required this.statut});

  @override
  Widget build(BuildContext context) {
    Color bg, fg;
    String label;
    IconData icon;

    switch (statut) {
      case 'actif':
        bg = kPrimaryLight;
        fg = kPrimaryDark;
        label = 'Actif';
        icon = Icons.check_circle_outline;
        break;
      case 'suspendu':
        bg = kDangerLight;
        fg = kDanger;
        label = 'Suspendu';
        icon = Icons.block_outlined;
        break;
      default:
        bg = kWarningLight;
        fg = kWarning;
        label = 'Inactif';
        icon = Icons.hourglass_empty_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Avatar initial ───────────────────────────────────────────────────────────────

class InitialesAvatar extends StatelessWidget {
  final String initiales;
  final double radius;
  final Color bgColor;
  final Color textColor;

  const InitialesAvatar({
    super.key,
    required this.initiales,
    this.radius = 24,
    this.bgColor = kPrimaryLight,
    this.textColor = kPrimaryDark,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: bgColor,
      child: Text(
        initiales.length > 2 ? initiales.substring(0, 2) : initiales,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.65,
        ),
      ),
    );
  }
}

// ── Carte skeleton (loading) ──────────────────────────────────────────────────────

class SkeletonUserCard extends StatelessWidget {
  const SkeletonUserCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      height: 130,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorderGray),
      ),
      child: const Row(
        children: [
          _Shimmer(width: 48, height: 48, radius: 24),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Shimmer(width: 160, height: 14),
                SizedBox(height: 8),
                _Shimmer(width: 120, height: 11),
                SizedBox(height: 8),
                _Shimmer(width: 80, height: 11),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Shimmer extends StatelessWidget {
  final double width, height, radius;
  const _Shimmer({required this.width, required this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE5E7EB),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

// ── État vide ────────────────────────────────────────────────────────────────────

class EtatVide extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? labelAction;
  final VoidCallback? onAction;

  const EtatVide({
    super.key,
    required this.icon,
    required this.message,
    this.labelAction,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: kPrimary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                color: kTextSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            if (labelAction != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add, size: 18),
                label: Text(labelAction!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Dialog de confirmation suppression ───────────────────────────────────────────

class DialogSuppression extends StatelessWidget {
  final String titre;
  final String message;
  final VoidCallback onConfirmer;

  const DialogSuppression({
    super.key,
    required this.titre,
    required this.message,
    required this.onConfirmer,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kDangerLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.delete_outline, color: kDanger, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titre,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(color: kTextSecondary, fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler', style: TextStyle(color: kTextSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onConfirmer();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: kDanger,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Supprimer'),
        ),
      ],
    );
  }
}

// ── Dialog toggle statut ─────────────────────────────────────────────────────────

class DialogToggleStatut extends StatelessWidget {
  final String nomComplet;
  final bool activer; // true = activer, false = désactiver
  final VoidCallback onConfirmer;

  const DialogToggleStatut({
    super.key,
    required this.nomComplet,
    required this.activer,
    required this.onConfirmer,
  });

  @override
  Widget build(BuildContext context) {
    final color = activer ? kSuccess : kDanger;
    final bgColor = activer ? kPrimaryLight : kDangerLight;
    final icon = activer ? Icons.check_circle_outline : Icons.block_outlined;
    final titre = activer ? 'Activer le compte' : 'Désactiver le compte';
    final message = activer
        ? 'Voulez-vous activer le compte de $nomComplet ?\nIl pourra se connecter à l\'application.'
        : 'Voulez-vous désactiver le compte de $nomComplet ?\nIl ne pourra plus se connecter.';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titre,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(color: kTextSecondary, fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler', style: TextStyle(color: kTextSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onConfirmer();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(activer ? 'Activer' : 'Désactiver'),
        ),
      ],
    );
  }
}

// ── Header de section ────────────────────────────────────────────────────────────

class SectionHeader extends StatelessWidget {
  final IconData icon;
  final String titre;
  final String? soustitre;
  final Widget? action;

  const SectionHeader({
    super.key,
    required this.icon,
    required this.titre,
    this.soustitre,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kPrimaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: kPrimary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: kTextPrimary,
                  ),
                ),
                if (soustitre != null)
                  Text(
                    soustitre!,
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

// ── InfoRow pour les pages de détail ─────────────────────────────────────────────

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: kTextSecondary),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: kTextSecondary),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: kTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Carte de section (detail) ────────────────────────────────────────────────────

class DetailCard extends StatelessWidget {
  final String titre;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  const DetailCard({
    super.key,
    required this.titre,
    required this.icon,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: kPrimary),
                const SizedBox(width: 8),
                Text(
                  titre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: kTextPrimary,
                  ),
                ),
                if (trailing != null) ...[const Spacer(), trailing!],
              ],
            ),
          ),
          const Divider(height: 1, color: kBorderGray),
          ...children,
        ],
      ),
    );
  }
}

// ── Bouton d'action principal ────────────────────────────────────────────────────

class BoutonPrincipal extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Color? color;

  const BoutonPrincipal({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? kPrimary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: (color ?? kPrimary).withValues(alpha: 0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
