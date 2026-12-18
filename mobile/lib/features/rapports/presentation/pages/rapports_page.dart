import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;
import '../bloc/rapport_bloc.dart';
import '../bloc/rapport_event.dart';
import '../bloc/rapport_state.dart';
import 'rapport_detail_page.dart';

class RapportsPage extends StatefulWidget {
  final String patientId;
  const RapportsPage({super.key, required this.patientId});

  @override
  State<RapportsPage> createState() => _RapportsPageState();
}

class _RapportsPageState extends State<RapportsPage> {
  final List<String> _nomsMois = const [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  // ── Téléchargement ──────────────────────────────────────────────────────

  Future<void> _telechargerEtOuvrir(int mois, int annee, String format) async {
    if (format == 'PDF') {
      context.read<RapportBloc>().add(
        DownloadRapportPdfEvent(
          patientId: widget.patientId,
          mois: mois,
          annee: annee,
        ),
      );
    } else {
      context.read<RapportBloc>().add(
        DownloadRapportExcelEvent(
          patientId: widget.patientId,
          mois: mois,
          annee: annee,
        ),
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Téléchargement en cours...'),
        backgroundColor: Colors.blue,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sauvegarderEtOuvrir(Uint8List bytes, String fileName) async {
    if (kIsWeb) {
      // Web : téléchargement direct
      final blob = html.Blob([bytes], 'application/octet-stream');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..target = 'blank'
        ..download = fileName;
      anchor.click();
      html.Url.revokeObjectUrl(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Téléchargement terminé.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      // Mobile / Desktop
      try {
        final dir = await getApplicationDocumentsDirectory();
        final filePath = '${dir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(bytes);
        await OpenFile.open(filePath);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Fichier ouvert avec succès.'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur : $e'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  // ── Listener BLoC ────────────────────────────────────────────────────────

  void _onStateChange(BuildContext context, RapportState state) {
    if (state is RapportError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : ${state.message}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (state is RapportFileDownloaded) {
      _sauvegarderEtOuvrir(state.bytes, state.fileName);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  List<Map<String, int>> _genererListeMois(int nombreMois) {
    final liste = <Map<String, int>>[];
    final maintenant = DateTime.now();
    for (int i = 0; i < nombreMois; i++) {
      int mois = maintenant.month - i;
      int annee = maintenant.year;
      while (mois <= 0) {
        mois += 12;
        annee--;
      }
      liste.add({'mois': mois, 'annee': annee});
    }
    return liste;
  }

  @override
  Widget build(BuildContext context) {
    final listeRapports = _genererListeMois(12);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports du Patient'),
        backgroundColor: Colors.teal[700],
      ),
      body: BlocListener<RapportBloc, RapportState>(
        listener: _onStateChange,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rapports Récents',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: listeRapports.length,
                  itemBuilder: (context, index) {
                    final mois = listeRapports[index]['mois']!;
                    final annee = listeRapports[index]['annee']!;
                    final nomMois = _nomsMois[mois - 1];

                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.teal[100],
                          child: const Icon(
                            Icons.assessment,
                            color: Colors.teal,
                          ),
                        ),
                        title: Text(
                          'Rapport de $nomMois $annee',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Rapport mensuel des paramètres vitaux',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Voir détails',
                              icon: const Icon(
                                Icons.remove_red_eye,
                                color: Colors.blue,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RapportDetailPage(
                                      patientId: widget.patientId,
                                      mois: mois,
                                      annee: annee,
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              tooltip: 'Télécharger PDF',
                              icon: const Icon(
                                Icons.picture_as_pdf,
                                color: Colors.red,
                              ),
                              onPressed: () =>
                                  _telechargerEtOuvrir(mois, annee, 'PDF'),
                            ),
                            IconButton(
                              tooltip: 'Télécharger Excel',
                              icon: const Icon(
                                Icons.table_chart,
                                color: Colors.green,
                              ),
                              onPressed: () =>
                                  _telechargerEtOuvrir(mois, annee, 'Excel'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              BlocBuilder<RapportBloc, RapportState>(
                builder: (context, state) {
                  if (state is RapportLoading) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 10),
                            Text('Traitement en cours...'),
                          ],
                        ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
