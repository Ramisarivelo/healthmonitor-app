import 'package:flutter/material.dart';
import 'package:mobile_flutter/core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';

class ProfilMedicalForm extends StatefulWidget {
  final ProfilMedicalModel? initialData;
  final Function(Map<String, dynamic>) onSubmit;

  const ProfilMedicalForm({
    super.key,
    this.initialData,
    required this.onSubmit,
  });

  @override
  State<ProfilMedicalForm> createState() => _ProfilMedicalFormState();
}

class _ProfilMedicalFormState extends State<ProfilMedicalForm> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedGroupeSanguin;
  String? _selectedSexe;
  DateTime? _dateNaissance;

  final _dateNaissanceController = TextEditingController();
  final _poidsController = TextEditingController();
  final _tailleController = TextEditingController();
  final _maladiesController = TextEditingController();
  final _medicamentsController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _notesMedicalesController = TextEditingController();

  // Field focus nodes for on-blur validation
  final _poidsFocusNode = FocusNode();
  final _tailleFocusNode = FocusNode();

  String? _dateNaissanceError;
  String? _poidsError;
  String? _tailleError;

  final List<String> _groupesSanguins = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Inconnu',
  ];
  final List<String> _sexes = ['M', 'F', 'autre']; // Lowercase 'autre' as in DB

  @override
  void initState() {
    super.initState();

    if (widget.initialData != null) {
      final initial = widget.initialData!;
      if (_groupesSanguins.contains(initial.groupeSanguin)) {
        _selectedGroupeSanguin = initial.groupeSanguin;
      }
      if (_sexes.contains(initial.sexe)) {
        _selectedSexe = initial.sexe;
      } else if (initial.sexe == 'Autre') {
        _selectedSexe = 'autre';
      }
      _dateNaissance = initial.dateNaissance;
      if (_dateNaissance != null) {
        _dateNaissanceController.text = _dateNaissance!.toIso8601String().split(
          'T',
        )[0];
      }
      _poidsController.text = initial.poidsKg?.toString() ?? '';
      _tailleController.text = initial.tailleCm?.toString() ?? '';
      _maladiesController.text = initial.maladiesChroniques.join(', ');
      _medicamentsController.text = initial.medicaments.join(', ');
      _allergiesController.text = initial.allergies.join(', ');
      _notesMedicalesController.text = initial.notesMedicales ?? '';
    }

    _poidsFocusNode.addListener(() {
      if (!_poidsFocusNode.hasFocus) {
        setState(() {
          _poidsError = _validatePoids(_poidsController.text);
        });
      }
    });

    _tailleFocusNode.addListener(() {
      if (!_tailleFocusNode.hasFocus) {
        setState(() {
          _tailleError = _validateTaille(_tailleController.text);
        });
      }
    });
  }

  @override
  void dispose() {
    _dateNaissanceController.dispose();
    _poidsController.dispose();
    _tailleController.dispose();
    _maladiesController.dispose();
    _medicamentsController.dispose();
    _allergiesController.dispose();
    _notesMedicalesController.dispose();

    _poidsFocusNode.dispose();
    _tailleFocusNode.dispose();
    super.dispose();
  }

  String? _validateDateNaissance(String? value) {
    if (value == null || value.isEmpty || _dateNaissance == null) {
      return 'La date de naissance est requise';
    }
    return null;
  }

  String? _validatePoids(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le poids est requis';
    }
    final doubleValue = double.tryParse(value);
    if (doubleValue == null || doubleValue <= 0 || doubleValue > 500) {
      return 'Veuillez entrer un poids valide';
    }
    return null;
  }

  String? _validateTaille(String? value) {
    if (value == null || value.isEmpty) {
      return 'La taille est requise';
    }
    final doubleValue = double.tryParse(value);
    if (doubleValue == null || doubleValue <= 0 || doubleValue > 300) {
      return 'Veuillez entrer une taille valide en cm';
    }
    return null;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _dateNaissance ??
          DateTime.now().subtract(const Duration(days: 365 * 20)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _dateNaissance) {
      setState(() {
        _dateNaissance = picked;
        _dateNaissanceController.text = picked.toIso8601String().split('T')[0];
        _dateNaissanceError = null;
      });
    }
  }

  void _submitForm() {
    if (_formKey.currentState!.validate() &&
        _selectedGroupeSanguin != null &&
        _selectedSexe != null &&
        _dateNaissance != null) {
      widget.onSubmit({
        'id': widget.initialData?.id,
        'groupe_sanguin': _selectedGroupeSanguin,
        'sexe': _selectedSexe,
        'date_naissance': _dateNaissance!.toIso8601String().split('T')[0],
        'poids_kg': double.tryParse(_poidsController.text),
        'taille_cm': double.tryParse(_tailleController.text),
        'maladies_chroniques': _maladiesController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'medicaments': _medicamentsController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'allergies': _allergiesController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        'notes_medicales': _notesMedicalesController.text.trim().isEmpty
            ? null
            : _notesMedicalesController.text.trim(),
      });
    } else {
      setState(() {
        if (_dateNaissance == null) {
          _dateNaissanceError = 'La date de naissance est requise';
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez remplir tous les champs obligatoires correctement.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.initialData == null
                ? 'Ajouter Profil Médical'
                : 'Modifier Profil Médical',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedGroupeSanguin,
            decoration: const InputDecoration(
              labelText: 'Groupe Sanguin',
              border: OutlineInputBorder(),
            ),
            items: _groupesSanguins.map((String value) {
              return DropdownMenuItem<String>(value: value, child: Text(value));
            }).toList(),
            onChanged: (newValue) {
              setState(() {
                _selectedGroupeSanguin = newValue;
              });
            },
            validator: (value) =>
                value == null ? 'Sélectionnez un groupe sanguin' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedSexe,
            decoration: const InputDecoration(
              labelText: 'Sexe',
              border: OutlineInputBorder(),
            ),
            items: _sexes.map((String value) {
              return DropdownMenuItem<String>(value: value, child: Text(value));
            }).toList(),
            onChanged: (newValue) {
              setState(() {
                _selectedSexe = newValue;
              });
            },
            validator: (value) => value == null ? 'Sélectionnez le sexe' : null,
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => _selectDate(context),
            child: IgnorePointer(
              child: TextFormField(
                controller: _dateNaissanceController,
                decoration: InputDecoration(
                  labelText: 'Date de Naissance',
                  border: const OutlineInputBorder(),
                  errorText: _dateNaissanceError,
                  suffixIcon: const Icon(Icons.calendar_today),
                ),
                validator: _validateDateNaissance,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _poidsController,
            focusNode: _poidsFocusNode,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Poids (kg)',
              border: const OutlineInputBorder(),
              errorText: _poidsError,
            ),
            onChanged: (value) {
              setState(() {
                _poidsError = _validatePoids(value);
              });
            },
            validator: _validatePoids,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _tailleController,
            focusNode: _tailleFocusNode,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Taille (cm)',
              border: const OutlineInputBorder(),
              errorText: _tailleError,
            ),
            onChanged: (value) {
              setState(() {
                _tailleError = _validateTaille(value);
              });
            },
            validator: _validateTaille,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _maladiesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Maladies Chroniques (séparées par des virgules)',
              border: OutlineInputBorder(),
              hintText: 'ex: Diabète, Hypertension',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _medicamentsController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Traitements (séparés par des virgules)',
              border: OutlineInputBorder(),
              hintText: 'ex: Metformine, Paracétamol',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _allergiesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Allergies (séparées par des virgules)',
              border: OutlineInputBorder(),
              hintText: 'ex: Pénicilline, Arachides',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _notesMedicalesController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes Médicales',
              border: OutlineInputBorder(),
              hintText: 'Notes ou observations diverses',
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                widget.initialData == null ? 'Ajouter' : 'Modifier',
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
