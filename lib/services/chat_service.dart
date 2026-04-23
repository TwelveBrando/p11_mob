import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_message.dart';
import 'crypto_service.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CryptoService _cryptoService = CryptoService();

  String buildChatId(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> usersStream() {
    return _db.collection('users').orderBy('email').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> chatMetaStream(String chatId) {
    return _db.collection('chats').doc(chatId).snapshots();
  }

  Stream<List<ChatMessage>> messagesStream(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('sentAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) => ChatMessage.fromDoc(doc)).toList(),
        );
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String plainText,
  }) async {
    if (plainText.trim().isEmpty) return;

    final encrypted = _cryptoService.encryptMessage(
      plainText: plainText.trim(),
      chatId: chatId,
    );
    final now = FieldValue.serverTimestamp();
    final chatRef = _db.collection('chats').doc(chatId);

    await _db.runTransaction((tx) async {
      tx.set(chatRef, {
        'participants': [senderId, receiverId],
        'participantMap': {senderId: true, receiverId: true},
        'updatedAt': now,
        'lastMessageCipher': encrypted.cipherText,
        'lastMessageIv': encrypted.ivBase64,
        'lastSenderId': senderId,
        'lastMessageAt': now,
      }, SetOptions(merge: true));

      tx.set(chatRef.collection('messages').doc(), {
        'senderId': senderId,
        'receiverId': receiverId,
        'cipherText': encrypted.cipherText,
        'iv': encrypted.ivBase64,
        'sentAt': now,
      });
    });
  }

  String decrypt({
    required String chatId,
    required String cipherText,
    required String ivBase64,
  }) {
    return _cryptoService.decryptMessage(
      chatId: chatId,
      cipherText: cipherText,
      ivBase64: ivBase64,
    );
  }
}
