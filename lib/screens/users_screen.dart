import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchCtrl = TextEditingController();
  final _authService = AuthService();
  final _chatService = ChatService();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Scaffold(body: Center(child: Text('Нет авторизации')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Пользователи'),
        actions: [
          IconButton(
            onPressed: _authService.logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск по email',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.usersStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Ошибка: ${snapshot.error}'));
                }

                final users = snapshot.data?.docs
                        .map((doc) => AppUser.fromDoc(doc))
                        .where((u) => u.uid != currentUser.uid)
                        .where(
                          (u) => _query.isEmpty
                              ? true
                              : u.email.toLowerCase().contains(_query),
                        )
                        .toList() ??
                    [];

                if (users.isEmpty) {
                  return const Center(child: Text('Пользователи не найдены'));
                }

                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final user = users[index];
                    final chatId =
                        _chatService.buildChatId(currentUser.uid, user.uid);

                    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: _chatService.chatMetaStream(chatId),
                      builder: (context, chatSnapshot) {
                        String subtitle = 'Начать диалог';
                        final chatData = chatSnapshot.data?.data();
                        if (chatData != null &&
                            chatData['lastMessageCipher'] != null &&
                            chatData['lastMessageIv'] != null) {
                          subtitle = _chatService.decrypt(
                            chatId: chatId,
                            cipherText: chatData['lastMessageCipher'] as String,
                            ivBase64: chatData['lastMessageIv'] as String,
                          );
                        }

                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              user.email.isNotEmpty
                                  ? user.email[0].toUpperCase()
                                  : '?',
                            ),
                          ),
                          title: Text(user.email),
                          subtitle: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(peerUser: user),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
