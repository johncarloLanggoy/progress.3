import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/colors.dart';
import '../screens/chat/chat_center_screen.dart';

class ChatFloatingButton extends StatefulWidget {
  final VoidCallback? onTap;
  const ChatFloatingButton({super.key, this.onTap});

  @override
  State<ChatFloatingButton> createState() => _ChatFloatingButtonState();
}

class _ChatFloatingButtonState extends State<ChatFloatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  Stream<int>? _unreadCountStream;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _controller.forward();
    _setupUnreadCountListener();
  }

  void _setupUnreadCountListener() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    _unreadCountStream = FirebaseFirestore.instance
        .collection('chats')
        .doc(currentUser.uid)
        .collection('conversations')
        .snapshots()
        .map((snapshot) {
      int totalUnread = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        // Check if there are unread messages in this conversation
        final hasUnread = data['hasUnread'] ?? false;

        if (hasUnread) {
          totalUnread++;
        }
      }

      print('📬 Unread conversations count: $totalUnread');
      return totalUnread;
    });
  }

  String _formatCount(int count) {
    if (count == 0) return '';
    if (count > 99) return '99+';
    return count.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: StreamBuilder<int>(
            stream: _unreadCountStream,
            initialData: 0,
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              final countText = _formatCount(unreadCount);
              final hasUnread = unreadCount > 0;

              return GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChatCenterScreen(),
                    ),
                  );
                  // Refresh unread count after returning from chat
                  _setupUnreadCountListener();
                  setState(() {});
                },
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BK.accent, BK.pink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: BK.accent.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(
                          Icons.chat_bubble_outline,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      if (hasUnread)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 20,
                              minHeight: 20,
                            ),
                            child: Center(
                              child: Text(
                                countText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}