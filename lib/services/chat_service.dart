// services/chat_service.dart
import 'dart:async';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import 'app_state.dart';
import 'firebase_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  // Cache for conversations to avoid repeated fetching
  final Map<String, List<ChatConversation>> _conversationCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 2);

  Stream<List<ChatMessage>> getMessages(UserModel otherUser) {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return Stream.empty();
    return FirebaseService.getMessages(currentUserId, otherUser.uid);
  }

  Future<void> sendMessage({
    required String receiverId,
    required String receiverName,
    required String receiverHandle,
    required String text,
  }) async {
    final currentUser = AppState.currentUser;
    if (currentUser == null) return;

    await FirebaseService.sendMessage(
      senderId: currentUser.uid,
      senderName: currentUser.username,
      receiverId: receiverId,
      receiverName: receiverName,
      receiverHandle: receiverHandle,
      text: text,
    );

    // Invalidate cache for current user after sending message
    _conversationCache.remove(currentUser.uid);
    _cacheTimestamps.remove(currentUser.uid);
  }

  Stream<List<ChatConversation>> getConversationsStream() {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return Stream.empty();

    // Return optimized stream that only fetches metadata
    return FirebaseService.getConversationsStreamOptimized(currentUserId);
  }

  Future<List<ChatConversation>> getConversations() async {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return [];

    try {
      // Check cache first
      if (_conversationCache.containsKey(currentUserId) &&
          _cacheTimestamps.containsKey(currentUserId)) {
        final cacheAge = DateTime.now().difference(_cacheTimestamps[currentUserId]!);
        if (cacheAge < _cacheDuration) {
          final cached = _conversationCache[currentUserId];
          if (cached != null) {
            print('📦 Using cached conversations for user $currentUserId');
            return cached;
          }
        }
      }

      // Fetch fresh data using optimized method
      final conversations = await FirebaseService.getConversationsOptimized(currentUserId);

      // Ensure we always have a non-null list
      final safeConversations = conversations ?? [];

      // Update cache
      _conversationCache[currentUserId] = safeConversations;
      _cacheTimestamps[currentUserId] = DateTime.now();

      return safeConversations;
    } catch (e) {
      print('❌ Error getting conversations: $e');
      return [];
    }
  }

  Future<void> markAsRead(String otherUserId) async {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return;
    await FirebaseService.markAsRead(currentUserId, otherUserId);

    // Invalidate cache for this user
    _conversationCache.remove(currentUserId);
    _cacheTimestamps.remove(currentUserId);
  }

  Future<ChatConversation> getOrCreateConversation(UserModel otherUser) async {
    final conversations = await getConversations();
    final existing = conversations.firstWhere(
          (conv) => conv.otherUserId == otherUser.uid,
      orElse: () => ChatConversation(
        otherUserId: otherUser.uid,
        otherUserName: otherUser.username,
        otherUserHandle: otherUser.handle,
        messages: [],
        lastMessage: null,
      ),
    );
    return existing;
  }

  Future<void> createEmptyConversation(UserModel otherUser) async {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return;
    await FirebaseService.createEmptyConversation(currentUserId, otherUser);

    // Invalidate cache
    _conversationCache.remove(currentUserId);
    _cacheTimestamps.remove(currentUserId);
  }

  // Add this method to delete a conversation
  Future<void> deleteConversation(UserModel otherUser) async {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return;

    await FirebaseService.deleteConversation(currentUserId, otherUser.uid);

    // Clear cache after deletion
    _conversationCache.remove(currentUserId);
    _cacheTimestamps.remove(currentUserId);
  }

  void clearCache() {
    _conversationCache.clear();
    _cacheTimestamps.clear();
    print('🧹 Chat service cache cleared');
  }

  Future<void> debugChatData() async {
    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId == null) return;
    await FirebaseService.debugChatData(currentUserId);
  }
}