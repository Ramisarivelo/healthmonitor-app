import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/parametre_vital_model.dart';
import '../bloc/parametre_vital_bloc.dart';
import '../bloc/parametre_vital_event.dart';

class AjouterParametrePage extends StatefulWidget {
  final String patientId;

  const AjouterParametrePage({super.key, required this.patientId});

  @override
  State<AjouterParametrePage> createState() => _AjouterParametrePageState();
}

class _AjouterParametrePageState extends State<AjouterParametrePage> {
  final _valeurController = TextEditingController();
  final _focusNode = FocusNode();
  String _type = 'frequence_cardiaque';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _validate();
    }
  }

  void _validate() {
    final text = _valeurController.text;
    if (text.isEmpty) {
      setState(() {
        _errorMessage = "La valeur est requise.";
      });
      return;
    }

    final val = double.tryParse(text);
    if (val == null) {
      setState(() {
        _errorMessage = "Veuillez entrer un nombre valide.";
      });
      return;
    }

    // Basic range validation
    bool isError = false;
    if (_type == 'frequence_cardiaque' && (val < 30 || val > 220)) {
      isError = true;
    }
    if (_type == 'temperature' && (val < 34 || val > 42)) isError = true;
    if (_type == 'spo2' && (val < 50 || val > 100)) isError = true;

    if (isError) {
      setState(() {
        _errorMessage =
            "Valeur hors des limites raisonnables pour ce paramètre.";
      });
    } else {
      setState(() {
        _errorMessage = null;
      });
    }
  }

  void _submit() {
    _validate();
    if (_errorMessage == null) {
      final val = double.tryParse(_valeurController.text);
      if (val != null) {
        String unite = '';
        if (_type == 'frequence_cardiaque') unite = 'bpm';
        if (_type == 'temperature') unite = '°C';
        if (_type == 'spo2') unite = '%';
        if (_type == 'glycemie') unite = 'mmol/L';
        if (_type == 'tension_arterielle') unite = 'mmHg';

        final mesure = ParametreVitalModel(
          patientId: widget.patientId,
          type: _type,
          valeurPrimaire: val,
          unite: unite,
          source: 'saisie_manuelle',
          mesureA: DateTime.now(),
        );

        context.read<ParametreVitalBloc>().add(
          AjouterMesure(widget.patientId, mesure),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _valeurController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saisir une mesure'),
        backgroundColor: AppColors.primary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              items: const [
                DropdownMenuItem(
                  value: 'frequence_cardiaque',
                  child: Text('Fréquence cardiaque'),
                ),
                DropdownMenuItem(
                  value: 'temperature',
                  child: Text('Température'),
                ),
                DropdownMenuItem(value: 'spo2', child: Text('SpO2')),
                DropdownMenuItem(value: 'glycemie', child: Text('Glycémie')),
                DropdownMenuItem(
                  value: 'tension_arterielle',
                  child: Text('Tension artérielle'),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _type = val;
                    _validate();
                  });
                }
              },
              decoration: const InputDecoration(labelText: 'Type de paramètre'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _valeurController,
              focusNode: _focusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Valeur',
                errorText: _errorMessage,
                border: const OutlineInputBorder(),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text(
                'Enregistrer',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
