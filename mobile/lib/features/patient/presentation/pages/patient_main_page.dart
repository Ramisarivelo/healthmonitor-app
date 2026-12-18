import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import 'patient_dashboard_page.dart';
import 'patient_history_page.dart';
import 'patient_alerts_page.dart';
import 'edit_patient_profile_page.dart';

class PatientMainPage extends StatefulWidget {
  const PatientMainPage({super.key});

  @override
  State<PatientMainPage> createState() => _PatientMainPageState();
}

class _PatientMainPageState extends State<PatientMainPage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const PatientDashboardPage(),
    const PatientHistoryPage(),
    const PatientAlertsPage(),
    const EditPatientProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    context.read<PatientBloc>().add(const FetchDashboard());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          // Refresh data based on the selected tab
          if (index == 0) {
            context.read<PatientBloc>().add(const FetchDashboard());
          } else if (index == 1) {
            context.read<PatientBloc>().add(const FetchVitalHistory());
          } else if (index == 2) {
            context.read<PatientBloc>().add(const FetchAlerts());
          }
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Historique',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.warning), label: 'Alertes'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
