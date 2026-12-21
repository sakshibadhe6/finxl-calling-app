import 'dart:async';

import 'package:flutter/material.dart';
import 'chat_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color navy = Color(0xFF174477);

  List<ChatConversation> _conversations = [];
  bool _loadingConversations = true;
  String? _error;

  ChatUser? _selectedUser;
  List<ChatMessage> _messages = [];
  bool _loadingMessages = false;
  bool _sending = false;

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  Timer? _conversationTimer;
  Timer? _threadTimer;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    // Live updates: check for new messages every few seconds.
    _conversationTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadConversations(silent: true),
    );
    _threadTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollThread(),
    );
  }

  @override
  void dispose() {
    _conversationTimer?.cancel();
    _threadTimer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  // ------------------------------------------------------------------
  // Loading
  // ------------------------------------------------------------------

  Future<void> _loadConversations({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loadingConversations = true;
        _error = null;
      });
    }
    try {
      final list = await ChatService.fetchConversations();
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _loadingConversations = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingConversations = false;
        if (!silent) _error = _cleanError(e);
      });
    }
  }

  Future<void> _openChat(ChatUser user) async {
    setState(() {
      _selectedUser = user;
      _messages = [];
      _loadingMessages = true;
    });
    try {
      final msgs = await ChatService.fetchMessages(user.id);
      if (!mounted || _selectedUser?.id != user.id) return;
      setState(() {
        _messages = msgs;
        _loadingMessages = false;
      });
      _scrollToBottom();
      _loadConversations(silent: true); // unread count drops to 0
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMessages = false);
      _showMessage(_cleanError(e));
    }
  }

  /// Fetches only messages newer than the last one we have.
  Future<void> _pollThread() async {
    final user = _selectedUser;
    if (user == null || _loadingMessages || _sending) return;
    try {
      final lastId = _messages.isEmpty ? 0 : _messages.last.id;
      final fresh = await ChatService.fetchMessages(user.id, afterId: lastId);
      if (!mounted || _selectedUser?.id != user.id || fresh.isEmpty) return;
      final known = _messages.map((m) => m.id).toSet();
      final added = fresh.where((m) => !known.contains(m.id)).toList();
      if (added.isEmpty) return;
      setState(() => _messages = [..._messages, ...added]);
      _scrollToBottom();
      _loadConversations(silent: true);
    } catch (_) {
      // network hiccup - try again on the next tick
    }
  }

  // ------------------------------------------------------------------
  // Actions
  // ------------------------------------------------------------------

  Future<void> _send() async {
    final user = _selectedUser;
    final text = _input.text.trim();
    if (user == null || text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final msg = await ChatService.sendMessage(user.id, text);
      if (!mounted) return;
      _input.clear();
      setState(() {
        _messages = [..._messages, msg];
        _sending = false;
      });
      _scrollToBottom();
      _loadConversations(silent: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showMessage(_cleanError(e));
    }
  }

  Future<void> _startNewChat() async {
    List<ChatUser> users;
    try {
      users = await ChatService.fetchUsers();
    } catch (e) {
      _showMessage(_cleanError(e));
      return;
    }
    if (!mounted) return;

    final searchC = TextEditingController();
    final picked = await showDialog<ChatUser>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final q = searchC.text.trim().toLowerCase();
          final shown = users
              .where((u) =>
                  u.name.toLowerCase().contains(q) ||
                  u.role.toLowerCase().contains(q))
              .toList();
          return AlertDialog(
            title: const Text('New message'),
            content: SizedBox(
              width: 380,
              height: 380,
              child: Column(
                children: [
                  TextField(
                    controller: searchC,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search name or role',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: shown.isEmpty
                        ? const Center(child: Text('No one found'))
                        : ListView(
                            children: shown
                                .map(
                                  (u) => ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFFEAF1F9),
                                      child: Icon(Icons.person, color: navy),
                                    ),
                                    title: Text(u.name),
                                    subtitle: Text(u.roleLabel),
                                    onTap: () => Navigator.pop(ctx, u),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      ),
    );

    if (picked != null) _openChat(picked);
  }

  // ------------------------------------------------------------------
  // Formatting
  // ------------------------------------------------------------------

  String _time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $ampm';
  }

  String _shortWhen(DateTime d) {
    final now = DateTime.now();
    final sameDay =
        d.year == now.year && d.month == now.month && d.day == now.day;
    return sameDay ? _time(d) : '${d.day}/${d.month}';
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 2, child: _buildConversationList()),
          const SizedBox(width: 20),
          Expanded(flex: 3, child: _buildThread()),
        ],
      ),
    );
  }

  Widget _buildConversationList() {
    Widget body;

    if (_loadingConversations && _conversations.isEmpty) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 36),
              const SizedBox(height: 8),
              Text(
                'Could not load chats: $_error\nIs the backend running on port 3001?',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              TextButton(
                onPressed: _loadConversations,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    } else if (_conversations.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No conversations yet.\nClick "New" to message someone.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    } else {
      body = ListView(
        children: _conversations.map((c) {
          final selected = _selectedUser?.id == c.user.id;
          return Card(
            elevation: 0,
            color: selected ? const Color(0xFFEAF1F9) : Colors.white,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFEAF1F9),
                child: Icon(Icons.person, color: navy),
              ),
              title: Text(
                c.user.name,
                style: TextStyle(
                  fontWeight: c.unread > 0 ? FontWeight.bold : FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${c.lastFromMe ? 'You: ' : ''}${c.lastMessage}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _shortWhen(c.lastAt),
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  if (c.unread > 0) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${c.unread}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              onTap: () => _openChat(c.user),
            ),
          );
        }).toList(),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Messages',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _startNewChat,
                icon: const Icon(Icons.edit, size: 16),
                label: const Text('New'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildThread() {
    final user = _selectedUser;

    if (user == null) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble_outline, size: 52, color: navy),
              SizedBox(height: 12),
              Text(
                'Select a conversation or click "New"',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFEAF1F9),
                  child: Icon(Icons.person, color: navy),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    Text(
                      user.roleLabel,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Messages
          Expanded(
            child: _loadingMessages
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? const Center(
                        child: Text(
                          'No messages yet. Say hello!',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, i) => _bubble(_messages[i]),
                      ),
          ),

          const Divider(height: 1),

          // Input
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    maxLength: 2000,
                    decoration: InputDecoration(
                      hintText: 'Type a message',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(backgroundColor: navy),
                  icon: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: m.mine ? navy : const Color(0xFFEFF2F6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              m.body,
              style: TextStyle(
                color: m.mine ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _time(m.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: m.mine ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}