// ============================================================
// utilisateur_detail_page.dart — Page détail utilisateur
// Affiche infos + médecins/patients/famille affectés
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/utilisateur_bloc.dart';
import '../bloc/utilisateur_event.dart';
import '../bloc/utilisateur_state.dart';
import '../../data/models/utilisateur_model.dart';
// ✅ CORRECTION : Import manquant pour les widgets et constantes
import '../widgets/user_widgets.dart';

class UtilisateurDetailPage extends StatefulWidget {
  final String utilisateurId;
  final String role;

  const UtilisateurDetailPage({
    super.key,
    required this.utilisateurId,
    required this.role,
  });

  @override
  State<UtilisateurDetailPage> createState() => _UtilisateurDetailPageState();
}

class _UtilisateurDetailPageState extends State<UtilisateurDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<UtilisateurBloc>().add(
      ChargerDetailUtilisateur(widget.utilisateurId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ CORRECTION : kBackground est maintenant disponible via user_widgets.dart
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: kTextPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Fiche ${_titreRole(widget.role)}',
          style: const TextStyle(
            color: kTextPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: kBorderGray),
        ),
      ),
      body: BlocConsumer<UtilisateurBloc, UtilisateurState>(
        listener: (ctx, state) {
          if (state is CompteActive || state is CompteDesactive) {
            final u = state is CompteActive
                ? state.utilisateur
                : (state as CompteDesactive).utilisateur;
            showSuccessSnack(
              ctx,
              'Compte ${u.estActif ? 'activé' : 'désactivé'}.',
            );
            ctx.read<UtilisateurBloc>().add(
              ChargerDetailUtilisateur(widget.utilisateurId),
            );
          }
          if (state is UtilisateurErreur) {
            showErrorSnack(ctx, state.message);
          }
        },
        builder: (ctx, state) {
          if (state is UtilisateurChargement) {
            return const Center(
              child: CircularProgressIndicator(color: kPrimary),
            );
          }
          if (state is UtilisateurErreur) {
            return EtatVide(
              icon: Icons.error_outline,
              message: state.message,
              labelAction: 'Réessayer',
              onAction: () => ctx.read<UtilisateurBloc>().add(
                ChargerDetailUtilisateur(widget.utilisateurId),
              ),
            );
          }
          if (state is UtilisateurDetailCharge) {
            return _DetailBody(
              utilisateur: state.utilisateur,
              role: widget.role,
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  String _titreRole(String role) {
    switch (role) {
      case 'medecin':
        return 'médecin';
      case 'famille':
        return 'proche';
      case 'admin':
        return 'administrateur';
      default:
        return 'patient';
    }
  }
}

class _DetailBody extends StatelessWidget {
  final UtilisateurModel utilisateur;
  final String role;

  const _DetailBody({required this.utilisateur, required this.role});

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    const m = [
      '',
      'jan.',
      'fév.',
      'mar.',
      'avr.',
      'mai',
      'jun.',
      'jul.',
      'aoû.',
      'sep.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${dt.day} ${m[dt.month]} ${dt.year}';
  }

  Color get _roleColor {
    switch (role) {
      case 'medecin':
        return const Color(0xFF2563EB);
      case 'famille':
        return const Color(0xFF7C3AED);
      case 'admin':
        return const Color(0xFFDC2626);
      default:
        return kPrimary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Hero card ────────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_roleColor, _roleColor.withValues(alpha: 0.7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _roleColor.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    utilisateur.initiales,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        utilisateur.nomComplet,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              utilisateur.roleLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: utilisateur.estActif
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.red.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              utilisateur.estActif ? '● Actif' : '● Inactif',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Coordonnées ──────────────────────────────────────────────────────
          DetailCard(
            titre: 'Coordonnées',
            icon: Icons.contact_phone_outlined,
            children: [
              InfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: utilisateur.email,
              ),
              if (utilisateur.telephone != null &&
                  utilisateur.telephone!.isNotEmpty)
                InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: utilisateur.telephone!,
                ),
              InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Créé le',
                value: _formatDate(utilisateur.createdAt),
              ),
              if (utilisateur.derniereConnexionA != null)
                InfoRow(
                  icon: Icons.login_outlined,
                  label: 'Dernière connexion',
                  value: _formatDate(utilisateur.derniereConnexionA),
                ),
              InfoRow(
                icon: Icons.verified_outlined,
                label: 'Email vérifié',
                value: utilisateur.emailVerifie ? 'Oui ✓' : 'Non ✗',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Relations selon rôle ──────────────────────────────────────────────
          if (role == 'patient') ...[
            // Médecins du patient
            DetailCard(
              titre: 'Médecins affectés',
              icon: Icons.medical_services_outlined,
              trailing: _CountBadge(
                count: utilisateur.medecins.length,
                color: const Color(0xFF2563EB),
              ),
              children: utilisateur.medecins.isEmpty
                  ? [const _EmptyRelation(message: 'Aucun médecin affecté')]
                  : utilisateur.medecins
                        .map(
                          (m) => _RelationTile(
                            nom: m.nomComplet,
                            email: m.email,
                            icon: Icons.medical_services_outlined,
                            color: const Color(0xFF2563EB),
                          ),
                        )
                        .toList(),
            ),
            const SizedBox(height: 16),

            // Famille du patient
            DetailCard(
              titre: 'Proches / Famille',
              icon: Icons.family_restroom_outlined,
              trailing: _CountBadge(
                count: utilisateur.famille.length,
                color: const Color(0xFF7C3AED),
              ),
              children: utilisateur.famille.isEmpty
                  ? [const _EmptyRelation(message: 'Aucun proche affecté')]
                  : utilisateur.famille
                        .map(
                          (f) => _RelationTile(
                            nom: f.nomComplet,
                            email: f.email,
                            icon: Icons.family_restroom_outlined,
                            color: const Color(0xFF7C3AED),
                            subtitle: f.lienParenteLabel,
                          ),
                        )
                        .toList(),
            ),
          ],

          if (role == 'medecin') ...[
            DetailCard(
              titre: 'Patients suivis',
              icon: Icons.people_outline,
              trailing: _CountBadge(
                count: utilisateur.patients.length,
                color: kPrimary,
              ),
              children: utilisateur.patients.isEmpty
                  ? [const _EmptyRelation(message: 'Aucun patient affecté')]
                  : utilisateur.patients
                        .map(
                          (p) => _RelationTile(
                            nom: p.nomComplet,
                            email: p.email,
                            icon: Icons.person_outline,
                            color: kPrimary,
                          ),
                        )
                        .toList(),
            ),
          ],

          const SizedBox(height: 24),

          // ── Actions ──────────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: BoutonPrincipal(
                  label: utilisateur.estActif ? 'Désactiver' : 'Activer',
                  color: utilisateur.estActif ? kDanger : kSuccess,
                  icon: utilisateur.estActif
                      ? Icons.block_outlined
                      : Icons.check_circle_outline,
                  onPressed: () {
                    if (utilisateur.estActif) {
                      context.read<UtilisateurBloc>().add(
                        DesactiverCompte(utilisateur.id),
                      );
                    } else {
                      context.read<UtilisateurBloc>().add(
                        ActiverCompte(utilisateur.id),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  final Color color;
  const _CountBadge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _RelationTile extends StatelessWidget {
  final String nom;
  final String email;
  final IconData icon;
  final Color color;
  final String? subtitle;

  const _RelationTile({
    required this.nom,
    required this.email,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, size: 16, color: color),
      ),
      title: Text(
        nom,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: kTextPrimary,
        ),
      ),
      subtitle: Text(
        subtitle ?? email,
        style: const TextStyle(fontSize: 11, color: kTextSecondary),
      ),
      dense: true,
    );
  }
}

class _EmptyRelation extends StatelessWidget {
  final String message;
  const _EmptyRelation({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(color: kTextSecondary, fontSize: 13),
        ),
      ),
    );
  }
}
