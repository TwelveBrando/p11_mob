import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String cipherText;
  final String ivBase64;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.cipherText,
    required this.ivBase64,
    required this.sentAt,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '',
      cipherText: data['cipherText'] as String? ?? '',
      ivBase64: data['iv'] as String? ?? '',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
