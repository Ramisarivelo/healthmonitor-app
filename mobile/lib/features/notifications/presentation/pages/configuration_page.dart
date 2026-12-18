import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';

class ConfigurationNotificationPage extends StatefulWidget {
  const ConfigurationNotificationPage({super.key});

  @override
  State<ConfigurationNotificationPage> createState() =>
      _ConfigurationNotificationPageState();
}

class _ConfigurationNotificationPageState
    extends State<ConfigurationNotificationPage> {
  final _formKey = GlobalKey<FormState>();

  bool _pushActive = false;
  bool _smsActive = false;
  bool _emailActive = false;

  final _delaiController = TextEditingController();
  final FocusNode _delaiFocus = FocusNode();
  String? _delaiError;

  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(const LoadConfiguration());

    _delaiFocus.addListener(() {
      if (!_delaiFocus.hasFocus) {
        _validateDelai(_delaiController.text);
      }
    });
  }

  void _validateDelai(String value) {
    setState(() {
      if (value.isEmpty) {
        _delaiError = 'Le délai ne peut pas être vide';
      } else if (int.tryParse(value) == null || int.parse(value) <= 0) {
        _delaiError = 'Veuillez entrer un délai valide (entier positif)';
      } else {
        _delaiError = null;
      }
    });
  }

  @override
  void dispose() {
    _delaiController.dispose();
    _delaiFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration Notifications'),
        backgroundColor: Colors.teal, // Vert médical
      ),
      body: BlocConsumer<NotificationBloc, NotificationState>(
        listener: (context, state) {
          if (state is NotificationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is NotificationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state is ConfigurationLoaded) {
            _pushActive = state.config.pushActive;
            _smsActive = state.config.smsActive;
            _emailActive = state.config.emailActive;
            if (_delaiController.text.isEmpty) {
              _delaiController.text = state.config.delaiReescaladeMin
                  .toString();
            }
          }
        },
        builder: (context, state) {
          if (state is NotificationLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                SwitchListTile(
                  title: const Text('Activer Push FCM'),
                  value: _pushActive,
                  activeThumbColor: Colors.teal,
                  onChanged: (val) => setState(() => _pushActive = val),
                ),
                SwitchListTile(
                  title: const Text('Activer SMS'),
                  value: _smsActive,
                  activeThumbColor: Colors.teal,
                  onChanged: (val) => setState(() => _smsActive = val),
                ),
                SwitchListTile(
                  title: const Text('Activer Email'),
                  value: _emailActive,
                  activeThumbColor: Colors.teal,
                  onChanged: (val) => setState(() => _emailActive = val),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _delaiController,
                  focusNode: _delaiFocus,
                  decoration: InputDecoration(
                    labelText: 'Délai de ré-escalade (minutes)',
                    border: const OutlineInputBorder(),
                    errorText: _delaiError,
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    // Validation à la volée (onChange)
                    if (value.isNotEmpty && int.tryParse(value) == null) {
                      setState(() {
                        _delaiError = 'Doit être un nombre';
                      });
                    } else {
                      setState(() {
                        _delaiError = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  onPressed: () {
                    _validateDelai(_delaiController.text);
                    if (_delaiError == null &&
                        _formKey.currentState!.validate()) {
                      context.read<NotificationBloc>().add(
                        UpdateConfiguration(
                          pushActive: _pushActive,
                          smsActive: _smsActive,
                          emailActive: _emailActive,
                          delaiReescaladeMin: int.parse(_delaiController.text),
                        ),
                      );
                    }
                  },
                  child: const Text('Enregistrer la configuration'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
