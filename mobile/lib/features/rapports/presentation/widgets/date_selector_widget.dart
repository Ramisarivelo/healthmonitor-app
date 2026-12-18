import 'package:flutter/material.dart';

class DateSelectorWidget extends StatefulWidget {
  final Function(int mois, int annee) onDateSelected;

  const DateSelectorWidget({super.key, required this.onDateSelected});

  @override
  State<DateSelectorWidget> createState() => _DateSelectorWidgetState();
}

class _DateSelectorWidgetState extends State<DateSelectorWidget> {
  final TextEditingController _moisController = TextEditingController();
  final TextEditingController _anneeController = TextEditingController();
  final FocusNode _moisFocusNode = FocusNode();
  final FocusNode _anneeFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _moisController.text = now.month.toString();
    _anneeController.text = now.year.toString();

    _moisFocusNode.addListener(_onMoisFocusChange);
    _anneeFocusNode.addListener(_onAnneeFocusChange);
  }

  @override
  void dispose() {
    _moisFocusNode.removeListener(_onMoisFocusChange);
    _anneeFocusNode.removeListener(_onAnneeFocusChange);
    _moisFocusNode.dispose();
    _anneeFocusNode.dispose();
    _moisController.dispose();
    _anneeController.dispose();
    super.dispose();
  }

  void _onMoisFocusChange() {
    if (!_moisFocusNode.hasFocus) {
      final moisStr = _moisController.text;
      final mois = int.tryParse(moisStr);
      if (mois == null || mois < 1 || mois > 12) {
        _showValidationError(
          'Mois invalide. Veuillez entrer une valeur entre 1 et 12.',
        );
        _moisController.text = DateTime.now().month.toString();
      }
    }
  }

  void _onAnneeFocusChange() {
    if (!_anneeFocusNode.hasFocus) {
      final anneeStr = _anneeController.text;
      final annee = int.tryParse(anneeStr);
      final currentYear = DateTime.now().year;
      if (annee == null || annee < 2000 || annee > currentYear) {
        _showValidationError(
          'Année invalide. Veuillez entrer une année valide (ex: 2020 - $currentYear).',
        );
        _anneeController.text = currentYear.toString();
      }
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _submit() {
    // Focus can be removed to trigger validation
    FocusScope.of(context).unfocus();
    final mois = int.tryParse(_moisController.text);
    final annee = int.tryParse(_anneeController.text);

    if (mois != null &&
        mois >= 1 &&
        mois <= 12 &&
        annee != null &&
        annee >= 2000 &&
        annee <= DateTime.now().year) {
      widget.onDateSelected(mois, annee);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _moisController,
                    focusNode: _moisFocusNode,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Mois (1-12)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _anneeController,
                    focusNode: _anneeFocusNode,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Année',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.search),
              label: const Text('Générer le rapport'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal[700],
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
