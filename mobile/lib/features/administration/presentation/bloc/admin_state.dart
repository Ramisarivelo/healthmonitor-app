import 'package:equatable/equatable.dart';
import '../../data/models/journal_systeme_model.dart';
import '../../data/models/journal_audit_model.dart';
import '../../data/models/requete_api_model.dart';
import '../../data/models/configuration_notification_model.dart';
import '../../data/models/parametre_securite_model.dart';

class AdminState extends Equatable {
  final bool isLoading;
  final String? errorMessage;

  final List<JournalSystemeModel>? logsSysteme;
  final List<JournalAuditModel>? logsAudit;
  final List<RequeteApiModel>? requetesApi;

  final ConfigurationNotificationModel? configNotifications;
  final ParametreSecuriteModel? configSecurite;

  final bool isConfigUpdating;
  final String? updateSuccessMessage;

  const AdminState({
    this.isLoading = false,
    this.errorMessage,
    this.logsSysteme,
    this.logsAudit,
    this.requetesApi,
    this.configNotifications,
    this.configSecurite,
    this.isConfigUpdating = false,
    this.updateSuccessMessage,
  });

  AdminState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<JournalSystemeModel>? logsSysteme,
    List<JournalAuditModel>? logsAudit,
    List<RequeteApiModel>? requetesApi,
    ConfigurationNotificationModel? configNotifications,
    ParametreSecuriteModel? configSecurite,
    bool? isConfigUpdating,
    String? updateSuccessMessage,
    bool clearMessages = false,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      logsSysteme: logsSysteme ?? this.logsSysteme,
      logsAudit: logsAudit ?? this.logsAudit,
      requetesApi: requetesApi ?? this.requetesApi,
      configNotifications: configNotifications ?? this.configNotifications,
      configSecurite: configSecurite ?? this.configSecurite,
      isConfigUpdating: isConfigUpdating ?? this.isConfigUpdating,
      updateSuccessMessage: clearMessages
          ? null
          : (updateSuccessMessage ?? this.updateSuccessMessage),
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    errorMessage,
    logsSysteme,
    logsAudit,
    requetesApi,
    configNotifications,
    configSecurite,
    isConfigUpdating,
    updateSuccessMessage,
  ];
}
