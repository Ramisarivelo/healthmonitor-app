import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/admin_bloc.dart';
import '../bloc/admin_event.dart';
import '../bloc/admin_state.dart';
import '../../data/models/parametre_securite_model.dart';

class ConfigSecuritePage extends StatefulWidget {
  const ConfigSecuritePage({super.key});

  @override
  State<ConfigSecuritePage> createState() => _ConfigSecuritePageState();
}

class _ConfigSecuritePageState extends State<ConfigSecuritePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _mdpLongueurMinController;
  late TextEditingController _mdpExpirationJoursController;
  late TextEditingController _sessionDureeMinutesController;
  late TextEditingController _sessionMaxSimultaneesController;
  late TextEditingController _verrouillageTentativesController;
  late TextEditingController _verrouillageDureeMinController;

  bool _mdpComplexiteRequise = false;
  bool _doubleAuthObligatoire = false;

  String? _mdpLongueurMinError;

  @override
  void initState() {
    super.initState();
    _mdpLongueurMinController = TextEditingController();
    _mdpExpirationJoursController = TextEditingController();
    _sessionDureeMinutesController = TextEditingController();
    _sessionMaxSimultaneesController = TextEditingController();
    _verrouillageTentativesController = TextEditingController();
    _verrouillageDureeMinController = TextEditingController();

    final state = context.read<AdminBloc>().state;
    if (state.configSecurite == null) {
      context.read<AdminBloc>().add(const LoadAdminDataEvent());
    } else {
      _initFields(state.configSecurite!);
    }
  }

  void _initFields(ParametreSecuriteModel config) {
    _mdpLongueurMinController.text = config.mdpLongueurMin.toString();
    _mdpExpirationJoursController.text = config.mdpExpirationJours.toString();
    _sessionDureeMinutesController.text = config.sessionDureeMinutes.toString();
    _sessionMaxSimultaneesController.text = config.sessionMaxSimultanees
        .toString();
    _verrouillageTentativesController.text = config.verrouillageTentatives
        .toString();
    _verrouillageDureeMinController.text = config.verrouillageDureeMin
        .toString();

    setState(() {
      _mdpComplexiteRequise = config.mdpComplexiteRequise;
      _doubleAuthObligatoire = config.doubleAuthObligatoire;
    });
  }

  @override
  void dispose() {
    _mdpLongueurMinController.dispose();
    _mdpExpirationJoursController.dispose();
    _sessionDureeMinutesController.dispose();
    _sessionMaxSimultaneesController.dispose();
    _verrouillageTentativesController.dispose();
    _verrouillageDureeMinController.dispose();
    super.dispose();
  }

  void _validateMdpLongueurMin(String value) {
    setState(() {
      final intVal = int.tryParse(value);
      if (intVal == null || intVal < 8) {
        _mdpLongueurMinError = 'La longueur minimum doit être >= 8';
      } else {
        _mdpLongueurMinError = null;
      }
    });
  }

  void _save(ParametreSecuriteModel currentConfig) {
    if (_formKey.currentState!.validate() && _mdpLongueurMinError == null) {
      final newConfig = currentConfig.copyWith(
        mdpLongueurMin: int.parse(_mdpLongueurMinController.text),
        mdpComplexiteRequise: _mdpComplexiteRequise,
        mdpExpirationJours: int.parse(_mdpExpirationJoursController.text),
        sessionDureeMinutes: int.parse(_sessionDureeMinutesController.text),
        sessionMaxSimultanees: int.parse(_sessionMaxSimultaneesController.text),
        doubleAuthObligatoire: _doubleAuthObligatoire,
        verrouillageTentatives: int.parse(
          _verrouillageTentativesController.text,
        ),
        verrouillageDureeMin: int.parse(_verrouillageDureeMinController.text),
      );
      context.read<AdminBloc>().add(UpdateConfigSecuriteEvent(newConfig));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration Sécurité'),
        backgroundColor: Colors.teal,
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listener: (context, state) {
          if (state.updateSuccessMessage != null &&
              state.configSecurite != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.updateSuccessMessage!),
                backgroundColor: Colors.green,
              ),
            );
          }
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
              ),
            );
          }
          if (state.configSecurite != null &&
              !state.isConfigUpdating &&
              !state.isLoading) {
            if (_mdpLongueurMinController.text.isEmpty) {
              _initFields(state.configSecurite!);
            }
          }
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.configSecurite == null) {
            return const Center(child: Text('Données indisponibles'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Règles de Mot de Passe',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Focus(
                    onFocusChange: (hasFocus) {
                      if (!hasFocus) {
                        _validateMdpLongueurMin(_mdpLongueurMinController.text);
                      }
                    },
                    child: TextFormField(
                      controller: _mdpLongueurMinController,
                      decoration: InputDecoration(
                        labelText: 'Longueur Minimale',
                        border: const OutlineInputBorder(),
                        errorText: _mdpLongueurMinError,
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: _validateMdpLongueurMin,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    title: const Text('Complexité requise'),
                    value: _mdpComplexiteRequise,
                    onChanged: (val) =>
                        setState(() => _mdpComplexiteRequise = val),
                    activeThumbColor: Colors.teal,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _mdpExpirationJoursController,
                    decoration: const InputDecoration(
                      labelText: 'Expiration en jours',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (val) =>
                        (val == null || val.isEmpty) ? 'Requis' : null,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Sessions et Authentification',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _sessionDureeMinutesController,
                    decoration: const InputDecoration(
                      labelText: 'Durée session (min)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _sessionMaxSimultaneesController,
                    decoration: const InputDecoration(
                      labelText: 'Sessions max simultanées',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    title: const Text('Double Authentification Obligatoire'),
                    value: _doubleAuthObligatoire,
                    onChanged: (val) =>
                        setState(() => _doubleAuthObligatoire = val),
                    activeThumbColor: Colors.teal,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Verrouillage Compte',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _verrouillageTentativesController,
                    decoration: const InputDecoration(
                      labelText: 'Tentatives avant verrouillage',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _verrouillageDureeMinController,
                    decoration: const InputDecoration(
                      labelText: 'Durée de verrouillage (min)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: state.isConfigUpdating
                          ? null
                          : () => _save(state.configSecurite!),
                      child: state.isConfigUpdating
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              'Enregistrer',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
