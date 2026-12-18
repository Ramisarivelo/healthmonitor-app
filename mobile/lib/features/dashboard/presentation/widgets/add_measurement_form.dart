import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AddMeasurementForm extends StatefulWidget {
  final Function(String type, double valeur) onSubmit;

  const AddMeasurementForm({super.key, required this.onSubmit});

  @override
  State<AddMeasurementForm> createState() => _AddMeasurementFormState();
}

class _AddMeasurementFormState extends State<AddMeasurementForm> {
  final _formKey = GlobalKey<FormState>();

  String _selectedType = 'frequence_cardiaque';
  final _valueController = TextEditingController();
  final _valueFocusNode = FocusNode();

  String? _valueError;
  bool _isValidating = false;

  @override
  void initState() {
    super.initState();
    // Validation on change
    _valueController.addListener(_validateValue);

    // Validation on blur
    _valueFocusNode.addListener(() {
      if (!_valueFocusNode.hasFocus) {
        _validateValue();
      }
    });
  }

  @override
  void dispose() {
    _valueController.dispose();
    _valueFocusNode.dispose();
    super.dispose();
  }

  void _validateValue() {
    setState(() {
      _isValidating = true;
      final text = _valueController.text;

      if (text.isEmpty) {
        _valueError = 'Veuillez entrer une valeur';
      } else {
        final val = double.tryParse(text.replaceAll(',', '.'));
        if (val == null) {
          _valueError = 'Valeur invalide';
        } else {
          // Validation de base selon le type
          switch (_selectedType) {
            case 'frequence_cardiaque':
              if (val < 30 || val > 220) {
                _valueError = 'Valeur entre 30 et 220 bpm attendue';
              } else {
                _valueError = null;
              }
              break;
            case 'temperature':
              if (val < 34 || val > 42) {
                _valueError = 'Température entre 34 et 42 °C attendue';
              } else {
                _valueError = null;
              }
              break;
            case 'saturation_oxygene':
              if (val < 50 || val > 100) {
                _valueError = 'Saturation entre 50 et 100% attendue';
              } else {
                _valueError = null;
              }
              break;
            default:
              _valueError = null;
          }
        }
      }
    });
  }

  void _submit() {
    _validateValue();
    if (_valueError == null && _formKey.currentState!.validate()) {
      final val = double.parse(_valueController.text.replaceAll(',', '.'));
      widget.onSubmit(_selectedType, val);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nouvelle Mesure',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),

            // Sélecteur de type
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: 'Type de mesure',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
                filled: true,
                fillColor: AppColors.background,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'frequence_cardiaque',
                  child: Text('Fréquence cardiaque (bpm)'),
                ),
                DropdownMenuItem(
                  value: 'temperature',
                  child: Text('Température (°C)'),
                ),
                DropdownMenuItem(
                  value: 'saturation_oxygene',
                  child: Text('Saturation en oxygène (%)'),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedType = val;
                    _validateValue(); // Revalider avec le nouveau type
                  });
                }
              },
            ),

            const SizedBox(height: 16),

            // Champ de valeur avec validation on-change/on-blur
            TextFormField(
              controller: _valueController,
              focusNode: _valueFocusNode,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Valeur',
                errorText: _isValidating ? _valueError : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
                filled: true,
                fillColor: AppColors.background,
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Enregistrer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
