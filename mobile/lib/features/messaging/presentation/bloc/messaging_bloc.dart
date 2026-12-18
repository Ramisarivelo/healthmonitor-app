// mobile_flutter/lib/features/messaging/presentation/bloc/messaging_bloc.dart

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/messaging_repository.dart';
import '../../data/models/message_model.dart';

// ── Events ──────────────────────────────────────────────────────────────────

abstract class MessagingEvent {}

class LoadConversations extends MessagingEvent {}

class LoadMessages extends MessagingEvent {
  final String conversationId;
  LoadMessages(this.conversationId);
}

class SendMessage extends MessagingEvent {
  final String conversationId;
  final String destinataireId;
  final String contenu;
  SendMessage({
    required this.conversationId,
    required this.destinataireId,
    required this.contenu,
  });
}

class MarkAsRead extends MessagingEvent {
  final String conversationId;
  MarkAsRead(this.conversationId);
}

class CountUnread extends MessagingEvent {}

// ── States ──────────────────────────────────────────────────────────────────

abstract class MessagingState {}

class MessagingInitial extends MessagingState {}

class MessagingLoading extends MessagingState {}

class ConversationsLoaded extends MessagingState {
  final List<ConversationModel> conversations;
  final int unreadCount;
  ConversationsLoaded(this.conversations, {this.unreadCount = 0});
}

class MessagesLoaded extends MessagingState {
  final List<MessageModel> messages;
  final String conversationId;
  MessagesLoaded(this.messages, this.conversationId);
}

class MessageSent extends MessagingState {
  final MessageModel message;
  MessageSent(this.message);
}

class MessagingError extends MessagingState {
  final String message;
  MessagingError(this.message);
}

// ── BLoC ────────────────────────────────────────────────────────────────────

class MessagingBloc extends Bloc<MessagingEvent, MessagingState> {
  final MessagingRepository _repository;

  MessagingBloc({required MessagingRepository repository})
    : _repository = repository,
      super(MessagingInitial()) {
    on<LoadConversations>(_onLoadConversations);
    on<LoadMessages>(_onLoadMessages);
    on<SendMessage>(_onSendMessage);
    on<MarkAsRead>(_onMarkAsRead);
    on<CountUnread>(_onCountUnread);
  }

  Future<void> _onLoadConversations(
    LoadConversations event,
    Emitter<MessagingState> emit,
  ) async {
    emit(MessagingLoading());
    try {
      final conversations = await _repository.getConversations();
      final unreadCount = await _repository.countUnread();
      emit(ConversationsLoaded(conversations, unreadCount: unreadCount));
    } catch (e) {
      emit(MessagingError(e.toString()));
    }
  }

  Future<void> _onLoadMessages(
    LoadMessages event,
    Emitter<MessagingState> emit,
  ) async {
    emit(MessagingLoading());
    try {
      final messages = await _repository.getMessages(event.conversationId);
      emit(MessagesLoaded(messages, event.conversationId));
    } catch (e) {
      emit(MessagingError(e.toString()));
    }
  }

  Future<void> _onSendMessage(
    SendMessage event,
    Emitter<MessagingState> emit,
  ) async {
    try {
      final message = await _repository.sendMessage(
        conversationId: event.conversationId,
        destinataireId: event.destinataireId,
        contenu: event.contenu,
      );
      emit(MessageSent(message));
      // Recharger les messages
      add(LoadMessages(event.conversationId));
    } catch (e) {
      emit(MessagingError(e.toString()));
    }
  }

  Future<void> _onMarkAsRead(
    MarkAsRead event,
    Emitter<MessagingState> emit,
  ) async {
    try {
      await _repository.markAsRead(event.conversationId);
      add(LoadConversations());
    } catch (e) {
      // Ignorer l'erreur
    }
  }

  Future<void> _onCountUnread(
    CountUnread event,
    Emitter<MessagingState> emit,
  ) async {
    try {
      final count = await _repository.countUnread();
      if (state is ConversationsLoaded) {
        final current = state as ConversationsLoaded;
        emit(ConversationsLoaded(current.conversations, unreadCount: count));
      }
    } catch (e) {
      // Ignorer
    }
  }
}
