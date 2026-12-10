import 'package:flutter/material.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/entities/ticket.dart';

/// Liste de messages. Le demandeur ne voit jamais le nom du technicien : « Équipe technique ».
class ChatMessages extends StatelessWidget {
  const ChatMessages({
    super.key,
    required this.messages,
    required this.me,
    required this.viewer,
    this.emptyText = 'Pas encore de message.',
  });

  final List<TicketComment> messages;
  final AppUser me;
  final UserRole viewer;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(emptyText, style: AppText.body(13, color: AppColors.mute)),
      );
    }
    return Column(
      children: [
        for (final m in messages)
          _Bubble(
            comment: m,
            mine: m.authorId == me.id,
            hideTech:
                viewer == UserRole.reporter &&
                m.authorRole == UserRole.technician,
          ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.comment,
    required this.mine,
    required this.hideTech,
  });

  final TicketComment comment;
  final bool mine;
  final bool hideTech;

  @override
  Widget build(BuildContext context) {
    final name = hideTech ? 'Équipe technique' : comment.authorName;
    final tag = hideTech ? 'FixIt' : comment.authorRole.label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: mine ? TextDirection.rtl : TextDirection.ltr,
        children: [
          FxAvatar(name, size: 30),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: mine ? AppColors.brandSoft : Colors.white,
                border: Border.all(
                  color: mine ? AppColors.brandBorder : AppColors.line,
                ),
                borderRadius: mine
                    ? const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(4),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      )
                    : const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: name,
                      style: AppText.body(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.ink2,
                      ),
                      children: [
                        TextSpan(
                          text: '  $tag',
                          style: AppText.body(
                            10.5,
                            weight: FontWeight.w700,
                            color: AppColors.mute,
                          ),
                        ),
                        TextSpan(
                          text: ' · ${whenLong(comment.createdAt)}',
                          style: AppText.body(11.5, color: AppColors.mute),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(comment.text, style: AppText.body(14, height: 1.35)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Zone d'écriture avec le bouton jaune « envoyer ».
class ChatInput extends StatelessWidget {
  const ChatInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.busy = false,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: (_) => onSend(),
              textInputAction: TextInputAction.send,
              style: AppText.body(14.5),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.body(14.5, color: AppColors.mute),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Envoyer',
            child: Material(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: busy ? null : onSend,
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Center(
                    child: AppIcon('send', size: 16, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
