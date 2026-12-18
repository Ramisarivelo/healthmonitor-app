import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/admin_bloc.dart';
import '../bloc/admin_event.dart';
import '../bloc/admin_state.dart';

class LogsEtAuditPage extends StatefulWidget {
  const LogsEtAuditPage({super.key});

  @override
  State<LogsEtAuditPage> createState() => _LogsEtAuditPageState();
}

class _LogsEtAuditPageState extends State<LogsEtAuditPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    context.read<AdminBloc>().add(const LoadLogsSystemeEvent());
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      if (_tabController.index == 0) {
        context.read<AdminBloc>().add(const LoadLogsSystemeEvent());
      } else if (_tabController.index == 1) {
        context.read<AdminBloc>().add(const LoadLogsAuditEvent());
      } else if (_tabController.index == 2) {
        context.read<AdminBloc>().add(const LoadRequetesApiEvent());
      }
    });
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
        title: const Text('Logs et Audits'),
        backgroundColor: Colors.teal,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Systèmes'),
            Tab(text: 'Audits'),
            Tab(text: 'API'),
          ],
        ),
      ),
      body: BlocBuilder<AdminBloc, AdminState>(
        builder: (context, state) {
          if (state.isLoading &&
              state.logsSysteme == null &&
              state.logsAudit == null &&
              state.requetesApi == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return TabBarView(
            controller: _tabController,
            children: [
              _buildLogsSystemeList(state),
              _buildLogsAuditList(state),
              _buildRequetesApiList(state),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLogsSystemeList(AdminState state) {
    if (state.logsSysteme == null || state.logsSysteme!.isEmpty) {
      return const Center(child: Text('Aucun log système trouvé.'));
    }
    return ListView.builder(
      itemCount: state.logsSysteme!.length,
      itemBuilder: (context, index) {
        final log = state.logsSysteme![index];
        return ListTile(
          leading: Icon(
            log.niveauSeverite.toLowerCase() == 'erreur'
                ? Icons.error
                : Icons.info,
            color: log.niveauSeverite.toLowerCase() == 'erreur'
                ? Colors.red
                : Colors.blue,
          ),
          title: Text(log.message),
          subtitle: Text(
            '${log.categorie} - ${log.createdAt.day.toString().padLeft(2, '0')}/${log.createdAt.month.toString().padLeft(2, '0')}/${log.createdAt.year} ${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
          ),
          trailing: Text(log.ipAdresse),
        );
      },
    );
  }

  Widget _buildLogsAuditList(AdminState state) {
    if (state.logsAudit == null || state.logsAudit!.isEmpty) {
      return const Center(child: Text('Aucun log d\'audit trouvé.'));
    }
    return ListView.builder(
      itemCount: state.logsAudit!.length,
      itemBuilder: (context, index) {
        final log = state.logsAudit![index];
        return ListTile(
          leading: const Icon(Icons.history, color: Colors.teal),
          title: Text('${log.action} sur ${log.modeleType}'),
          subtitle: Text('ID: ${log.modeleId} - Par: ${log.utilisateurId}'),
          trailing: Text(
            '${log.createdAt.day.toString().padLeft(2, '0')}/${log.createdAt.month.toString().padLeft(2, '0')}/${log.createdAt.year} ${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
          ),
        );
      },
    );
  }

  Widget _buildRequetesApiList(AdminState state) {
    if (state.requetesApi == null || state.requetesApi!.isEmpty) {
      return const Center(child: Text('Aucune requête API trouvée.'));
    }
    return ListView.builder(
      itemCount: state.requetesApi!.length,
      itemBuilder: (context, index) {
        final req = state.requetesApi![index];
        return ListTile(
          leading: Text(
            req.methode,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          title: Text(req.url),
          subtitle: Text('Statut: ${req.statutHttp} - ${req.dureeMs}ms'),
          trailing: Icon(
            req.statutHttp >= 400
                ? Icons.error_outline
                : Icons.check_circle_outline,
            color: req.statutHttp >= 400 ? Colors.red : Colors.green,
          ),
        );
      },
    );
  }
}
