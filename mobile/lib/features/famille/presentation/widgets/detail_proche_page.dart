import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/famille_dashboard_models.dart';
import '../bloc/famille_bloc.dart';
import '../bloc/famille_event.dart';

class DetailProchePage extends StatefulWidget {
  final String patientId;
  final String nomPatient;

  const DetailProchePage({
    super.key,
    required this.patientId,
    required this.nomPatient,
  });

  @override
  State<DetailProchePage> createState() => _DetailProchePageState();
}

class _DetailProchePageState extends State<DetailProchePage> {
  static const Color _famillePrimary = AppColors.primary;

  @override
  void initState() {
    super.initState();
    // Demande le détail complet au BLoC parent
    context.read<FamilleBloc>().add(
      FamilleProcheSelectionne(patientId: widget.patientId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: _famillePrimary,
        foregroundColor: Colors.white,
        title: Text(
          widget.nomPatient,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<FamilleBloc>().add(
              FamilleProcheSelectionne(patientId: widget.patientId),
            ),
          ),
        ],
      ),
      body: BlocBuilder<FamilleBloc, FamilleState>(
        builder: (context, state) {
          if (state is FamilleDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          PatientSuiviModel? patient;
          if (state is FamilleDashboardSuccess) {
            patient =
                state.procheSelectionne ??
                state.proches.cast<PatientSuiviModel?>().firstWhere(
                  (p) => p?.id == widget.patientId,
                  orElse: () => null,
                );
          }

          if (patient == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return _buildContent(patient);
        },
      ),
    );
  }

  // ── Le reste du fichier est identique ─────────────────────────────────────
  // (les widgets internes ne changent pas)
  // ─────────────────────────────────────────────────────────────────────────────

  Widget _buildContent(PatientSuiviModel patient) {
    final couleur = patient.estEnUrgence
        ? Colors.red
        : patient.estEnWarning
        ? Colors.orange
        : Colors.green;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carte identité patient
          _buildCarteIdentite(patient, couleur),
          const SizedBox(height: 20),

          // Score santé
          _buildScoreSante(patient, couleur),
          const SizedBox(height: 20),

          // Constantes vitales
          if (patient.dernieresConstantes.isNotEmpty) ...[
            _sectionTitle('Dernières constantes', Icons.monitor_heart_rounded),
            const SizedBox(height: 12),
            _buildGrilleConstantes(patient.dernieresConstantes),
            const SizedBox(height: 20),
          ],

          // Médecin traitant
          if (patient.nomMedecin != null) ...[
            _sectionTitle('Médecin traitant', Icons.medical_services_rounded),
            const SizedBox(height: 12),
            _buildCarteMedecin(patient),
            const SizedBox(height: 20),
          ],

          // Ce que la famille NE peut PAS faire — info claire
          _buildInfoPermissions(),
        ],
      ),
    );
  }

  Widget _buildCarteIdentite(PatientSuiviModel patient, Color couleur) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_famillePrimary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _famillePrimary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              patient.initiales,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.nomComplet,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  patient.lienLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white38),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        patient.estEnUrgence
                            ? Icons.emergency_rounded
                            : patient.estEnWarning
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        patient.statutSante.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (patient.nbAlertesActives > 0)
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${patient.nbAlertesActives}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'alerte(s)',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildScoreSante(PatientSuiviModel patient, Color couleur) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Score de santé global',
                style: TextStyle(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${patient.scoreSante.toStringAsFixed(0)}/100',
                style: TextStyle(
                  color: couleur,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: patient.scoreSante / 100,
              backgroundColor: Colors.grey.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(couleur),
              minHeight: 12,
            ),
          ),
          if (patient.derniereMesureA != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 4),
                Text(
                  'Dernière mesure: ${_formatDate(patient.derniereMesureA!)}',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGrilleConstantes(List<ConstanteSuiviModel> constantes) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: constantes.map((c) => _buildConstanteDetailCard(c)).toList(),
    );
  }

  Widget _buildConstanteDetailCard(ConstanteSuiviModel c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.couleurStatut.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(c.icone, color: c.couleurStatut, size: 18),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: c.couleurStatut,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      c.valeur,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: c.couleurStatut,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    c.unite,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
              Text(
                c.label,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCarteMedecin(PatientSuiviModel patient) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.teal,
            child: Icon(Icons.person_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.nomMedecin!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                if (patient.telephoneMedecin != null)
                  Text(
                    patient.telephoneMedecin!,
                    style: const TextStyle(color: Colors.teal, fontSize: 13),
                  ),
              ],
            ),
          ),
          if (patient.telephoneMedecin != null)
            IconButton(
              icon: const Icon(Icons.phone_rounded, color: Colors.teal),
              onPressed: () {},
              tooltip: 'Appeler le médecin',
            ),
        ],
      ),
    );
  }

  Widget _buildInfoPermissions() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: Colors.blue, size: 16),
              SizedBox(width: 6),
              Text(
                'Votre accès famille',
                style: TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            '• Vous pouvez voir le statut et les alertes de ce proche\n'
            '• Vous ne pouvez pas modifier ses données médicales\n'
            '• Vous ne pouvez pas changer ses seuils d\'alerte\n'
            '• Pour toute urgence, contactez directement le médecin',
            style: TextStyle(color: Colors.blue, fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String titre, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _famillePrimary, size: 20),
        const SizedBox(width: 8),
        Text(
          titre,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    return 'Il y a ${diff.inDays}j';
  }
}
