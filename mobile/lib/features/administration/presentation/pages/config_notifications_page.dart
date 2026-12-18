import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/admin_bloc.dart';
import '../bloc/admin_event.dart';
import '../bloc/admin_state.dart';
import '../../data/models/configuration_notification_model.dart';

class ConfigNotificationsPage extends StatefulWidget {
  const ConfigNotificationsPage({super.key});

  @override
  State<ConfigNotificationsPage> createState() =>
      _ConfigNotificationsPageState();
}

class _ConfigNotificationsPageState extends State<ConfigNotificationsPage> {
  final _formKey = GlobalKey<FormState>();

  bool _pushActive = false;
  bool _smsActive = false;
  bool _emailActive = false;
  late TextEditingController _delaiRappelMinutesController;

  @override
  void initState() {
    super.initState();
    _delaiRappelMinutesController = TextEditingController();

    final state = context.read<AdminBloc>().state;
    if (state.configNotifications == null) {
      context.read<AdminBloc>().add(const LoadAdminDataEvent());
    } else {
      _initFields(state.configNotifications!);
    }
  }

  void _initFields(ConfigurationNotificationModel config) {
    _delaiRappelMinutesController.text = config.delaiRappelMinutes.toString();
    setState(() {
      _pushActive = config.pushActive;
      _smsActive = config.smsActive;
      _emailActive = config.emailActive;
    });
  }

  @override
  void dispose() {
    _delaiRappelMinutesController.dispose();
    super.dispose();
  }

  void _save(ConfigurationNotificationModel currentConfig) {
    if (_formKey.currentState!.validate()) {
      final newConfig = currentConfig.copyWith(
        pushActive: _pushActive,
        smsActive: _smsActive,
        emailActive: _emailActive,
        delaiRappelMinutes: int.parse(_delaiRappelMinutesController.text),
      );
      context.read<AdminBloc>().add(UpdateConfigNotificationsEvent(newConfig));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration Notifications'),
        backgroundColor: Colors.teal,
      ),
      body: BlocConsumer<AdminBloc, AdminState>(
        listener: (context, state) {
          if (state.updateSuccessMessage != null &&
              state.configNotifications != null) {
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
          if (state.configNotifications != null &&
              !state.isConfigUpdating &&
              !state.isLoading) {
            if (_delaiRappelMinutesController.text.isEmpty) {
              _initFields(state.configNotifications!);
            }
          }
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.configNotifications == null) {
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
                    'Canaux de Notification',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    title: const Text('Notifications Push'),
                    value: _pushActive,
                    onChanged: (val) => setState(() => _pushActive = val),
                    activeThumbColor: Colors.teal,
                  ),
                  SwitchListTile(
                    title: const Text('Notifications SMS'),
                    value: _smsActive,
                    onChanged: (val) => setState(() => _smsActive = val),
                    activeThumbColor: Colors.teal,
                  ),
                  SwitchListTile(
                    title: const Text('Notifications Email'),
                    value: _emailActive,
                    onChanged: (val) => setState(() => _emailActive = val),
                    activeThumbColor: Colors.teal,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Délai de ré‑escalade',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _delaiRappelMinutesController,
                    decoration: const InputDecoration(
                      labelText: 'Délai avant réescalade (min)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      if (val == null || val.isEmpty) return 'Requis';
                      if (int.tryParse(val) == null) {
                        return 'Doit être un nombre';
                      }
                      return null;
                    },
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
                          : () => _save(state.configNotifications!),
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
