import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_service.dart';

class ChatUser {
  final int id;
  final String name;
  final String role;

  ChatUser({required this.id, required this.name, required this.role});

  factory ChatUser.fromJson(Map<String, dynamic> j) => ChatUser(
        id: j['id'],
        name: j['name'] ?? '',
        role: j['role'] ?? '',
      );

  /// "operations" -> "Operations"
  String get roleLabel =>
      role.isEmpty ? '' : role[0].toUpperCase() + role.substring(1);
}

class ChatConversation {
  final ChatUser user;
  final String lastMessage;
  final DateTime lastAt;
  final bool lastFromMe;
  final int unread;

  ChatConversation({
    required this.user,
    required this.lastMessage,
    required this.lastAt,
    required this.lastFromMe,
    required this.unread,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> j) =>
      ChatConversation(
        user: ChatUser.fromJson(j['user']),
        lastMessage: j['lastMessage'] ?? '',
        lastAt: DateTime.tryParse(j['lastAt'] ?? '')?.toLocal() ??
            DateTime.now(),
        lastFromMe: j['lastFromMe'] ?? false,
        unread: j['unread'] ?? 0,
      );
}

class ChatMessage {
  final int id;
  final String body;
  final DateTime createdAt;
  final bool mine;

  ChatMessage({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.mine,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'],
        body: j['body'] ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] ?? '')?.toLocal() ??
            DateTime.now(),
        mine: j['mine'] ?? false,
      );
}

/// Talks to the chat endpoints on the FinXL backend.
class ChatService {
  static String get _base => AuthService.baseUrl; // http://localhost:3001/api

  static Map<String, dynamic> _decode(http.Response r) {
    final data = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode >= 400 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Something went wrong');
    }
    return data;
  }

  /// People you can start a chat with.
  static Future<List<ChatUser>> fetchUsers({String? search}) async {
    final uri = Uri.parse('$_base/chat/users').replace(
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final r = await http.get(uri, headers: AuthService.authHeaders);
    return (_decode(r)['users'] as List)
        .map((e) => ChatUser.fromJson(e))
        .toList();
  }

  static Future<List<ChatConversation>> fetchConversations() async {
    final r = await http.get(Uri.parse('$_base/chat/conversations'),
        headers: AuthService.authHeaders);
    return (_decode(r)['conversations'] as List)
        .map((e) => ChatConversation.fromJson(e))
        .toList();
  }

  /// Total unread messages (for the sidebar badge).
  static Future<int> fetchUnreadCount() async {
    final r = await http.get(Uri.parse('$_base/chat/unread'),
        headers: AuthService.authHeaders);
    return _decode(r)['unread'] as int;
  }

  /// Messages with one person. Pass [afterId] to get only newer messages.
  /// Opening a chat marks their messages as read.
  static Future<List<ChatMessage>> fetchMessages(
    int userId, {
    int? afterId,
  }) async {
    final uri = Uri.parse('$_base/chat/messages/$userId').replace(
      queryParameters: {
        if (afterId != null && afterId > 0) 'after': '$afterId',
      },
    );
    final r = await http.get(uri, headers: AuthService.authHeaders);
    return (_decode(r)['messages'] as List)
        .map((e) => ChatMessage.fromJson(e))
        .toList();
  }

  static Future<ChatMessage> sendMessage(int toUserId, String body) async {
    final r = await http.post(Uri.parse('$_base/chat/messages'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'to': toUserId, 'body': body}));
    return ChatMessage.fromJson(_decode(r)['message']);
  }
}