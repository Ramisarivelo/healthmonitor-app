import 'dart:typed_data';
import '../../data/models/rapport_model.dart';

abstract class RapportState {}

class RapportInitial extends RapportState {}

class RapportLoading extends RapportState {}

class RapportMensuelLoaded extends RapportState {
  final RapportMensuelModel rapport;
  RapportMensuelLoaded(this.rapport);
}

class RapportGlobalLoaded extends RapportState {
  final RapportGlobalModel rapport;
  RapportGlobalLoaded(this.rapport);
}

class RapportFileDownloaded extends RapportState {
  final Uint8List bytes;
  final String format;
  final String fileName;

  RapportFileDownloaded(this.bytes, this.format, this.fileName);
}

class RapportError extends RapportState {
  final String message;
  RapportError(this.message);
}
