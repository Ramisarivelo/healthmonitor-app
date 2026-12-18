import 'package:flutter_bloc/flutter_bloc.dart';

abstract class AdminEvent {}

class LoadAdminData extends AdminEvent {}

abstract class AdminState {}

class AdminInitial extends AdminState {}

class AdminLoading extends AdminState {}

class AdminLoaded extends AdminState {}

class AdministrationBloc extends Bloc<AdminEvent, AdminState> {
  AdministrationBloc() : super(AdminInitial()) {
    on<LoadAdminData>((event, emit) async {
      emit(AdminLoading());
      await Future.delayed(const Duration(seconds: 1));
      emit(AdminLoaded());
    });
  }
}
