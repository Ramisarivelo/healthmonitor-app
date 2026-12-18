// mobile_flutter/lib/features/messaging/presentation/pages/conversation_detail_page.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// BUG-8 FIX [MINEUR] — _isLoading inutilisé (unused_field warning)
//   CAUSE  : Le champ `bool _isLoading = false;` était déclaré mais jamais
//            lu dans build() ni dans aucun BlocBuilder. Le compilateur
//            émettait 2 warnings : unused_field + prefer_final_fields.
//   FIX    : Suppression du champ. Si un indicateur de chargement est
//            nécessaire à l'avenir, utiliser BlocBuilder<MessagingBloc>
//            et tester `state is MessagingLoading` (déjà fait dans build()).
//
// FIX-CONST : Ajout des mot-clés `const` manquants (prefer_const_constructors)
//   Lignes concernées (rapport analyse) : 164, 166, 167
//   Les widgets statiques sans paramètre dynamique sont déclarés `const`.
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../bloc/messaging_bloc.dart';
import '../../data/models/message_model.dart';

class ConversationDetailPage extends StatefulWidget {
  final String conversationId;
  final String patientId;
  final String patientNom;
  final String? medecinId;
  final String medecinNom;

  const ConversationDetailPage({
    super.key,
    required this.conversationId,
    required this.patientId,
    required this.patientNom,
    this.medecinId,
    required this.medecinNom,
  });

  @override
  State<ConversationDetailPage> createState() => _ConversationDetailPageState();
}

class _ConversationDetailPageState extends State<ConversationDetailPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  // BUG-8 FIX : _isLoading supprimé — il n'était jamais lu dans build().
  // L'état de chargement est géré par MessagingLoading via BlocBuilder.

  @override
  void initState() {
    super.initState();
    context.read<MessagingBloc>().add(LoadMessages(widget.conversationId));
    context.read<MessagingBloc>().add(MarkAsRead(widget.conversationId));
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final contenu = _messageController.text.trim();
    if (contenu.isEmpty) return;

    final destinataireId = widget.medecinId ?? widget.patientId;
    context.read<MessagingBloc>().add(
      SendMessage(
        conversationId: widget.conversationId,
        destinataireId: destinataireId,
        contenu: contenu,
      ),
    );

    _messageController.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.medecinId != null
              ? 'Dr. ${widget.medecinNom}'
              : widget.patientNom,
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: BlocListener<MessagingBloc, MessagingState>(
        listener: (context, state) {
          if (state is MessageSent) {
            _scrollToBottom();
          }
          if (state is MessagingError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        },
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<MessagingBloc, MessagingState>(
                builder: (context, state) {
                  if (state is MessagingLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is MessagesLoaded) {
                    if (state.messages.isEmpty) {
                      // FIX-CONST : const ajouté (prefer_const_constructors lignes 164-169)
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // FIX-CONST : const ajouté (ligne 166-168)
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 48,
                              color: AppColors.textTertiary,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Aucun message',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Envoyez un premier message',
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: state.messages.length,
                      itemBuilder: (context, index) {
                        final message = state.messages[index];
                        final isMe = message.expediteurId == widget.patientId;
                        return _MessageBubble(message: message, isMe: isMe);
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
            // Zone de saisie
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.borderLight)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Écrire un message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: const CircleBorder(),
                    ),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const _MessageBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isMe) ...[
            const CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primaryContainer,
              child: Icon(
                Icons.medical_services_rounded,
                size: 12,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isMe
                      ? const Radius.circular(16)
                      : const Radius.circular(4),
                  bottomRight: isMe
                      ? const Radius.circular(4)
                      : const Radius.circular(16),
                ),
                border: isMe ? null : Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    message.contenu,
                    style: TextStyle(
                      color: isMe ? Colors.white : AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.createdAt),
                    style: TextStyle(
                      color: isMe ? Colors.white70 : AppColors.textTertiary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isMe) ...[
            const SizedBox(width: 8),
            const CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person_rounded, size: 12, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
