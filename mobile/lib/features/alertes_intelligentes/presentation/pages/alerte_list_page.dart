import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/alerte_list_bloc.dart';
import '../bloc/alerte_list_event.dart';
import '../bloc/alerte_list_state.dart';
import '../widgets/alerte_card.dart';
import 'alerte_detail_page.dart';
import '../../../../core/constants/app_colors.dart';

class AlerteListPage extends StatefulWidget {
  const AlerteListPage({super.key});

  @override
  State<AlerteListPage> createState() => _AlerteListPageState();
}

class _AlerteListPageState extends State<AlerteListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _loadAlertes(true); // Default to active alerts
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) {
      _loadAlertes(_tabController.index == 0);
    }
  }

  void _loadAlertes(bool estActive) {
    context.read<AlerteListBloc>().add(FilterAlertes(estActive: estActive));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes Intelligentes'),
        backgroundColor: AppColors.primary,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Actives'),
            Tab(text: 'Historique'),
          ],
        ),
      ),
      body: BlocBuilder<AlerteListBloc, AlerteListState>(
        builder: (context, state) {
          if (state is AlerteListLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is AlerteListError) {
            return Center(child: Text('Erreur: ${state.message}'));
          } else if (state is AlerteListLoaded) {
            if (state.alertes.isEmpty) {
              return const Center(child: Text('Aucune alerte trouvée.'));
            }
            return RefreshIndicator(
              onRefresh: () async {
                context.read<AlerteListBloc>().add(RefreshAlertes());
              },
              child: ListView.builder(
                itemCount: state.alertes.length,
                itemBuilder: (context, index) {
                  final alerte = state.alertes[index];
                  return AlerteCard(
                    alerte: alerte,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AlerteDetailPage(alerte: alerte),
                        ),
                      ).then((_) {
                        if (!context.mounted) return;
                        // Refresh after coming back
                        context.read<AlerteListBloc>().add(RefreshAlertes());
                      });
                    },
                  );
                },
              ),
            );
          }
          return const Center(child: Text('Initialisation...'));
        },
      ),
    );
  }
}
