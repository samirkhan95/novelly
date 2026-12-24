import 'package:flutter/foundation.dart';

@immutable
class ChatConversation {
  const ChatConversation({
    required this.conversationId,
    required this.userId,
    required this.userName,
    this.avatarPath,
    this.isOnline = false,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  final String conversationId;
  final String userId;
  final String userName;
  final String? avatarPath;
  final bool isOnline;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadCount;

  ChatConversation copyWith({
    String? avatarPath,
    bool? isOnline,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) => ChatConversation(
    conversationId: conversationId,
    userId: userId,
    userName: userName,
    avatarPath: avatarPath ?? this.avatarPath,
    isOnline: isOnline ?? this.isOnline,
    lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    unreadCount: unreadCount ?? this.unreadCount,
  );
}

enum ChatMessageType { text, image }

enum ChatMessageStatus { sending, sent, delivered, seen }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.sentAt,
    this.text,
    this.imagePath,
    this.imageBytes,
    this.status = ChatMessageStatus.sent,
  }) : assert(
         type == ChatMessageType.text
             ? text != null
             : imagePath != null || imageBytes != null,
       );

  final String messageId;
  final String conversationId;
  final String senderId;
  final ChatMessageType type;
  final String? text;
  final String? imagePath;
  final Uint8List? imageBytes;
  final DateTime sentAt;
  final ChatMessageStatus status;

  ChatMessage copyWith({ChatMessageStatus? status}) => ChatMessage(
    messageId: messageId,
    conversationId: conversationId,
    senderId: senderId,
    type: type,
    sentAt: sentAt,
    text: text,
    imagePath: imagePath,
    imageBytes: imageBytes,
    status: status ?? this.status,
  );
}
