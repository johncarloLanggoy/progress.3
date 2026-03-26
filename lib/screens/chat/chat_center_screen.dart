// screens/chat/chat_center_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/chat_service.dart';
import '../../services/app_state.dart';
import '../../models/chat_model.dart';
import '../../models/user_model.dart';
import '../../utils/colors.dart';
import 'chat_detail_screen.dart';

class ChatCenterScreen extends StatefulWidget {
  const ChatCenterScreen({super.key});

  @override
  State<ChatCenterScreen> createState() => _ChatCenterScreenState();
}

class _ChatCenterScreenState extends State<ChatCenterScreen> {
  final ChatService _chatService = ChatService();
  List<ChatConversation> _conversations = [];
  bool _isLoading = true;
  String? _error;
  Stream? _conversationsStream;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _checkAuthAndLoad();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _checkAuthAndLoad() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!_isDisposed && mounted) {
        setState(() {
          _error = 'Please log in to view messages';
          _isLoading = false;
        });
      }
      return;
    }
    _setupConversationsListener();
  }

  void _setupConversationsListener() {
    _conversationsStream = _chatService.getConversationsStream();
    _conversationsStream?.listen((conversations) {
      if (!_isDisposed && mounted) {
        setState(() {
          _conversations = conversations;
          _isLoading = false;
          _error = null;
        });
      }
    }, onError: (error) {
      print('Error loading conversations: $error');
      if (!_isDisposed && mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load conversations. Please check your internet connection.';
        });
      }
    });
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted || _isDisposed) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: BK.card,
        content: Text(
          message,
          style: TextStyle(color: isError ? BK.error : BK.success),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _deleteConversation(ChatConversation conversation) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BK.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Delete Conversation',
          style: TextStyle(color: BK.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete your conversation with ${conversation.otherUserName}?',
          style: TextStyle(color: BK.sub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: BK.sub)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: BK.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      try {
        setState(() {
          _isLoading = true;
        });

        final otherUser = AppState.getUserById(conversation.otherUserId);
        if (otherUser != null) {
          await _chatService.deleteConversation(otherUser);
          _showMessage('Conversation deleted successfully');
        }

        // Refresh the list
        _setupConversationsListener();
      } catch (e) {
        _showMessage('Failed to delete conversation: $e', isError: true);
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _startNewChat() async {
    final currentUser = AppState.currentUser;
    if (currentUser == null) {
      _showMessage('Please log in to start a chat', isError: true);
      return;
    }

    final otherUsers = AppState.otherUsers.where((user) {
      final hasConversation = _conversations.any((conv) => conv.otherUserId == user.uid);
      return !hasConversation && user.uid != currentUser.uid;
    }).toList();

    if (!mounted || _isDisposed) return;

    await showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BK.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Start a New Chat',
                style: TextStyle(
                  color: BK.text,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (otherUsers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 48,
                        color: BK.sub.withOpacity(0.3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No users available',
                        style: TextStyle(
                          color: BK.text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All users are already in your chats!',
                        style: TextStyle(color: BK.sub, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.6,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: otherUsers.length,
                    itemBuilder: (context, index) {
                      final user = otherUsers[index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          _handleStartChat(user);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BK.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: BK.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [BK.accent, BK.pink],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.username,
                                      style: TextStyle(
                                        color: BK.text,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      user.handle,
                                      style: TextStyle(
                                        color: BK.sub,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (user.bio.isNotEmpty && user.bio != 'New to BLYNK! 🎮')
                                      Text(
                                        user.bio,
                                        style: TextStyle(
                                          color: BK.sub,
                                          fontSize: 11,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: BK.sub,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleStartChat(UserModel user) async {
    _showMessage('Creating conversation...', isError: false);

    try {
      await _chatService.createEmptyConversation(user);

      if (!_isDisposed && mounted) {
        await Future.delayed(const Duration(milliseconds: 200));

        if (!_isDisposed && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                otherUser: user,
              ),
            ),
          );
          _refreshConversations();
        }
      }
    } catch (e) {
      if (!_isDisposed && mounted) {
        _showMessage('Failed to start chat: $e', isError: true);
      }
    }
  }

  String _formatTime(DateTime? time) {
    if (time == null) return '';
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${diff.inDays ~/ 7}w ago';
  }

  void _refreshConversations() {
    if (_isDisposed || !mounted) return;
    setState(() {
      _isLoading = true;
    });
    _setupConversationsListener();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        elevation: 0,
        title: Text(
          'Messages',
          style: TextStyle(
            color: BK.text,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: BK.text),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: BK.accent, size: 28),
            onPressed: _startNewChat,
            tooltip: 'New Chat',
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: BK.accent),
            onPressed: _refreshConversations,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            SizedBox(height: 16),
            Text(
              'Loading messages...',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: BK.error.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Error',
              style: TextStyle(
                color: BK.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _error!,
                style: TextStyle(color: BK.sub, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _refreshConversations,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BK.accent, BK.pink],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_conversations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: BK.sub.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No messages yet',
              style: TextStyle(
                color: BK.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a conversation with fellow gamers!',
              style: TextStyle(color: BK.sub, fontSize: 14),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _startNewChat,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BK.accent, BK.pink],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Start a Chat',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _refreshConversations();
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _conversations.length,
        itemBuilder: (context, index) {
          final conv = _conversations[index];
          final unreadCount = conv.unreadCount;

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () async {
                final otherUser = AppState.getUserById(conv.otherUserId);
                if (otherUser != null) {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatDetailScreen(
                        otherUser: otherUser,
                      ),
                    ),
                  );
                  if (result == true && !_isDisposed && mounted) {
                    _refreshConversations();
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BK.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: unreadCount > 0
                        ? BK.accent.withOpacity(0.5)
                        : BK.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [BK.accent, BK.pink],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  conv.otherUserName,
                                  style: TextStyle(
                                    color: BK.text,
                                    fontWeight: unreadCount > 0
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (unreadCount > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BK.accent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (conv.lastMessage?.senderId == AppState.currentUser?.uid)
                                const Icon(
                                  Icons.check,
                                  size: 12,
                                  color: Colors.grey,
                                ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  conv.lastMessage?.text ?? 'No messages yet',
                                  style: TextStyle(
                                    color: BK.sub,
                                    fontSize: 12,
                                    fontWeight: unreadCount > 0
                                        ? FontWeight.w500
                                        : FontWeight.normal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (conv.lastMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          _formatTime(conv.lastMessage!.timestamp),
                          style: TextStyle(
                            color: BK.sub,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    // DELETE BUTTON - Visible and always present
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        color: BK.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: BK.error,
                          size: 20,
                        ),
                        onPressed: () async {
                          await _deleteConversation(conv);
                        },
                        tooltip: 'Delete conversation',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}