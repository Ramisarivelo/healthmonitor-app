import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../notifications/presentation/pages/configuration_page.dart';

class ParametresFamillePage extends StatelessWidget {
  final UserModel user;

  // ── CORRECTIF : Suppression du paramètre token ────────────────────────────
  const ParametresFamillePage({super.key, required this.user});

  static const Color _famillePrimary = AppColors.primary;
  static const Color _familleLight = AppColors.primaryContainer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: _famillePrimary,
        foregroundColor: Colors.white,
        title: const Text(
          'Paramètres',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Infos compte
          _section('Mon compte', [
            _tile(
              context,
              Icons.person_outline_rounded,
              'Informations personnelles',
              'Nom, email, téléphone',
              onTap: () {},
            ),
            _tile(
              context,
              Icons.lock_outline_rounded,
              'Changer le mot de passe',
              'Sécuriser votre compte',
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 16),

          // Notifications
          _section('Notifications', [
            _tile(
              context,
              Icons.notifications_active_outlined,
              'Configuration des alertes',
              'Email, SMS, push notifications',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ConfigurationNotificationPage(),
                ),
              ),
            ),
            _tile(
              context,
              Icons.volume_up_outlined,
              'Sons d\'alerte',
              'Configurer les sonneries d\'urgence',
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 16),

          // Confidentialité
          _section('Confidentialité', [
            _tile(
              context,
              Icons.security_outlined,
              'Confidentialité',
              'Données partagées avec la famille',
              onTap: () {},
            ),
            _tile(
              context,
              Icons.link_off_rounded,
              'Gérer les liens famille',
              'Ajouter ou supprimer des proches',
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 16),

          // À propos
          _section('À propos', [
            _tile(
              context,
              Icons.info_outline_rounded,
              'À propos de HealthMonitor',
              'Version 1.0.0',
              onTap: () {},
            ),
            _tile(
              context,
              Icons.help_outline_rounded,
              'Aide & Support',
              'FAQ et contact support',
              onTap: () {},
            ),
          ]),
          const SizedBox(height: 24),

          // Infos rôle famille
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _familleLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _famillePrimary.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: _famillePrimary,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Compte Famille',
                      style: TextStyle(
                        color: _famillePrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'En tant que membre famille, vous pouvez surveiller l\'état de santé de vos proches mais ne pouvez pas modifier leurs données médicales.',
                  style: TextStyle(
                    color: _famillePrimary.withValues(alpha: 0.8),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String titre, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            titre,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.grey,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: items.asMap().entries.map((e) {
              return Column(
                children: [
                  e.value,
                  if (e.key < items.length - 1)
                    Divider(
                      height: 1,
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String titre,
    String sousTitre, {
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _familleLight,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _famillePrimary, size: 20),
      ),
      title: Text(titre, style: const TextStyle(fontSize: 14)),
      subtitle: Text(
        sousTitre,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}
