import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/medecin_bloc.dart';
import '../bloc/medecin_event.dart';
import '../bloc/medecin_state.dart';
import '../../data/models/medecin_model.dart';
import '../../data/repositories/medecin_repository.dart';
import '../widgets/medecin_card.dart';
import '../widgets/medecin_form.dart';
import 'medecin_detail_page.dart';

// ─── Charte couleur ──────────────────────────────────────────────────────────
const _kPrimary = Color(0xFF2D9CDB);
const _kSuccess = Color(0xFF27AE60);
const _kDanger = Color(0xFFEF4444);
const _kTextPrimary = Color(0xFF1F2937);
const _kBackground = Color(0xFFF8FAFC);
const _kBorderColor = Color(0xFFE5E7EB);

/// Page principale : liste + drawer de formulaire
class MedecinListPage extends StatelessWidget {
  const MedecinListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          MedecinBloc(repository: MedecinRepository())
            ..add(const LoadMedecins()),
      child: const _MedecinListView(),
    );
  }
}

class _MedecinListView extends StatefulWidget {
  const _MedecinListView();

  @override
  State<_MedecinListView> createState() => _MedecinListViewState();
}

class _MedecinListViewState extends State<_MedecinListView> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  MedecinModel? _editingMedecin;
  bool _showForm = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  // ── Navigation / UI ───────────────────────────────────────────

  void _openCreateForm() {
    setState(() {
      _editingMedecin = null;
      _showForm = true;
    });
    if (MediaQuery.of(context).size.width < 700) {
      _openMobileForm();
    }
  }

  void _openEditForm(MedecinModel medecin) {
    setState(() {
      _editingMedecin = medecin;
      _showForm = true;
    });
    if (MediaQuery.of(context).size.width < 700) {
      _openMobileForm();
    }
  }

  void _closeForm() {
    setState(() {
      _showForm = false;
      _editingMedecin = null;
    });
  }

  void _onSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      context.read<MedecinBloc>().add(SearchMedecins(query));
    });
  }

  void _navigateToDetail(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<MedecinBloc>(),
          child: MedecinDetailPage(medecinId: id),
        ),
      ),
    );
  }

  // ── Actions CRUD ──────────────────────────────────────────────

  void _onCreate(CreateMedecinRequest request) {
    context.read<MedecinBloc>().add(CreateMedecin(request));
  }

  void _onUpdate(UpdateMedecinRequest request) {
    if (_editingMedecin == null) return;
    context.read<MedecinBloc>().add(
      UpdateMedecin(id: _editingMedecin!.id, request: request),
    );
  }

  void _onDelete(MedecinModel medecin) {
    showDialog(
      context: context,
      builder: (_) => DeleteMedecinDialog(
        medecin: medecin,
        onConfirm: () =>
            context.read<MedecinBloc>().add(DeleteMedecin(medecin.id)),
      ),
    );
  }

  void _onToggleStatut(MedecinModel medecin) {
    showDialog(
      context: context,
      builder: (_) => ToggleStatutMedecinDialog(
        medecin: medecin,
        onConfirm: () => context.read<MedecinBloc>().add(
          ToggleStatutMedecin(id: medecin.id, activer: !medecin.estActif),
        ),
      ),
    );
  }

  // ── SnackBars ─────────────────────────────────────────────────

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: _kSuccess,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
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
        backgroundColor: _kDanger,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MedecinBloc, MedecinState>(
      listener: (context, state) {
        if (state is MedecinCreated) {
          _closeForm();
          _showSuccess(
            'Dr. ${state.medecin.nomComplet} a été créé avec succès.',
          );
          context.read<MedecinBloc>().add(const LoadMedecins());
        } else if (state is MedecinUpdated) {
          _closeForm();
          _showSuccess(
            'Les informations de Dr. ${state.medecin.nomComplet} ont été mises à jour.',
          );
          context.read<MedecinBloc>().add(const LoadMedecins());
        } else if (state is MedecinDeleted) {
          _showSuccess('Le médecin a été supprimé avec succès.');
          context.read<MedecinBloc>().add(const LoadMedecins());
        } else if (state is MedecinStatutChanged) {
          final action = state.medecin.estActif ? 'activé' : 'désactivé';
          _showSuccess(
            'Le compte de Dr. ${state.medecin.nomComplet} a été $action.',
          );
          context.read<MedecinBloc>().add(const LoadMedecins());
        } else if (state is MedecinError) {
          _showError(state.message);
          if (_showForm) {
            // Ne pas fermer le formulaire en cas d'erreur
            context.read<MedecinBloc>().add(const ResetMedecinStatus());
          } else {
            context.read<MedecinBloc>().add(const LoadMedecins());
          }
        }
      },
      child: Scaffold(
        backgroundColor: _kBackground,
        body: Row(
          children: [
            // ── Liste principale ──────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(onAdd: _openCreateForm),
                  _SearchBar(controller: _searchCtrl, onChanged: _onSearch),
                  Expanded(
                    child: BlocBuilder<MedecinBloc, MedecinState>(
                      builder: (context, state) {
                        if (state is MedecinLoading) {
                          return const _LoadingView();
                        }
                        if (state is MedecinError &&
                            state is! MedecinActionLoading) {
                          return _EmptyView(
                            icon: Icons.wifi_off_outlined,
                            message: state.message,
                            action: 'Réessayer',
                            onAction: () => context.read<MedecinBloc>().add(
                              const LoadMedecins(),
                            ),
                          );
                        }

                        List<MedecinModel> medecins = [];
                        bool isActionLoading = false;

                        if (state is MedecinsLoaded) {
                          medecins = state.medecins;
                        } else if (state is MedecinActionLoading) {
                          medecins = state.medecins;
                          isActionLoading = true;
                        }

                        if (medecins.isEmpty) {
                          return _EmptyView(
                            icon: Icons.medical_services_outlined,
                            message: 'Aucun médecin trouvé',
                            action: 'Ajouter un médecin',
                            onAction: _openCreateForm,
                          );
                        }

                        return Stack(
                          children: [
                            RefreshIndicator(
                              color: _kPrimary,
                              onRefresh: () async {
                                context.read<MedecinBloc>().add(
                                  const LoadMedecins(),
                                );
                                await Future.delayed(
                                  const Duration(milliseconds: 300),
                                );
                              },
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  100,
                                ),
                                itemCount: medecins.length,
                                itemBuilder: (ctx, i) => MedecinCard(
                                  medecin: medecins[i],
                                  onEdit: () => _openEditForm(medecins[i]),
                                  onDelete: () => _onDelete(medecins[i]),
                                  onToggleStatut: () =>
                                      _onToggleStatut(medecins[i]),
                                  onViewDetail: () =>
                                      _navigateToDetail(ctx, medecins[i].id),
                                ),
                              ),
                            ),
                            if (isActionLoading)
                              const Positioned.fill(
                                child: ColoredBox(
                                  color: Color(0x22FFFFFF),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _kPrimary,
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

            // ── Formulaire (panneau latéral sur tablette/web, bottom sheet sur mobile) ──
            if (_showForm)
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOut,
                width: MediaQuery.of(context).size.width < 700
                    ? 0 // géré via bottom sheet sur mobile
                    : 380,
                child: MediaQuery.of(context).size.width < 700
                    ? null
                    : Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(color: _kBorderColor),
                          ),
                        ),
                        child: BlocBuilder<MedecinBloc, MedecinState>(
                          builder: (context, state) {
                            final isLoading = state is MedecinActionLoading;
                            return MedecinForm(
                              medecin: _editingMedecin,
                              isLoading: isLoading,
                              onCreate: _onCreate,
                              onUpdate: _onUpdate,
                              onCancel: _closeForm,
                            );
                          },
                        ),
                      ),
              ),
          ],
        ),

        // FAB sur mobile
        floatingActionButton:
            MediaQuery.of(context).size.width < 700 && !_showForm
            ? FloatingActionButton.extended(
                onPressed: _openCreateForm,
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: const Text(
                  'Nouveau médecin',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              )
            : null,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  void _openMobileForm() {
    if (!mounted || !_showForm) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<MedecinBloc>(),
        child: DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (ctx, scrollCtrl) => ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: BlocBuilder<MedecinBloc, MedecinState>(
              builder: (context, state) {
                final isLoading = state is MedecinActionLoading;
                return MedecinForm(
                  medecin: _editingMedecin,
                  isLoading: isLoading,
                  onCreate: _onCreate,
                  onUpdate: _onUpdate,
                  onCancel: () {
                    Navigator.of(ctx).pop();
                    _closeForm();
                  },
                );
              },
            ),
          ),
        ),
      ),
    ).whenComplete(_closeForm);
  }
}

// ─── Widgets de support ───────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onAdd;

  const _Header({required this.onAdd});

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
                const Text(
                  'Gestion des Médecins',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kTextPrimary,
                  ),
                ),
                BlocBuilder<MedecinBloc, MedecinState>(
                  builder: (context, state) {
                    int count = 0;
                    if (state is MedecinsLoaded) count = state.medecins.length;
                    if (state is MedecinActionLoading) {
                      count = state.medecins.length;
                    }
                    return Text(
                      '$count médecin${count > 1 ? 's' : ''} enregistré${count > 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          // Bouton ajouter (visible sur tablette/desktop uniquement, sinon FAB)
          if (MediaQuery.of(context).size.width >= 700)
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'Nouveau',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onChanged;

  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: _kTextPrimary),
        decoration: InputDecoration(
          hintText: 'Rechercher par nom, email…',
          hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: Color(0xFF9CA3AF),
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: Color(0xFF9CA3AF),
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: _kBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kBorderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kBorderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kPrimary, width: 1.5),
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

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (_, i) => _SkeletonCard(index: i),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  final int index;
  const _SkeletonCard({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      height: 140,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorderColor),
      ),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Shimmer(width: 48, height: 48, radius: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Shimmer(width: 160, height: 14),
                      SizedBox(height: 6),
                      _Shimmer(width: 120, height: 11),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            _Shimmer(width: double.infinity, height: 36),
          ],
        ),
      ),
    );
  }
}

class _Shimmer extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _Shimmer({required this.width, required this.height, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onAction;

  const _EmptyView({
    required this.icon,
    required this.message,
    required this.action,
    required this.onAction,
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
                color: _kPrimary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: _kPrimary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add, size: 18),
              label: Text(action),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
