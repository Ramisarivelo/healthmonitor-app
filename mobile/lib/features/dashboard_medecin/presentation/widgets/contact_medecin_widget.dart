// ============================================================
// contact_medecin_widget.dart - Widget de contact pour le dashboard médecin
// ============================================================

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';

class ContactMedecinWidget extends StatelessWidget {
  final String? telephone;
  final String? email;
  final String? nom;
  final bool isCompact;

  const ContactMedecinWidget({
    super.key,
    this.telephone,
    this.email,
    this.nom,
    this.isCompact = false,
  });

  bool get _hasContact => telephone != null || email != null;

  @override
  Widget build(BuildContext context) {
    if (!_hasContact) {
      return const SizedBox.shrink();
    }

    if (isCompact) {
      return _buildCompact(context);
    }

    return _buildFull(context);
  }

  Widget _buildCompact(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (telephone != null)
          _ContactIconButton(
            icon: Icons.phone_rounded,
            color: Colors.green,
            tooltip: 'Appeler ${nom ?? "le médecin"}',
            onTap: () => _launchPhone(telephone!),
          ),
        if (telephone != null && email != null) const SizedBox(width: 4),
        if (email != null)
          _ContactIconButton(
            icon: Icons.email_rounded,
            color: Colors.blue,
            tooltip: 'Envoyer un email à ${nom ?? "le médecin"}',
            onTap: () => _launchEmail(email!),
          ),
      ],
    );
  }

  Widget _buildFull(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.contact_phone_rounded,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Contacter ${nom ?? "le médecin"}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (telephone != null)
                _ContactChip(
                  icon: Icons.phone_rounded,
                  label: telephone!,
                  color: Colors.green,
                  onTap: () => _launchPhone(telephone!),
                ),
              if (email != null)
                _ContactChip(
                  icon: Icons.email_rounded,
                  label: email!,
                  color: Colors.blue,
                  onTap: () => _launchEmail(email!),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _launchPhone(String numero) async {
    final uri = Uri(scheme: 'tel', path: numero);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  void _launchEmail(String adresse) async {
    final uri = Uri(scheme: 'mailto', path: adresse);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }
}

class _ContactIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _ContactIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }
}

class _ContactChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ContactChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
