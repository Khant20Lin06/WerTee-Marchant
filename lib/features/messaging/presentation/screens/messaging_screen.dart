import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../domain/entities/conversation.dart';
import '../providers/messaging_provider.dart';

class MessagingScreen extends ConsumerStatefulWidget {
  const MessagingScreen({super.key});

  @override
  ConsumerState<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends ConsumerState<MessagingScreen> {
  Conversation? _active;

  @override
  Widget build(BuildContext context) {
    final state    = ref.watch(conversationListProvider);
    final notifier = ref.read(conversationListProvider.notifier);
    final isWide   = MediaQuery.of(context).size.width >= 768;

    return ResponsiveScaffold(
      title: 'Messages',
      sidebar: const MerchantSidebar(),
      body: isWide
          ? Row(children: [
              SizedBox(
                width: 300,
                child: _ConversationList(
                  state: state,
                  activeId: _active?.conversationId,
                  onSelect: (c) => setState(() => _active = c),
                  onRefresh: notifier.load,
                ),
              ),
              VerticalDivider(width: 1, color: context.appColors.border),
              Expanded(
                child: _active == null
                    ? const _SelectPrompt()
                    : _ChatPane(
                        key: ValueKey(_active!.conversationId),
                        conversation: _active!,
                      ),
              ),
            ])
          : _active == null
              ? _ConversationList(
                  state: state,
                  activeId: null,
                  onSelect: (c) => setState(() => _active = c),
                  onRefresh: notifier.load,
                )
              : _ChatPane(
                  key: ValueKey(_active!.conversationId),
                  conversation: _active!,
                  onBack: () => setState(() => _active = null),
                ),
    );
  }
}

// ── Conversation list ─────────────────────────────────────────────────────────

class _ConversationList extends ConsumerWidget {
  const _ConversationList({
    required this.state,
    required this.activeId,
    required this.onSelect,
    required this.onRefresh,
  });
  final ConversationListState state;
  final String? activeId;
  final void Function(Conversation) onSelect;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.appColors;
    final hasUnread = state.conversations.any((conv) => conv.unreadCount > 0);
    return Container(
      color: c.card,
      child: Column(children: [
        // Search bar (UI only — filter locally)
        Padding(
          padding: const EdgeInsets.fromLTRB(
              Spacing.md, Spacing.md, Spacing.md, 0),
          child: Row(children: [
            Expanded(
              child: TextField(
                style: AppTextStyles.body,
                decoration: InputDecoration(
                  hintText: 'Search…',
                  hintStyle: AppTextStyles.meta,
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 18, color: c.textMuted),
                  filled: true,
                  fillColor: c.subtle,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: Spacing.xs),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Spacing.radiusMd),
                    borderSide: BorderSide(color: c.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Spacing.radiusMd),
                    borderSide: BorderSide(color: c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Spacing.radiusMd),
                    borderSide: const BorderSide(
                        color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
            ),
          ]),
        ),
        if (hasUnread)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.md, Spacing.xs, Spacing.md, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      ref.read(conversationListProvider.notifier).markAllRead(),
                  child: Text('Mark all read',
                      style: AppTextStyles.meta
                          .copyWith(color: AppColors.primary)),
                ),
              ],
            ),
          ),
        Divider(height: 1, color: c.border),
        Expanded(child: _buildList(c)),
      ]),
    );
  }

  Widget _buildList(AppColorSet c) {
    if (state.isLoading && state.conversations.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.conversations.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded,
              size: 40, color: c.textMuted),
          const SizedBox(height: Spacing.sm),
          Text(state.errorMessage!, style: AppTextStyles.meta),
          TextButton(onPressed: onRefresh, child: const Text('Retry')),
        ]),
      );
    }
    if (state.conversations.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.chat_bubble_outline_rounded,
              size: 40, color: c.textMuted.withAlpha(120)),
          const SizedBox(height: Spacing.sm),
          const Text('No conversations', style: AppTextStyles.meta),
        ]),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        itemCount: state.conversations.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, indent: 68, color: c.border),
        itemBuilder: (_, i) {
          final c = state.conversations[i];
          return _ConversationTile(
            conversation: c,
            isActive: c.conversationId == activeId,
            onTap: () => onSelect(c),
          );
        },
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.isActive,
    required this.onTap,
  });
  final Conversation conversation;
  final bool isActive;
  final VoidCallback onTap;

  static const _avatarColors = [
    AppColors.primary,
    AppColors.success,
    AppColors.pickup,
    AppColors.statusConfirmed,
    AppColors.warning,
  ];

  Color get _avatarColor {
    final idx = conversation.conversationId.codeUnits.fold(0, (a, b) => a + b);
    return _avatarColors[idx % _avatarColors.length];
  }

  @override
  Widget build(BuildContext context) {
    final c    = conversation;
    final diff = DateTime.now().difference(c.lastMessageAt ?? c.updatedAt);
    final time = diff.inMinutes < 60
        ? '${diff.inMinutes}m'
        : diff.inHours < 24
            ? '${diff.inHours}h'
            : DateFormat('d MMM').format(c.lastMessageAt ?? c.updatedAt);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: isActive ? context.appColors.brandMuted : Colors.transparent,
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        child: Row(children: [
          // Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _avatarColor.withAlpha(30),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                c.orderCode.isNotEmpty ? c.orderCode[0] : '#',
                style: AppTextStyles.sectionHead
                    .copyWith(color: _avatarColor, fontSize: 16),
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      c.displayTitle,
                      style: AppTextStyles.cardTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(time, style: AppTextStyles.meta),
                ]),
                const SizedBox(height: 2),
                Row(children: [
                  Expanded(
                    child: Text(
                      c.preview ?? 'No messages yet',
                      style: AppTextStyles.meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (c.unreadCount > 0)
                    Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${c.unreadCount}',
                            style: AppTextStyles.eyebrow.copyWith(
                              color: Colors.white,
                              fontSize: 9,
                            )),
                      ),
                    ),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Chat pane ─────────────────────────────────────────────────────────────────

class _ChatPane extends ConsumerStatefulWidget {
  const _ChatPane({
    required this.conversation,
    this.onBack,
    super.key,
  });
  final Conversation conversation;
  final VoidCallback? onBack;

  @override
  ConsumerState<_ChatPane> createState() => _ChatPaneState();
}

class _ChatPaneState extends ConsumerState<_ChatPane> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatId   = widget.conversation.conversationId;
    final state    = ref.watch(chatControllerProvider(chatId));
    final notifier = ref.read(chatControllerProvider(chatId).notifier);

    // Scroll down whenever new messages arrive
    ref.listen(chatControllerProvider(chatId), (prev, next) {
      if ((prev?.messages.length ?? 0) < next.messages.length) {
        _scrollToBottom();
      }
    });

    return Column(children: [
      // Header
      _ChatHeader(
        conversation: widget.conversation,
        onBack: widget.onBack,
      ),
      // Messages
      Expanded(
        child: state.isLoading && state.messages.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : state.messages.isEmpty
                ? const Center(
                    child: Text('No messages yet.', style: AppTextStyles.meta))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(Spacing.md),
                    itemCount: state.messages.length,
                    itemBuilder: (_, i) =>
                        _Bubble(message: state.messages[i]),
                  ),
      ),
      // Error banner
      if (state.errorMessage != null)
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.xs),
          color: context.appColors.dangerBg,
          child: Text(state.errorMessage!,
              style:
                  AppTextStyles.meta.copyWith(color: AppColors.danger)),
        ),
      // Input
      _ChatInput(
        controller: _ctrl,
        isSending: state.isSending,
        onSend: () async {
          final text = _ctrl.text;
          _ctrl.clear();
          await notifier.send(text);
        },
      ),
    ]);
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.conversation, this.onBack});
  final Conversation conversation;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: context.appColors.card,
        border: Border(bottom: BorderSide(color: context.appColors.border)),
      ),
      child: Row(children: [
        if (onBack != null) ...[
          GestureDetector(
            onTap: onBack,
            child: Icon(Icons.arrow_back_rounded,
                size: 20, color: context.appColors.textPrimary),
          ),
          const SizedBox(width: Spacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(conversation.displayTitle,
                  style: AppTextStyles.cardTitle),
              Text('Order ${conversation.orderCode}',
                  style: AppTextStyles.meta
                      .copyWith(color: AppColors.primary)),
            ],
          ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final own = message.isOwnMessage;
    final c = context.appColors;
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: Spacing.sm),
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: own ? AppColors.primary : c.card,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: own ? null : Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment:
              own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!own && message.senderDisplayName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  message.senderDisplayName!,
                  style: AppTextStyles.eyebrow
                      .copyWith(color: AppColors.primary, fontSize: 9),
                ),
              ),
            Text(
              message.isDeleted ? '(deleted)' : message.body,
              style: AppTextStyles.body.copyWith(
                color: own
                    ? Colors.white
                    : message.isDeleted
                        ? c.textMuted
                        : c.textPrimary,
                fontSize: 13,
                fontStyle: message.isDeleted
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat('HH:mm').format(message.createdAt),
              style: AppTextStyles.meta.copyWith(
                fontSize: 9,
                color: own ? Colors.white.withAlpha(160) : c.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatInput extends StatelessWidget {
  const _ChatInput({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: controller,
            style: AppTextStyles.body,
            onSubmitted: (_) => onSend(),
            maxLines: null,
            decoration: InputDecoration(
              hintText: 'Type a message…',
              hintStyle: AppTextStyles.meta,
              filled: true,
              fillColor: c.subtle,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: Spacing.md, vertical: Spacing.sm),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: BorderSide(color: c.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
                borderSide: const BorderSide(
                    color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        GestureDetector(
          onTap: isSending ? null : onSend,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isSending ? c.textMuted : AppColors.primary,
              borderRadius: BorderRadius.circular(Spacing.radiusMd),
            ),
            child: isSending
                ? const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.send_rounded,
                    size: 18, color: Colors.white),
          ),
        ),
      ]),
    );
  }
}

// ── Select prompt ─────────────────────────────────────────────────────────────

class _SelectPrompt extends StatelessWidget {
  const _SelectPrompt();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.chat_bubble_outline_rounded,
            size: 56, color: context.appColors.textMuted.withAlpha(120)),
        const SizedBox(height: Spacing.base),
        const Text('Select a conversation',
            style: AppTextStyles.sectionHead),
        Text('Choose from the list on the left.',
            style: AppTextStyles.body.copyWith(color: context.appColors.textMuted)),
      ]),
    );
  }
}
