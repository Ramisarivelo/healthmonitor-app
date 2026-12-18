import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AlerteActionDialog extends StatefulWidget {
  final String title;
  final String actionLabel;
  final bool requireMinLength;

  const AlerteActionDialog({
    super.key,
    required this.title,
    required this.actionLabel,
    this.requireMinLength = true,
  });

  @override
  State<AlerteActionDialog> createState() => _AlerteActionDialogState();
}

class _AlerteActionDialogState extends State<AlerteActionDialog> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _validate();
    }
  }

  void _validate() {
    final text = _textController.text.trim();
    setState(() {
      if (text.isEmpty) {
        _errorText = 'Ce champ est requis';
      } else if (widget.requireMinLength && text.length < 5) {
        _errorText = 'Veuillez saisir au moins 5 caractères';
      } else {
        _errorText = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _textController,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: 'Saisissez la raison ou une note...',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: AppColors.primary),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () {
            _validate();
            if (_errorText == null) {
              Navigator.of(context).pop(_textController.text.trim());
            }
          },
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
