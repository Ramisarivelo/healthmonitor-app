import 'package:flutter/material.dart';

class PatientSettingsPage extends StatelessWidget {
  const PatientSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: const Center(child: Text('Page des paramètres (Placeholder)')),
    );
  }
}
