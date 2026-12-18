import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/famille_dashboard_models.dart';
import '../bloc/famille_bloc.dart';
import '../bloc/famille_event.dart';
import '../widgets/alerte_famille_card.dart';

class HistoriqueAlertesPage extends StatefulWidget {
  const HistoriqueAlertesPage({super.key});

  @override
  State<HistoriqueAlertesPage> createState() => _HistoriqueAlertesPageState();
}

class _HistoriqueAlertesPageState extends State<HistoriqueAlertesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  static const Color _famillePrimary = AppColors.primary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<FamilleBloc>().add(const FamilleAlertesChargees());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: _famillePrimary,
        foregroundColor: Colors.white,
        title: const Text(
          'Historique des alertes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Toutes'),
            Tab(text: 'Non vues'),
          ],
        ),
      ),
      body: BlocBuilder<FamilleBloc, FamilleState>(
        builder: (context, state) {
          if (state is FamilleLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is FamilleDashboardSuccess) {
            final toutes = state.alertes;
            final nonVues = toutes.where((a) => !a.vue).toList();

            return TabBarView(
              controller: _tabController,
              children: [
                _buildListe(context, toutes),
                _buildListe(context, nonVues),
              ],
            );
          }
          return const Center(child: Text('Chargement...'));
        },
      ),
    );
  }

  Widget _buildListe(BuildContext context, List<AlerteFamilleModel> alertes) {
    if (alertes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 64,
              color: Colors.green,
            ),
            SizedBox(height: 16),
            Text(
              'Aucune alerte',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _famillePrimary,
      onRefresh: () async =>
          context.read<FamilleBloc>().add(const FamilleAlertesChargees()),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: alertes.length,
        itemBuilder: (context, i) => AlerteFamilleCard(
          alerte: alertes[i],
          onTap: () {
            if (!alertes[i].vue) {
              context.read<FamilleBloc>().add(
                FamilleAlerteMarqueeVue(
                  alerteId: alertes[i].id,
                ), // ← CORRECTION : ajout du nom du paramètre
              );
            }
          },
        ),
      ),
    );
  }
}
