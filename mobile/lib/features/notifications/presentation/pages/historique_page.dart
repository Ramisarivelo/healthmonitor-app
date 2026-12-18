import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';

class HistoriqueNotificationPage extends StatefulWidget {
  final String utilisateurId;

  const HistoriqueNotificationPage({super.key, required this.utilisateurId});

  @override
  State<HistoriqueNotificationPage> createState() =>
      _HistoriqueNotificationPageState();
}

class _HistoriqueNotificationPageState
    extends State<HistoriqueNotificationPage> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(LoadHistorique(widget.utilisateurId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique Notifications'),
        backgroundColor: Colors.teal, // Vert médical
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<NotificationBloc>().add(
                LoadHistorique(widget.utilisateurId),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (context, state) {
          if (state is NotificationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is NotificationLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          } else if (state is HistoriqueLoaded) {
            final list = state.historiques;
            if (list.isEmpty) {
              return const Center(child: Text('Aucune notification'));
            }
            return ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final notif = list[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: Icon(
                      _getIconForCanal(notif.canal),
                      color: notif.lu ? Colors.grey : Colors.teal,
                    ),
                    title: Text(
                      notif.titre,
                      style: TextStyle(
                        fontWeight: notif.lu
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notif.corps),
                        const SizedBox(height: 4),
                        Text(
                          '${notif.createdAt.day.toString().padLeft(2, '0')}/${notif.createdAt.month.toString().padLeft(2, '0')}/${notif.createdAt.year} ${notif.createdAt.hour.toString().padLeft(2, '0')}:${notif.createdAt.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        if (!notif.succes)
                          const Text(
                            'Échec d\'envoi',
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                      ],
                    ),
                    trailing: !notif.succes
                        ? IconButton(
                            icon: const Icon(
                              Icons.replay,
                              color: Colors.orange,
                            ),
                            onPressed: () {
                              // Retry logic: trigger a test or a retry event
                              context.read<NotificationBloc>().add(
                                TestCanal(notif.canal, 'Retry target'),
                              );
                            },
                            tooltip: 'Réessayer',
                          )
                        : (!notif.lu
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    color: Colors.teal,
                                  ),
                                  onPressed: () {
                                    context.read<NotificationBloc>().add(
                                      MarquerNotificationLue(
                                        widget.utilisateurId,
                                        notif.id,
                                      ),
                                    );
                                  },
                                  tooltip: 'Marquer lu',
                                )
                              : const Icon(Icons.check, color: Colors.green)),
                  ),
                );
              },
            );
          }
          return const Center(child: Text('Initialisation...'));
        },
      ),
    );
  }

  IconData _getIconForCanal(String canal) {
    switch (canal) {
      case 'push':
        return Icons.notifications_active;
      case 'email':
        return Icons.email;
      case 'sms':
        return Icons.sms;
      default:
        return Icons.notifications;
    }
  }
}
