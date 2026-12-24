import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../social/open_profile.dart';
import '../theme/theme_controller.dart';
import '../widgets/image_provider_for_path.dart';
import '../widgets/novelly_top_bar.dart';
import 'chat_model.dart';
import 'chat_service.dart';

const Color _boiMelaGreen = Color(0xFF1A454F);
const Color _deepTealInk = Color(0xFF12343B);

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    required this.conversation,
    required this.service,
    super.key,
  });

  final ChatConversation conversation;
  final ChatService service;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    if (widget.service.usesMongo) {
      _loadMessages();
      widget.service.refreshPeerProfile(widget.conversation.conversationId);
      _refreshTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _refreshMessagesQuietly(),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.service.markAsRead(widget.conversation.conversationId);
      }
    });
  }

  Future<void> _refreshMessagesQuietly() async {
    if (!mounted) return;
    try {
      await Future.wait([
        widget.service.loadMessages(widget.conversation.conversationId),
        widget.service.refreshPeerProfile(widget.conversation.conversationId),
      ]);
    } catch (_) {
      // Best-effort background refresh for read receipts and new messages.
    }
  }

  Future<void> _loadMessages() async {
    try {
      await widget.service.loadMessages(widget.conversation.conversationId);
    } catch (error) {
      if (mounted) _showMessage('Could not load messages: $error');
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendText([String? overrideText]) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty) return;
    try {
      if (widget.service.usesMongo) {
        await widget.service.sendTextMessageToMongo(
          conversationId: widget.conversation.conversationId,
          text: text,
        );
      } else {
        widget.service.sendTextMessage(
          conversationId: widget.conversation.conversationId,
          text: text,
        );
      }
      if (overrideText == null) _messageController.clear();
    } catch (error) {
      if (mounted) _showMessage('Could not send message: $error');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;
      if (widget.service.usesMongo) {
        await widget.service.sendImageMessageToMongo(
          conversationId: widget.conversation.conversationId,
          imageBytes: await image.readAsBytes(),
          contentType: image.mimeType ?? 'image/jpeg',
        );
      } else {
        widget.service.sendImageMessage(
          conversationId: widget.conversation.conversationId,
          imagePath: image.path,
        );
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not select image: $error');
    }
  }

  Future<void> _promptLinkMessage(NovellyThemeData theme) async {
    final linkController = TextEditingController();
    final submitted = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text(
          'Share link',
          style: TextStyle(color: theme.isDark ? Colors.white : _deepTealInk),
        ),
        content: TextField(
          controller: linkController,
          autofocus: true,
          keyboardType: TextInputType.url,
          style: TextStyle(color: theme.isDark ? Colors.white : _deepTealInk),
          decoration: InputDecoration(
            hintText: 'https://example.com',
            hintStyle: TextStyle(color: theme.mutedColor),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, linkController.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: _boiMelaGreen,
              foregroundColor: theme.accentGold,
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    linkController.dispose();
    if (submitted != null && submitted.isNotEmpty) {
      await _sendText(submitted);
    }
  }

  void _handleAttachmentAction(String action, NovellyThemeData theme) {
    switch (action) {
      case 'photos':
        _pickImage(ImageSource.gallery);
        break;
      case 'camera':
        _pickImage(ImageSource.camera);
        break;
      case 'link':
        _promptLinkMessage(theme);
        break;
      case 'document':
        _showMessage('Document sharing coming soon');
        break;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NovellyThemeData>(
      valueListenable: NovellyThemeController.instance,
      builder: (context, theme, _) {
        return Scaffold(
          backgroundColor: theme.paperColor,
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: theme.gradientColors,
              ),
            ),
            child: Column(
              children: [
                AnimatedBuilder(
                  animation: widget.service,
                  builder: (context, _) {
                    final activeConversation =
                        widget.service.findConversation(
                          widget.conversation.conversationId,
                        ) ??
                        widget.conversation;
                    return _ChatHeader(
                      conversation: activeConversation,
                      theme: theme,
                      onBack: () => Navigator.of(context).maybePop(),
                      onProfileTap: activeConversation.userId.trim().isEmpty
                          ? null
                          : () => openProfileByUid(
                              context,
                              activeConversation.userId,
                            ),
                      onCall: () => _showMessage('Coming soon'),
                      onVideoCall: () => _showMessage('Coming soon'),
                    );
                  },
                ),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        Expanded(
                    child: AnimatedBuilder(
                      animation: widget.service,
                      builder: (context, _) {
                        final messages = widget.service.messagesFor(
                          widget.conversation.conversationId,
                        );
                        if (messages.isEmpty) {
                          return _EmptyConversation(
                            userName: widget.conversation.userName,
                            theme: theme,
                          );
                        }
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final msgIndex = messages.length - index - 1;
                            final message = messages[msgIndex];
                            final prevMessage = msgIndex > 0
                                ? messages[msgIndex - 1]
                                : null;
                            final nextMessage = msgIndex < messages.length - 1
                                ? messages[msgIndex + 1]
                                : null;
                            final outgoing =
                                message.senderId ==
                                widget.service.currentUserId;
                            final isFirstInGroup =
                                prevMessage == null ||
                                prevMessage.senderId != message.senderId;
                            final isLastInGroup =
                                nextMessage == null ||
                                nextMessage.senderId != message.senderId;
                            return _MessageBubble(
                              message: message,
                              outgoing: outgoing,
                              recipientOnline: widget.conversation.isOnline,
                              theme: theme,
                              isFirstInGroup: isFirstInGroup,
                              isLastInGroup: isLastInGroup,
                            );
                          },
                        );
                      },
                    ),
                  ),
                        _MessageComposer(
                          controller: _messageController,
                          theme: theme,
                          onAttachmentSelected: (action) =>
                              _handleAttachmentAction(action, theme),
                          onSend: _sendText,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.conversation,
    required this.theme,
    required this.onBack,
    required this.onProfileTap,
    required this.onCall,
    required this.onVideoCall,
  });

  final ChatConversation conversation;
  final NovellyThemeData theme;
  final VoidCallback onBack;
  final VoidCallback? onProfileTap;
  final VoidCallback onCall;
  final VoidCallback onVideoCall;

  @override
  Widget build(BuildContext context) {
    final fgColor = theme.topBarInkColor;

    return NovellyTopBar(
      theme: theme,
      showBack: true,
      onBack: onBack,
      horizontalPadding: 8,
      topPadding: 6,
      bottomPadding: 10,
      titleWidget: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onProfileTap,
        child: Row(
          children: [
            _ProfileAvatar(
              imagePath: conversation.avatarPath,
              online: conversation.isOnline,
              radius: 20,
              borderColor: theme.topBarGradientColors.first,
              accentGold: theme.inkColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fgColor,
                      fontFamily: 'Georgia',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    conversation.isOnline ? 'Online' : 'Offline',
                    style: TextStyle(
                      color: conversation.isOnline
                          ? const Color(0xFF7BE3AC)
                          : fgColor.withValues(alpha: 0.72),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      trailing: [
        IconButton(
          tooltip: 'Voice call',
          onPressed: onCall,
          color: fgColor,
          icon: const Icon(Icons.call_outlined, size: 22),
        ),
        IconButton(
          tooltip: 'Video call',
          onPressed: onVideoCall,
          color: fgColor,
          icon: const Icon(Icons.videocam_outlined, size: 24),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.outgoing,
    required this.recipientOnline,
    required this.theme,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });

  final ChatMessage message;
  final bool outgoing;
  final bool recipientOnline;
  final NovellyThemeData theme;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  ChatMessageStatus get _effectiveStatus {
    if (message.status == ChatMessageStatus.sent && recipientOnline) {
      return ChatMessageStatus.delivered;
    }
    return message.status;
  }

  @override
  Widget build(BuildContext context) {
    final alignment = outgoing ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = outgoing
        ? _boiMelaGreen
        : (theme.isDark ? theme.cardColor : const Color(0xFFEDE7DC));
    final foregroundColor = outgoing
        ? Colors.white
        : (theme.isDark ? Colors.white : const Color(0xFF202B2D));
    final timeColor = outgoing
        ? Colors.white.withValues(alpha: 0.72)
        : theme.mutedColor;
    final isImage = message.type == ChatMessageType.image;

    return Align(
      alignment: alignment,
      child: Padding(
        padding: EdgeInsets.only(bottom: isLastInGroup ? 8 : 3),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * (isImage ? 0.74 : 0.8),
          ),
          child: Container(
            padding: isImage
                ? const EdgeInsets.all(3)
                : const EdgeInsets.fromLTRB(11, 7, 10, 6),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(!outgoing && isFirstInGroup ? 4 : 14),
                topRight: Radius.circular(outgoing && isFirstInGroup ? 4 : 14),
                bottomLeft: const Radius.circular(14),
                bottomRight: const Radius.circular(14),
              ),
              border: outgoing ? null : Border.all(color: theme.lineColor),
            ),
            child: isImage
                ? _SharedImage(
                    path: message.imagePath,
                    imageBytes: message.imageBytes,
                    timeText: _formatMessageTime(message.sentAt),
                    outgoing: outgoing,
                    status: _effectiveStatus,
                    seenColor: theme.accentGold,
                  )
                : _InlineTimestampText(
                    text: message.text ?? '',
                    timeText: _formatMessageTime(message.sentAt),
                    outgoing: outgoing,
                    status: _effectiveStatus,
                    textColor: foregroundColor,
                    timeColor: timeColor,
                    seenColor: theme.accentGold,
                    linkColor: outgoing
                        ? theme.accentGold
                        : (theme.isDark ? theme.accentGold : _boiMelaGreen),
                  ),
          ),
        ),
      ),
    );
  }
}

class _MessageStatusIcon extends StatelessWidget {
  const _MessageStatusIcon({
    required this.status,
    required this.seenColor,
    required this.mutedColor,
  });

  final ChatMessageStatus status;
  final Color seenColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ChatMessageStatus.sending => Icon(
        Icons.access_time_rounded,
        size: 13,
        color: mutedColor,
      ),
      ChatMessageStatus.sent => Icon(
        Icons.done_rounded,
        size: 14,
        color: mutedColor,
      ),
      ChatMessageStatus.delivered => Icon(
        Icons.done_all_rounded,
        size: 14,
        color: mutedColor,
      ),
      ChatMessageStatus.seen => Icon(
        Icons.done_all_rounded,
        size: 14,
        color: seenColor,
      ),
    };
  }
}

class _InlineTimestampText extends StatelessWidget {
  const _InlineTimestampText({
    required this.text,
    required this.timeText,
    required this.outgoing,
    required this.status,
    required this.textColor,
    required this.timeColor,
    required this.seenColor,
    required this.linkColor,
  });

  final String text;
  final String timeText;
  final bool outgoing;
  final ChatMessageStatus status;
  final Color textColor;
  final Color timeColor;
  final Color seenColor;
  final Color linkColor;

  @override
  Widget build(BuildContext context) {
    final looksLikeUrl =
        text.startsWith('http://') || text.startsWith('https://');

    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 7,
      runSpacing: 2,
      children: [
        Text(
          text,
          style: TextStyle(
            color: looksLikeUrl ? linkColor : textColor,
            decoration: looksLikeUrl
                ? TextDecoration.underline
                : TextDecoration.none,
            decorationColor: linkColor,
            fontSize: 14.5,
            height: 1.35,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                timeText,
                style: TextStyle(color: timeColor, fontSize: 10.5, height: 1),
              ),
              if (outgoing) ...[
                const SizedBox(width: 3),
                _MessageStatusIcon(
                  status: status,
                  seenColor: seenColor,
                  mutedColor: timeColor,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SharedImage extends StatelessWidget {
  const _SharedImage({
    required this.timeText,
    required this.outgoing,
    required this.status,
    required this.seenColor,
    this.path,
    this.imageBytes,
  });

  final String? path;
  final Uint8List? imageBytes;
  final String timeText;
  final bool outgoing;
  final ChatMessageStatus status;
  final Color seenColor;

  ImageProvider<Object> _provider() => imageBytes != null
      ? MemoryImage(imageBytes!)
      : imageProviderForPath(path!);

  void _openPreview(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image(image: _provider(), fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openPreview(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: Image(
                image: _provider(),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => SizedBox(
                  width: 220,
                  height: 140,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: seenColor,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 6,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        height: 1,
                      ),
                    ),
                    if (outgoing) ...[
                      const SizedBox(width: 3),
                      _MessageStatusIcon(
                        status: status,
                        seenColor: seenColor,
                        mutedColor: Colors.white.withValues(alpha: 0.78),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.theme,
    required this.onAttachmentSelected,
    required this.onSend,
  });

  final TextEditingController controller;
  final NovellyThemeData theme;
  final ValueChanged<String> onAttachmentSelected;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final pillColor = theme.cardColor;
    final iconColor = theme.isDark ? theme.accentGold : _boiMelaGreen;
    final textColor = theme.isDark ? Colors.white : _deepTealInk;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      decoration: BoxDecoration(
        color: theme.paperColor.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: theme.lineColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.lineColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PopupMenuButton<String>(
                    tooltip: 'Attach',
                    color: theme.cardColor,
                    offset: const Offset(0, -195),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: theme.lineColor),
                    ),
                    icon: Icon(Icons.add_rounded, color: iconColor, size: 24),
                    onSelected: onAttachmentSelected,
                    itemBuilder: (_) => [
                      _menuItem(
                        value: 'photos',
                        icon: Icons.photo_library_outlined,
                        label: 'Photos',
                        iconColor: iconColor,
                        textColor: textColor,
                      ),
                      _menuItem(
                        value: 'camera',
                        icon: Icons.camera_alt_outlined,
                        label: 'Camera',
                        iconColor: iconColor,
                        textColor: textColor,
                      ),
                      _menuItem(
                        value: 'link',
                        icon: Icons.link_rounded,
                        label: 'Link',
                        iconColor: iconColor,
                        textColor: textColor,
                      ),
                      _menuItem(
                        value: 'document',
                        icon: Icons.insert_drive_file_outlined,
                        label: 'Document',
                        iconColor: iconColor,
                        textColor: textColor,
                      ),
                    ],
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => onSend(),
                      style: TextStyle(color: textColor, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Message',
                        hintStyle: TextStyle(
                          color: theme.mutedColor,
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 45,
            height: 45,
            child: FilledButton(
              onPressed: onSend,
              style: FilledButton.styleFrom(
                backgroundColor: _boiMelaGreen,
                foregroundColor: theme.accentGold,
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              child: const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem({
    required String value,
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color textColor,
  }) => PopupMenuItem<String>(
    value: value,
    height: 40,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({required this.userName, required this.theme});

  final String userName;
  final NovellyThemeData theme;

  @override
  Widget build(BuildContext context) {
    final titleColor = theme.isDark ? Colors.white : _deepTealInk;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, color: theme.accentGold, size: 42),
            const SizedBox(height: 12),
            Text(
              'Start the conversation',
              style: TextStyle(
                color: titleColor,
                fontFamily: 'Georgia',
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Send a message to $userName to begin.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.mutedColor),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatMessageTime(DateTime time) {
  final bdt = time.toUtc().add(const Duration(hours: 6));
  final hour = bdt.hour % 12 == 0 ? 12 : bdt.hour % 12;
  final period = bdt.hour < 12 ? 'AM' : 'PM';
  return '$hour:${bdt.minute.toString().padLeft(2, '0')} $period';
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.imagePath,
    required this.online,
    required this.radius,
    required this.borderColor,
    required this.accentGold,
  });

  final String? imagePath;
  final bool online;
  final double radius;
  final Color borderColor;
  final Color accentGold;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      CircleAvatar(
        radius: radius,
        backgroundColor: _boiMelaGreen,
        child: imagePath == null || imagePath!.trim().isEmpty
            ? Icon(Icons.person, color: accentGold, size: radius * 1.15)
            : ClipOval(
                child: Image(
                  image: imageProviderForPath(imagePath!),
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.person,
                    color: accentGold,
                    size: radius * 1.15,
                  ),
                ),
              ),
      ),
      if (online)
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: const Color(0xFF3D936A),
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 2),
            ),
          ),
        ),
    ],
  );
}
