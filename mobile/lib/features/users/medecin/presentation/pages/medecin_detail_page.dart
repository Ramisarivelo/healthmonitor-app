import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/medecin_bloc.dart';
import '../bloc/medecin_event.dart';
import '../bloc/medecin_state.dart';
import '../../data/models/medecin_model.dart';

const _kPrimary = Color(0xFF2D9CDB);
const _kSuccess = Color(0xFF27AE60);
const _kDanger = Color(0xFFEF4444);
const _kTextPrimary = Color(0xFF1F2937);
const _kBackground = Color(0xFFF8FAFC);
const _kBorderColor = Color(0xFFE5E7EB);

class MedecinDetailPage extends StatefulWidget {
  final String medecinId;

  const MedecinDetailPage({super.key, required this.medecinId});

  @override
  State<MedecinDetailPage> createState() => _MedecinDetailPageState();
}

class _MedecinDetailPageState extends State<MedecinDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<MedecinBloc>().add(LoadMedecinDetail(widget.medecinId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: _kTextPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Fiche médecin',
          style: TextStyle(
            color: _kTextPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _kBorderColor),
        ),
      ),
      body: BlocBuilder<MedecinBloc, MedecinState>(
        builder: (context, state) {
          if (state is MedecinLoading) {
            return const Center(
              child: CircularProgressIndicator(color: _kPrimary),
            );
          }

          if (state is MedecinError) {
            return _ErrorView(message: state.message);
          }

          if (state is MedecinDetailLoaded) {
            return _MedecinDetailBody(medecin: state.medecin);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _MedecinDetailBody extends StatelessWidget {
  final MedecinModel medecin;

  const _MedecinDetailBody({required this.medecin});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero card
          _HeroCard(medecin: medecin),
          const SizedBox(height: 16),

          // Informations contact
          _InfoCard(
            title: 'Coordonnées',
            icon: Icons.contact_phone_outlined,
            children: [
              _InfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: medecin.email,
              ),
              if (medecin.telephone != null && medecin.telephone!.isNotEmpty)
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: medecin.telephone!,
                ),
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Inscrit le',
                value: medecin.createdAt != null
                    ? _formatDate(medecin.createdAt!)
                    : '—',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Patients suivis
          _PatientsCard(patients: medecin.patients),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      '',
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }
}

class _HeroCard extends StatelessWidget {
  final MedecinModel medecin;

  const _HeroCard({required this.medecin});

  @override
  Widget build(BuildContext context) {
    final isActif = medecin.estActif;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_kPrimary, _kPrimary.withBlue(220)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              '${medecin.prenom[0]}${medecin.nom[0]}'.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dr. ${medecin.nomComplet}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.medical_services_outlined,
                      size: 13,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Médecin',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isActif
                            ? Colors.white.withValues(alpha: 0.2)
                            : Colors.red.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isActif ? '● Actif' : '● Inactif',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: _kPrimary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _kTextPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kBorderColor),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF9CA3AF)),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: _kTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientsCard extends StatelessWidget {
  final List<PatientResume> patients;

  const _PatientsCard({required this.patients});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                const Icon(Icons.people_outline, size: 16, color: _kPrimary),
                const SizedBox(width: 8),
                const Text(
                  'Patients suivis',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _kTextPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _kPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${patients.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _kPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _kBorderColor),
          if (patients.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Aucun patient affecté',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                ),
              ),
            )
          else
            ...patients.map(
              (p) => ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: _kSuccess.withValues(alpha: 0.1),
                  child: Text(
                    '${p.prenom[0]}${p.nom[0]}'.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _kSuccess,
                    ),
                  ),
                ),
                title: Text(
                  p.nomComplet,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kTextPrimary,
                  ),
                ),
                subtitle: Text(
                  p.email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
                dense: true,
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kDanger.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, color: _kDanger, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Color(0xFF6B7280), fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
