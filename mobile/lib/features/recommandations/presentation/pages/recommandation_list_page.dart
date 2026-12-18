import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/recommandation_entity.dart';
import '../../domain/repositories/i_recommandation_repository.dart'; // ← IMPORT AJOUTÉ
import '../bloc/recommandation_bloc.dart';
import '../bloc/recommandation_event.dart';
import '../bloc/recommandation_state.dart';
import '../widgets/recommandation_card.dart';
import 'recommandation_detail_page.dart';
import 'recommandation_form_page.dart';
import '../../../../injection_container.dart';

class RecommandationListPage extends StatelessWidget {
  final bool isMedecin;
  final String? patientId;

  const RecommandationListPage({
    super.key,
    this.isMedecin = false,
    this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RecommandationBloc(
        repository: sl<IRecommandationRepository>(),
        isMedecin: isMedecin,
      )..add(const LoadRecommandations()),
      child: _RecommandationListView(
        isMedecin: isMedecin,
        patientId: patientId,
      ),
    );
  }
}

class _RecommandationListView extends StatefulWidget {
  final bool isMedecin;
  final String? patientId;

  const _RecommandationListView({required this.isMedecin, this.patientId});

  @override
  State<_RecommandationListView> createState() =>
      _RecommandationListViewState();
}

class _RecommandationListViewState extends State<_RecommandationListView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  Timer? _debounce;

  // Filtres
  String? _filtreStatut;
  String? _filtreType;
  String? _filtrePriorite;
  bool _activesSeulement = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadRecommandations();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) {
      final actives = _tabController.index == 0;
      setState(() => _activesSeulement = actives);
      _loadRecommandations();
    }
  }

  void _loadRecommandations() {
    context.read<RecommandationBloc>().add(
      LoadRecommandations(
        statut: _filtreStatut,
        type: _filtreType,
        priorite: _filtrePriorite,
        patientId: widget.patientId,
        activesSeulement: _activesSeulement,
      ),
    );
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      // Recherche côté client (peut être étendue avec paramètre backend)
      setState(() {});
    });
  }

  List<RecommandationEntity> _filterList(List<RecommandationEntity> list) {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) return list;
    return list.where((r) {
      return r.titre.toLowerCase().contains(query) ||
          r.description.toLowerCase().contains(query) ||
          (r.medecin?.nomComplet.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: BlocConsumer<RecommandationBloc, RecommandationState>(
        listener: (context, state) {
          if (state is RecommandationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is RecommandationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is RecommandationLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is RecommandationListLoaded) {
            final filtered = _filterList(state.recommandations);
            final totalActives = state.totalActives ?? 0;

            return Column(
              children: [
                // ── Barre de recherche ──────────────────────────────────────
                _buildSearchBar(),

                // ── Compteur et filtres rapides ─────────────────────────────
                _buildHeaderStats(filtered.length, totalActives),

                // ── Filtres déroulants ──────────────────────────────────────
                _buildFilterChips(),

                // ── Liste ──────────────────────────────────────────────────────
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: () async {
                            _loadRecommandations();
                          },
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filtered.length,
                            itemBuilder: (ctx, i) => RecommandationCard(
                              recommandation: filtered[i],
                              onTap: () =>
                                  _navigateToDetail(context, filtered[i].id),
                              onLongPress: () =>
                                  _showActionMenu(context, filtered[i]),
                            ),
                          ),
                        ),
                ),
              ],
            );
          }

          return const Center(child: Text('Aucune recommandation.'));
        },
      ),
      floatingActionButton: widget.isMedecin
          ? FloatingActionButton.extended(
              onPressed: () => _navigateToForm(context),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nouvelle recommandation'),
            )
          : null,
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isMedecin ? 'Mes recommandations' : 'Recommandations',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (!widget.isMedecin)
            const Text(
              'Reçues de votre médecin',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'Actives'),
            Tab(text: 'Historique'),
          ],
        ),
      ),
    );
  }

  // ── Search Bar ───────────────────────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Rechercher…',
          hintStyle: const TextStyle(
            color: AppColors.textTertiary,
            fontSize: 14,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.textTertiary,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
        ),
      ),
    );
  }

  // ── Header Stats ─────────────────────────────────────────────────────────────

  Widget _buildHeaderStats(int count, int totalActives) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$count recommandation${count > 1 ? 's' : ''}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (!widget.isMedecin && totalActives > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$totalActives active(s)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Filter Chips ─────────────────────────────────────────────────────────────

  Widget _buildFilterChips() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'Tous',
              selected:
                  _filtreStatut == null &&
                  _filtreType == null &&
                  _filtrePriorite == null,
              onTap: () {
                setState(() {
                  _filtreStatut = null;
                  _filtreType = null;
                  _filtrePriorite = null;
                });
                _loadRecommandations();
              },
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Urgentes',
              selected: _filtrePriorite == RecommandationPriorites.urgente,
              color: AppColors.danger,
              onTap: () {
                setState(() {
                  _filtrePriorite =
                      _filtrePriorite == RecommandationPriorites.urgente
                      ? null
                      : RecommandationPriorites.urgente;
                });
                _loadRecommandations();
              },
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'En attente',
              selected: _filtreStatut == RecommandationStatuts.envoyee,
              color: Colors.blue,
              onTap: () {
                setState(() {
                  _filtreStatut = _filtreStatut == RecommandationStatuts.envoyee
                      ? null
                      : RecommandationStatuts.envoyee;
                });
                _loadRecommandations();
              },
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Acceptées',
              selected: _filtreStatut == RecommandationStatuts.acceptee,
              color: AppColors.success,
              onTap: () {
                setState(() {
                  _filtreStatut =
                      _filtreStatut == RecommandationStatuts.acceptee
                      ? null
                      : RecommandationStatuts.acceptee;
                });
                _loadRecommandations();
              },
            ),
            const SizedBox(width: 6),
            _FilterChip(
              label: 'Réalisées',
              selected: _filtreStatut == RecommandationStatuts.realisee,
              color: Colors.teal,
              onTap: () {
                setState(() {
                  _filtreStatut =
                      _filtreStatut == RecommandationStatuts.realisee
                      ? null
                      : RecommandationStatuts.realisee;
                });
                _loadRecommandations();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ──────────────────────────────────────────────────────────────

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medical_information_outlined,
            size: 72,
            color: AppColors.textTertiary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            widget.isMedecin
                ? 'Aucune recommandation envoyée'
                : 'Aucune recommandation reçue',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.isMedecin
                ? 'Créez une recommandation pour vos patients'
                : 'Votre médecin vous enverra des recommandations ici',
            style: const TextStyle(color: AppColors.textTertiary),
            textAlign: TextAlign.center,
          ),
          if (widget.isMedecin) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _navigateToForm(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Créer une recommandation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  void _navigateToDetail(BuildContext context, String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => RecommandationBloc(
            repository: sl<IRecommandationRepository>(),
            isMedecin: widget.isMedecin,
          )..add(LoadRecommandationDetail(id)),
          child: RecommandationDetailPage(id: id, isMedecin: widget.isMedecin),
        ),
      ),
    ).then((_) => _loadRecommandations());
  }

  void _navigateToForm(BuildContext context, {RecommandationEntity? entity}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<RecommandationBloc>(),
          child: RecommandationFormPage(
            recommandation: entity,
            isMedecin: widget.isMedecin,
          ),
        ),
      ),
    ).then((_) => _loadRecommandations());
  }

  void _showActionMenu(BuildContext context, RecommandationEntity entity) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _ActionTile(
                icon: Icons.visibility_outlined,
                label: 'Voir le détail',
                onTap: () {
                  Navigator.pop(context);
                  _navigateToDetail(context, entity.id);
                },
              ),
              if (widget.isMedecin && entity.estActive)
                _ActionTile(
                  icon: Icons.edit_outlined,
                  label: 'Modifier',
                  onTap: () {
                    Navigator.pop(context);
                    _navigateToForm(context, entity: entity);
                  },
                ),
              if (widget.isMedecin)
                _ActionTile(
                  icon: Icons.delete_outline,
                  label: 'Supprimer',
                  color: AppColors.danger,
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDelete(context, entity.id);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la recommandation'),
        content: const Text('Cette action est irréversible. Confirmer ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<RecommandationBloc>().add(DeleteRecommandation(id));
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// ── Widgets internes ──────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? c.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? c : AppColors.borderLight,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected ? c : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textPrimary;
    return ListTile(
      leading: Icon(icon, color: c),
      title: Text(label, style: TextStyle(color: c)),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
