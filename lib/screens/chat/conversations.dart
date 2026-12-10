import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../widgets/ui.dart';
import 'chat_screen.dart';

/// Inbox of every thread the signed-in user is part of.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final conversations = state.myConversations;
    final me = state.me;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Messages',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  state.unreadCount > 0
                      ? '${state.unreadCount} unread message${state.unreadCount == 1 ? '' : 's'}'
                      : 'All caught up',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: conversations.isEmpty
                ? EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'No messages yet',
                    message: me.isMaid
                        ? 'When you apply to a job, a chat with the employer opens here.'
                        : 'Message a maid or review an applicant to start a conversation.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 8, bottom: 100),
                    itemCount: conversations.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      indent: 82,
                      color: AppColors.border,
                    ),
                    itemBuilder: (context, i) {
                      final conv = conversations[i];
                      final other = state.userById(conv.otherPartyId(me.id));
                      final last = conv.lastMessage;
                      final unread = conv.unreadFor(me.id);
                      if (other == null) return const SizedBox.shrink();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        leading: AppAvatar(user: other, size: 50),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                other.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            if (last != null)
                              Text(
                                last.timeLabel,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  last?.text ?? 'No messages yet',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: unread > 0
                                        ? AppColors.textDark
                                        : AppColors.textMuted,
                                    fontWeight: unread > 0
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$unread',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(conversationId: conv.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
