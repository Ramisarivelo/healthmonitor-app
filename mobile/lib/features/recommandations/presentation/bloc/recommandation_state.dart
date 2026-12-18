import 'package:equatable/equatable.dart';
import '../../data/models/recommandation_model.dart';

abstract class RecommandationState extends Equatable {
  const RecommandationState();

  @override
  List<Object?> get props => [];
}

class RecommandationInitial extends RecommandationState {
  const RecommandationInitial();
}

class RecommandationLoading extends RecommandationState {
  const RecommandationLoading();
}

class RecommandationListLoaded extends RecommandationState {
  final List<RecommandationModel> recommandations;
  final int? totalActives;

  const RecommandationListLoaded({
    required this.recommandations,
    this.totalActives,
  });

  @override
  List<Object?> get props => [recommandations, totalActives];
}

class RecommandationDetailLoaded extends RecommandationState {
  final RecommandationModel recommandation;

  const RecommandationDetailLoaded(this.recommandation);

  @override
  List<Object?> get props => [recommandation];
}

class RecommandationUrgentesLoaded extends RecommandationState {
  final List<RecommandationModel> urgentes;

  const RecommandationUrgentesLoaded(this.urgentes);

  @override
  List<Object?> get props => [urgentes];
}

class RecommandationActionSuccess extends RecommandationState {
  final String message;

  const RecommandationActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class RecommandationError extends RecommandationState {
  final String message;

  const RecommandationError(this.message);

  @override
  List<Object?> get props => [message];
}
