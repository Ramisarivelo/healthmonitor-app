// lib/features/shared/widgets/contact_button.dart
// ✅ CORRECTION : Feedback utilisateur en cas d'échec d'ouverture

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';

class ContactButton extends StatelessWidget {
  final String? telephone;
  final String? email;
  final String? nom;
  final bool showIconOnly;
  final double iconSize;

  const ContactButton({
    super.key,
    this.telephone,
    this.email,
    this.nom,
    this.showIconOnly = false,
    this.iconSize = 20,
  });

  bool get _hasContact => telephone != null || email != null;

  @override
  Widget build(BuildContext context) {
    if (!_hasContact) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (telephone != null)
          _ContactIcon(
            icon: Icons.phone_rounded,
            color: Colors.green,
            tooltip: 'Appeler ${nom ?? "ce contact"}',
            onTap: () => _appeler(context, telephone!),
            showIconOnly: showIconOnly,
            iconSize: iconSize,
            label: 'Appeler',
          ),
        if (telephone != null && email != null) const SizedBox(width: 6),
        if (email != null)
          _ContactIcon(
            icon: Icons.email_rounded,
            color: Colors.blue,
            tooltip: 'Envoyer un email à ${nom ?? "ce contact"}',
            onTap: () => _envoyerEmail(context, email!),
            showIconOnly: showIconOnly,
            iconSize: iconSize,
            label: 'Email',
          ),
      ],
    );
  }

  Future<void> _appeler(BuildContext context, String numero) async {
    final uri = Uri(scheme: 'tel', path: numero);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible d\'ouvrir le composeur téléphonique.'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _envoyerEmail(BuildContext context, String adresse) async {
    final uri = Uri(scheme: 'mailto', path: adresse);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible d\'ouvrir l\'application email.'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }
}

class _ContactIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  final bool showIconOnly;
  final double iconSize;
  final String label;

  const _ContactIcon({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
    required this.showIconOnly,
    required this.iconSize,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    if (showIconOnly) {
      return Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: iconSize),
          ),
        ),
      );
    }

    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: iconSize * 0.8),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}

class ContactSection extends StatelessWidget {
  final String? telephone;
  final String? email;
  final String? nom;
  final String? role;

  const ContactSection({
    super.key,
    this.telephone,
    this.email,
    this.nom,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    if (telephone == null && email == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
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
                'Contacter ${nom ?? "ce contact"}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              if (role != null) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    role!,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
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
                  onTap: () => _launchPhone(context, telephone!),
                ),
              if (email != null)
                _ContactChip(
                  icon: Icons.email_rounded,
                  label: email!,
                  color: Colors.blue,
                  onTap: () => _launchEmail(context, email!),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _launchPhone(BuildContext context, String numero) async {
    final uri = Uri(scheme: 'tel', path: numero);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible d\'ouvrir le composeur téléphonique.'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _launchEmail(BuildContext context, String adresse) async {
    final uri = Uri(scheme: 'mailto', path: adresse);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible d\'ouvrir l\'application email.'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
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
