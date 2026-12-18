import '../../data/models/notification_model.dart';

abstract class NotificationState {}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class HistoriqueLoaded extends NotificationState {
  final List<HistoriqueNotification> historiques;
  HistoriqueLoaded(this.historiques);
}

class ConfigurationLoaded extends NotificationState {
  final ConfigurationNotification config;
  ConfigurationLoaded(this.config);
}

class NotificationError extends NotificationState {
  final String message;
  NotificationError(this.message);
}

class NotificationSuccess extends NotificationState {
  final String message;
  NotificationSuccess(this.message);
}
