import 'package:flutter/material.dart';
import '../../data/models/notification_famille_model.dart';

class UrgenceCardWidget extends StatelessWidget {
  final NotificationFamilleModel urgence;

  const UrgenceCardWidget({super.key, required this.urgence});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: urgence.lue ? Colors.white : Colors.red[50],
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: urgence.lue ? Colors.transparent : Colors.red,
          width: 1,
        ),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.red,
          size: 30,
        ),
        title: Text(
          urgence.titre,
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red[800]),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(urgence.message),
            const SizedBox(height: 8),
            Text(
              urgence.createdAt.toLocal().toString(),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
