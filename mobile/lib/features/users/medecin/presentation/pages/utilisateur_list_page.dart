// ============================================================
// utilisateur_list_page.dart — Page liste générique
// Paramétrable par rôle : patient / medecin / famille / admin
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/utilisateur_bloc.dart';
import '../bloc/utilisateur_event.dart';
import '../bloc/utilisateur_state.dart';
import '../../data/models/utilisateur_model.dart';
import '../../data/repositories/utilisateur_repository.dart';
import '../widgets/user_widgets.dart';
import '../widgets/utilisateur_card.dart';
import '../widgets/utilisateur_form.dart';
import 'utilisateur_detail_page.dart';
import 'affectation_page.dart';

class UtilisateurListPage extends StatelessWidget {
  final String role; // 'patient' | 'medecin' | 'famille' | 'admin'

  const UtilisateurListPage({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final bloc = UtilisateurBloc(repository: UtilisateurRepository());
        // Charger la liste selon le rôle
        switch (role) {
          case 'patient':
            bloc.add(const ChargerPatients());
            break;
          case 'medecin':
            bloc.add(const ChargerMedecins());
            break;
          case 'famille':
            bloc.add(const ChargerFamille());
            break;
          default:
            bloc.add(
              ChargerUtilisateurs(filtres: FiltresUtilisateurs(role: role)),
            );
        }
        return bloc;
      },
      child: _UtilisateurListView(role: role),
    );
  }
}

class _UtilisateurListView extends StatefulWidget {
  final String role;
  const _UtilisateurListView({required this.role});

  @override
  State<_UtilisateurListView> createState() => _UtilisateurListViewState();
}

class _UtilisateurListViewState extends State<_UtilisateurListView> {
  UtilisateurModel? _editingUser;
  bool _showForm = false;

  // ── Infos selon rôle ─────────────────────────────────────────────────────────

  String get _titre {
    switch (widget.role) {
      case 'patient':
        return 'Patients';
      case 'medecin':
        return 'Médecins';
      case 'famille':
        return 'Proches / Famille';
      default:
        return 'Administrateurs';
    }
  }

  IconData get _icon {
    switch (widget.role) {
      case 'patient':
        return Icons.person_outline;
      case 'medecin':
        return Icons.medical_services_outlined;
      case 'famille':
        return Icons.family_restroom_outlined;
      default:
        return Icons.admin_panel_settings_outlined;
    }
  }

  String get _searchHint => 'Rechercher par nom, email…';

  String _compteurLabel(int n) {
    switch (widget.role) {
      case 'patient':
        return '$n patient${n > 1 ? 's' : ''}';
      case 'medecin':
        return '$n médecin${n > 1 ? 's' : ''}';
      case 'famille':
        return '$n proche${n > 1 ? 's' : ''}';
      default:
        return '$n admin${n > 1 ? 's' : ''}';
    }
  }

  bool get _canAffect => widget.role == 'patient';

  // ── Navigation / UI ──────────────────────────────────────────────────────────

  void _openCreate() => setState(() {
    _editingUser = null;
    _showForm = true;
  });
  void _openEdit(UtilisateurModel u) => setState(() {
    _editingUser = u;
    _showForm = true;
  });
  void _closeForm() => setState(() {
    _showForm = false;
    _editingUser = null;
  });

  void _reload() {
    switch (widget.role) {
      case 'patient':
        context.read<UtilisateurBloc>().add(const ChargerPatients());
        break;
      case 'medecin':
        context.read<UtilisateurBloc>().add(const ChargerMedecins());
        break;
      case 'famille':
        context.read<UtilisateurBloc>().add(const ChargerFamille());
        break;
      default:
        context.read<UtilisateurBloc>().add(
          ChargerUtilisateurs(filtres: FiltresUtilisateurs(role: widget.role)),
        );
    }
  }

  void _onSearch(String q) {
    context.read<UtilisateurBloc>().add(
      RechercherUtilisateurs(q, role: widget.role),
    );
  }

  void _confirmDelete(UtilisateurModel u) {
    showDialog(
      context: context,
      builder: (_) => DialogSuppression(
        titre: 'Supprimer ${u.nomComplet}',
        message:
            'Cette action est irréversible. Le compte de ${u.nomComplet} sera supprimé définitivement.',
        onConfirmer: () =>
            context.read<UtilisateurBloc>().add(SupprimerUtilisateur(u.id)),
      ),
    );
  }

  void _confirmToggle(UtilisateurModel u) {
    showDialog(
      context: context,
      builder: (_) => DialogToggleStatut(
        nomComplet: u.nomComplet,
        activer: !u.estActif,
        onConfirmer: () {
          if (u.estActif) {
            context.read<UtilisateurBloc>().add(DesactiverCompte(u.id));
          } else {
            context.read<UtilisateurBloc>().add(ActiverCompte(u.id));
          }
        },
      ),
    );
  }

  void _navigateDetail(UtilisateurModel u) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<UtilisateurBloc>(),
          child: UtilisateurDetailPage(utilisateurId: u.id, role: widget.role),
        ),
      ),
    );
  }

  void _navigateAffectation(UtilisateurModel patient) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<UtilisateurBloc>(),
              child: AffectationPage(patient: patient),
            ),
          ),
        )
        .then((_) => _reload());
  }

  // ── Handlers CRUD ────────────────────────────────────────────────────────────

  void _onCreate(CreerUtilisateurRequest req) {
    context.read<UtilisateurBloc>().add(CreerUtilisateur(req));
  }

  void _onUpdate(MettreAJourUtilisateurRequest req) {
    if (_editingUser == null) return;
    context.read<UtilisateurBloc>().add(
      MettreAJourUtilisateur(id: _editingUser!.id, request: req),
    );
  }

  // ── Listener BLoC ────────────────────────────────────────────────────────────

  void _onState(BuildContext ctx, UtilisateurState state) {
    if (state is UtilisateurCree) {
      _closeForm();
      showSuccessSnack(
        ctx,
        '${state.utilisateur.nomComplet} a été créé avec succès.',
      );
      _reload();
    } else if (state is UtilisateurMisAJour) {
      _closeForm();
      showSuccessSnack(
        ctx,
        '${state.utilisateur.nomComplet} a été mis à jour.',
      );
      _reload();
    } else if (state is UtilisateurSupprime) {
      showSuccessSnack(ctx, 'Utilisateur supprimé avec succès.');
      _reload();
    } else if (state is CompteActive) {
      showSuccessSnack(
        ctx,
        'Compte de ${state.utilisateur.nomComplet} activé.',
      );
      _reload();
    } else if (state is CompteDesactive) {
      showSuccessSnack(
        ctx,
        'Compte de ${state.utilisateur.nomComplet} désactivé.',
      );
      _reload();
    } else if (state is UtilisateurErreur) {
      showErrorSnack(ctx, state.message);
      context.read<UtilisateurBloc>().add(const ResetStatutUtilisateur());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<UtilisateurBloc, UtilisateurState>(
      listener: _onState,
      child: Scaffold(
        backgroundColor: kBackground,
        body: Row(
          children: [
            // ── Colonne liste ────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  BlocBuilder<UtilisateurBloc, UtilisateurState>(
                    builder: (context, state) {
                      int count = 0;
                      if (state is UtilisateursCharges) {
                        count = state.utilisateurs.length;
                      }
                      if (state is UtilisateurActionEnCours) {
                        count = state.utilisateurs.length;
                      }
                      return SectionHeader(
                        icon: _icon,
                        titre: 'Gestion — $_titre',
                        soustitre: _compteurLabel(count),
                        action: MediaQuery.of(context).size.width >= 700
                            ? ElevatedButton.icon(
                                onPressed: _openCreate,
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text(
                                  'Nouveau',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kPrimary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              )
                            : null,
                      );
                    },
                  ),

                  // Barre de recherche
                  SearchBarUser(hint: _searchHint, onChanged: _onSearch),

                  // Liste
                  Expanded(
                    child: BlocBuilder<UtilisateurBloc, UtilisateurState>(
                      builder: (context, state) {
                        if (state is UtilisateurChargement) {
                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: 5,
                            itemBuilder: (_, __) => const SkeletonUserCard(),
                          );
                        }

                        if (state is UtilisateurErreur) {
                          return EtatVide(
                            icon: Icons.wifi_off_outlined,
                            message: state.message,
                            labelAction: 'Réessayer',
                            onAction: _reload,
                          );
                        }

                        List<UtilisateurModel> liste = [];
                        bool actionLoading = false;

                        if (state is UtilisateursCharges) {
                          liste = state.utilisateurs;
                        }
                        if (state is UtilisateurActionEnCours) {
                          liste = state.utilisateurs;
                          actionLoading = true;
                        }

                        if (liste.isEmpty) {
                          return EtatVide(
                            icon: _icon,
                            message: 'Aucun $_titre trouvé',
                            labelAction: 'Ajouter',
                            onAction: _openCreate,
                          );
                        }

                        return Stack(
                          children: [
                            RefreshIndicator(
                              color: kPrimary,
                              onRefresh: () async {
                                _reload();
                                await Future.delayed(
                                  const Duration(milliseconds: 400),
                                );
                              },
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  100,
                                ),
                                itemCount: liste.length,
                                itemBuilder: (ctx, i) {
                                  final u = liste[i];
                                  return UtilisateurCard(
                                    utilisateur: u,
                                    onEdit: () => _openEdit(u),
                                    onDelete: () => _confirmDelete(u),
                                    onToggleStatut: () => _confirmToggle(u),
                                    onVoirDetail: () => _navigateDetail(u),
                                    onAffectation: _canAffect
                                        ? () => _navigateAffectation(u)
                                        : null,
                                  );
                                },
                              ),
                            ),
                            if (actionLoading)
                              const Positioned.fill(
                                child: ColoredBox(
                                  color: Color(0x15000000),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: kPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ── Panneau formulaire (tablette/desktop) ─────────────────────────
            if (_showForm && MediaQuery.of(context).size.width >= 700)
              Container(
                width: 380,
                decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: kBorderGray)),
                ),
                child: BlocBuilder<UtilisateurBloc, UtilisateurState>(
                  builder: (context, state) => UtilisateurForm(
                    utilisateur: _editingUser,
                    role: widget.role,
                    isLoading: state is UtilisateurActionEnCours,
                    onCreate: _onCreate,
                    onUpdate: _onUpdate,
                    onCancel: _closeForm,
                  ),
                ),
              ),
          ],
        ),

        // FAB mobile
        floatingActionButton:
            MediaQuery.of(context).size.width < 700 && !_showForm
            ? FloatingActionButton.extended(
                onPressed: _openCreate,
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: Text('Nouveau $_titre'.replaceAll('Gestion — ', '')),
              )
            : null,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_showForm && MediaQuery.of(context).size.width < 700) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openMobileSheet());
    }
  }

  void _openMobileSheet() {
    if (!mounted || !_showForm) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<UtilisateurBloc>(),
        child: DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (ctx, _) => ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: BlocBuilder<UtilisateurBloc, UtilisateurState>(
              builder: (context, state) => UtilisateurForm(
                utilisateur: _editingUser,
                role: widget.role,
                isLoading: state is UtilisateurActionEnCours,
                onCreate: _onCreate,
                onUpdate: _onUpdate,
                onCancel: () {
                  Navigator.of(ctx).pop();
                  _closeForm();
                },
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(_closeForm);
  }
}
