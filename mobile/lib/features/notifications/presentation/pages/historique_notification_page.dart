import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/models/notification_model.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';
import '../../../dashboard_medecin/presentation/bloc/dashboard_medecin_bloc.dart';
import '../../../dashboard_medecin/presentation/bloc/dashboard_medecin_event.dart';
import '../../../dashboard_medecin/presentation/pages/demandes_affectation_page.dart';
import '../../../../injection_container.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE — fournit son propre BlocProvider NotificationBloc
// ─────────────────────────────────────────────────────────────────────────────

class HistoriqueNotificationPage extends StatelessWidget {
  final String utilisateurId;

  const HistoriqueNotificationPage({super.key, required this.utilisateurId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          NotificationBloc(repository: NotificationRepository())
            ..add(LoadHistorique(utilisateurId)),
      child: _HistoriqueView(utilisateurId: utilisateurId),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE INTERNE
// ─────────────────────────────────────────────────────────────────────────────

class _HistoriqueView extends StatefulWidget {
  final String utilisateurId;
  const _HistoriqueView({required this.utilisateurId});

  @override
  State<_HistoriqueView> createState() => _HistoriqueViewState();
}

class _HistoriqueViewState extends State<_HistoriqueView> {
  // Filtre actif : null = tout afficher
  String? _filtreCanal; // 'push' | 'email' | 'sms' | 'in_app'
  bool _seulementNonLues = false;

  static const Color _teal = Color(0xFF0D9488);
  static const Color _tealDark = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDFA),
      appBar: _buildAppBar(),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (ctx, state) {
          if (state is NotificationError) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is NotificationSuccess) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: _teal,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (ctx, state) {
          if (state is NotificationLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0D9488)),
            );
          }

          if (state is HistoriqueLoaded) {
            var list = state.historiques;

            // Filtres côté client
            if (_filtreCanal != null) {
              list = list.where((n) => n.canal == _filtreCanal).toList();
            }
            if (_seulementNonLues) {
              list = list.where((n) => !n.lu).toList();
            }

            final nbNonLues = state.historiques.where((n) => !n.lu).length;

            return Column(
              children: [
                // ── Barre de filtres ───────────────────────────────────────
                _buildFiltreBar(nbNonLues),

                // ── Bouton "Tout marquer comme lu" ─────────────────────────
                if (nbNonLues > 0) _buildMarquerToutBtn(ctx),

                // ── Liste ──────────────────────────────────────────────────
                Expanded(
                  child: list.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          color: _teal,
                          onRefresh: () async => ctx
                              .read<NotificationBloc>()
                              .add(LoadHistorique(widget.utilisateurId)),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: list.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
                            itemBuilder: (ctx, i) => _NotificationCard(
                              notif: list[i],
                              utilisateurId: widget.utilisateurId,
                              onTap: () => _handleTap(ctx, list[i]),
                              onMarquerLue: () =>
                                  ctx.read<NotificationBloc>().add(
                                    MarquerNotificationLue(
                                      widget.utilisateurId,
                                      list[i].id,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          }

          return _buildEmpty();
        },
      ),
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: _tealDark,
      foregroundColor: Colors.white,
      elevation: 0,
      title: const Text(
        'Mes Notifications',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Actualiser',
          onPressed: () => context.read<NotificationBloc>().add(
            LoadHistorique(widget.utilisateurId),
          ),
        ),
      ],
    );
  }

  // ── Barre de filtres ────────────────────────────────────────────────────────

  Widget _buildFiltreBar(int nbNonLues) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          // Ligne 1 : Non lues + canaux
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Toggle non lues
                _FiltreChip(
                  label: nbNonLues > 0 ? 'Non lues ($nbNonLues)' : 'Non lues',
                  selected: _seulementNonLues,
                  color: _teal,
                  icon: Icons.mark_email_unread_rounded,
                  onTap: () =>
                      setState(() => _seulementNonLues = !_seulementNonLues),
                ),
                const SizedBox(width: 8),

                // Filtres canal
                _FiltreChip(
                  label: 'Tous',
                  selected: _filtreCanal == null,
                  color: Colors.blueGrey,
                  icon: Icons.all_inbox_rounded,
                  onTap: () => setState(() => _filtreCanal = null),
                ),
                const SizedBox(width: 8),
                _FiltreChip(
                  label: 'Push',
                  selected: _filtreCanal == 'push',
                  color: Colors.deepPurple,
                  icon: Icons.notifications_rounded,
                  onTap: () => setState(() => _filtreCanal = 'push'),
                ),
                const SizedBox(width: 8),
                _FiltreChip(
                  label: 'Email',
                  selected: _filtreCanal == 'email',
                  color: Colors.blue,
                  icon: Icons.email_rounded,
                  onTap: () => setState(() => _filtreCanal = 'email'),
                ),
                const SizedBox(width: 8),
                _FiltreChip(
                  label: 'SMS',
                  selected: _filtreCanal == 'sms',
                  color: Colors.green,
                  icon: Icons.sms_rounded,
                  onTap: () => setState(() => _filtreCanal = 'sms'),
                ),
                const SizedBox(width: 8),
                _FiltreChip(
                  label: 'In-app',
                  selected: _filtreCanal == 'in_app',
                  color: _teal,
                  icon: Icons.app_registration_rounded,
                  onTap: () => setState(() => _filtreCanal = 'in_app'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarquerToutBtn(BuildContext ctx) {
    return Container(
      color: const Color(0xFFF0FDFA),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton.icon(
            onPressed: () => ctx.read<NotificationBloc>().add(
              MarquerToutesLues(widget.utilisateurId),
            ),
            icon: const Icon(Icons.done_all_rounded, size: 16),
            label: const Text(
              'Tout marquer comme lu',
              style: TextStyle(fontSize: 12),
            ),
            style: TextButton.styleFrom(foregroundColor: _teal),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 72,
            color: Colors.teal.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune notification',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vous êtes à jour !',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ── Tap sur une notification ────────────────────────────────────────────────

  void _handleTap(BuildContext ctx, HistoriqueNotification notif) {
    // Marquer comme lu si pas encore fait
    if (!notif.lu) {
      ctx.read<NotificationBloc>().add(
        MarquerNotificationLue(widget.utilisateurId, notif.id),
      );
    }

    // Navigation contextuelle selon le type/titre de la notification
    final titre = notif.titre.toLowerCase();
    final corps = notif.corps.toLowerCase();

    final estDemande =
        titre.contains('affectation') ||
        titre.contains('demande') ||
        corps.contains('affectation') ||
        corps.contains('demande de suivi');

    if (estDemande) {
      // → Page des demandes d'affectation (médecin)
      Navigator.push(
        ctx,
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) =>
                sl<DashboardMedecinBloc>()
                  ..add(const LoadDemandesAffectation()),
            child: const DemandesAffectationPage(),
          ),
        ),
      );
    } else {
      // → Détail de la notification dans un bottom sheet
      _showDetailSheet(ctx, notif);
    }
  }

  void _showDetailSheet(BuildContext ctx, HistoriqueNotification notif) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _NotificationDetailSheet(notif: notif),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CARD D'UNE NOTIFICATION
// ─────────────────────────────────────────────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  final HistoriqueNotification notif;
  final String utilisateurId;
  final VoidCallback onTap;
  final VoidCallback onMarquerLue;

  const _NotificationCard({
    required this.notif,
    required this.utilisateurId,
    required this.onTap,
    required this.onMarquerLue,
  });

  static const Color _teal = Color(0xFF0D9488);

  IconData get _canalIcon {
    switch (notif.canal) {
      case 'email':
        return Icons.email_rounded;
      case 'sms':
        return Icons.sms_rounded;
      case 'in_app':
        return Icons.app_registration_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get _canalColor {
    switch (notif.canal) {
      case 'email':
        return Colors.blue;
      case 'sms':
        return Colors.green;
      case 'in_app':
        return _teal;
      default:
        return Colors.deepPurple;
    }
  }

  /// Détecter si c'est une notification d'affectation
  bool get _estDemande {
    final t = notif.titre.toLowerCase();
    final c = notif.corps.toLowerCase();
    return t.contains('affectation') ||
        t.contains('demande') ||
        c.contains('affectation') ||
        c.contains('demande de suivi');
  }

  @override
  Widget build(BuildContext context) {
    final date = notif.createdAt.toLocal();
    final dateStr = _formatDate(date);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notif.lu ? Colors.white : const Color(0xFFF0FDFA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: notif.lu
                ? const Color(0xFFE5E7EB)
                : _teal.withValues(alpha: 0.25),
            width: notif.lu ? 1 : 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône canal
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _canalColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_canalIcon, color: _canalColor, size: 20),
            ),
            const SizedBox(width: 12),

            // Contenu
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.titre,
                          style: TextStyle(
                            fontWeight: notif.lu
                                ? FontWeight.w500
                                : FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Point non lu
                      if (!notif.lu)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: _teal,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notif.corps,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Date
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textTertiary,
                        ),
                      ),

                      Row(
                        children: [
                          // Badge statut échec
                          if (notif.statut == 'echec')
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.dangerLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Échec',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                          // Badge "Demande" si notification d'affectation
                          if (_estDemande) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _teal.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Affectation →',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _teal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],

                          // Bouton marquer lu
                          if (!notif.lu) ...[
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: onMarquerLue,
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.all(3),
                                child: Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: _teal,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return "À l'instant";
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  BOTTOM SHEET DÉTAIL NOTIFICATION
// ─────────────────────────────────────────────────────────────────────────────

class _NotificationDetailSheet extends StatelessWidget {
  final HistoriqueNotification notif;

  const _NotificationDetailSheet({required this.notif});

  @override
  Widget build(BuildContext context) {
    final date = notif.createdAt.toLocal();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
        ' à ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: MediaQuery.of(context).viewInsets + const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Titre
          Text(
            notif.titre,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),

          // Meta
          Row(
            children: [
              _MetaChip(
                label: notif.canal.toUpperCase(),
                color: Colors.blueGrey,
              ),
              const SizedBox(width: 8),
              _MetaChip(
                label: _statutLabel(notif.statut),
                color: notif.statut == 'echec'
                    ? AppColors.danger
                    : notif.lu
                    ? AppColors.textTertiary
                    : const Color(0xFF0D9488),
              ),
              const SizedBox(width: 8),
              Text(
                dateStr,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const Divider(height: 24),

          // Corps
          Text(
            notif.corps,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.6,
            ),
          ),

          // Erreur si échec
          if (notif.erreur != null && notif.erreur!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.danger,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notif.erreur!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _statutLabel(String s) {
    switch (s) {
      case 'en_attente':
        return 'En attente';
      case 'envoye':
        return 'Envoyé';
      case 'echec':
        return 'Échec';
      case 'lu':
        return 'Lu';
      default:
        return s;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  WIDGETS ATOMIQUES
// ─────────────────────────────────────────────────────────────────────────────

class _FiltreChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _FiltreChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : const Color(0xFFD1D5DB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: selected ? color : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: selected ? color : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
