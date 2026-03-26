// screens/main_screen.dart
import 'package:flutter/material.dart';
import '../services/theme_manager.dart';
import '../services/app_state.dart';
import '../models/post_model.dart';
import '../utils/colors.dart';
import '../widgets/chat_floating_button.dart';
import '../widgets/post_card.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'post_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'comments_sheet.dart';

class MainScreen extends StatefulWidget {
  final VoidCallback onLogout;
  final String? initialPostId;
  final String? initialCommentId;
  const MainScreen({
    super.key,
    required this.onLogout,
    this.initialPostId,
    this.initialCommentId,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _tab = 0;
  final Map<String, GlobalKey<PostCardState>> _postKeys = {};
  final ScrollController _scrollController = ScrollController();
  bool _hasScrolledToPost = false;
  bool _hasOpenedComments = false;
  bool _isLoggingOut = false;
  bool _isInitialLoad = true;

  @override
  void initState() {
    super.initState();
    ThemeManager().addListener(_rebuild);
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);

    if (widget.initialPostId != null) {
      print('🎯 MainScreen: Initial post ID: ${widget.initialPostId}');
      _tab = 0;
    }

    // Load posts on initial load
    _loadPosts();
  }

  void _loadPosts() {
    print('📱 Loading posts...');
    AppState.listenToPosts();

    // Add listener to check when posts are loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && AppState.posts.isEmpty) {
        print('📱 Posts still empty, reloading...');
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && AppState.posts.isEmpty) {
            AppState.listenToPosts();
          }
        });
      }
    });
  }

  void _rebuild() => setState(() {});

  void _onScroll() {
    if (_hasScrolledToPost && widget.initialPostId != null && !_hasOpenedComments && !_isLoggingOut) {
      final postIndex = AppState.posts.indexWhere((p) => p.id == widget.initialPostId);
      if (postIndex != -1 && _scrollController.hasClients) {
        final position = (postIndex * 600.0).clamp(0.0, _scrollController.position.maxScrollExtent);
        if (_scrollController.position.pixels >= position - 100) {
          _checkAndOpenComments();
        }
      }
    }
  }

  void _checkAndOpenComments() {
    if (_hasOpenedComments || widget.initialCommentId == null || _isLoggingOut) return;

    final post = AppState.getPostById(widget.initialPostId!);
    if (post != null) {
      print('✅ Opening comments sheet for post: ${post.id}');
      _hasOpenedComments = true;

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_isLoggingOut) {
          _showCommentsSheet(post, scrollToCommentId: widget.initialCommentId);
        }
      });
    }
  }

  void _showCommentsSheet(PostModel post, {String? scrollToCommentId}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CommentsSheet(
        post: post,
        onChanged: () => setState(() {}),
        scrollToCommentId: scrollToCommentId,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.initialPostId != null && !_hasScrolledToPost && !_isLoggingOut) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToPost();
      });
    }
  }

  Future<void> _scrollToPost() async {
    if (_hasScrolledToPost || widget.initialPostId == null || _isLoggingOut) return;

    print('📜 Waiting for posts to load...');
    int attempts = 0;
    while (AppState.posts.isEmpty && attempts < 15 && !_isLoggingOut) {
      await Future.delayed(const Duration(milliseconds: 200));
      attempts++;
      print('📜 Attempt $attempts: Posts count = ${AppState.posts.length}');
    }

    if (_isLoggingOut) return;

    final postIndex = AppState.posts.indexWhere((p) => p.id == widget.initialPostId);
    print('📜 Post index: $postIndex (total: ${AppState.posts.length})');

    if (postIndex != -1 && _scrollController.hasClients) {
      _hasScrolledToPost = true;

      if (_tab != 0) {
        setState(() {
          _tab = 0;
        });
        await Future.delayed(const Duration(milliseconds: 300));
      }

      if (_isLoggingOut) return;

      final double position = (postIndex * 600.0).clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.animateTo(
        position,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );

      Future.delayed(const Duration(milliseconds: 650), () {
        if (!_isLoggingOut && mounted) {
          final postKey = _postKeys[widget.initialPostId];
          if (postKey != null && postKey.currentState != null) {
            print('✨ Highlighting post: ${widget.initialPostId}');
            postKey.currentState?.highlight();
          }
        }
      });

      if (widget.initialCommentId != null && !_isLoggingOut) {
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (!_isLoggingOut && mounted) {
            _checkAndOpenComments();
          }
        });
      }
    } else if (attempts >= 15) {
      print('⚠️ Could not find post with ID: ${widget.initialPostId}');
      _hasScrolledToPost = true;
    }
  }

  Future<void> _handleLogout() async {
    _isLoggingOut = true;

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Logging out...'),
                ],
              ),
            ),
          ),
        ),
      );
    }

    try {
      await AppState.logout();

      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
      }

      if (mounted) {
        widget.onLogout();
      }
    } catch (e) {
      print('Error during logout: $e');
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: BK.card,
            content: Text(
              'Error logging out: $e',
              style: TextStyle(color: BK.error),
            ),
          ),
        );
      }
      _isLoggingOut = false;
    }
  }

  void _refreshPosts() {
    print('🔄 Refreshing posts...');
    AppState.listenToPosts();
    setState(() {});
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    ThemeManager().removeListener(_rebuild);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (_isLoggingOut) {
      return Scaffold(
        backgroundColor: BK.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final pages = [
      HomeScreen(
        key: UniqueKey(),
        onRefresh: _refreshPosts,
        scrollController: _scrollController,
        postKeys: _postKeys,
        scrollToPostId: _tab == 0 && !_hasScrolledToPost ? widget.initialPostId : null,
        onPostScrolled: () {
          if (!_hasOpenedComments && widget.initialCommentId != null && !_isLoggingOut) {
            _checkAndOpenComments();
          }
        },
      ),
      const ExploreScreen(),
      PostScreen(onPosted: _refreshPosts),
      const LeaderboardScreen(),
      ProfileScreen(
        onLogout: _handleLogout,
        onRefresh: _refresh,
      ),
    ];

    return Scaffold(
      backgroundColor: BK.bg,
      body: Stack(
        children: [
          pages[_tab],
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 70,
            left: 16,
            child: const ChatFloatingButton(),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        current: _tab,
        onTap: (i) {
          setState(() {
            _tab = i;
          });

          // Refresh posts when switching to home tab
          if (i == 0) {
            print('📱 Switching to home tab, refreshing posts...');
            _refreshPosts();
          }
        },
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BK.surface,
        border: Border(top: BorderSide(color: BK.border, width: 1)),
      ),
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 4, top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(icon: Icons.home, index: 0, current: current, onTap: onTap),
          _NavItem(icon: Icons.search, index: 1, current: current, onTap: onTap),
          _NavItem(icon: Icons.add_circle, index: 2, current: current, onTap: onTap, isCenter: true),
          _NavItem(icon: Icons.emoji_events, index: 3, current: current, onTap: onTap),
          _NavItem(icon: Icons.person, index: 4, current: current, onTap: onTap),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final int index, current;
  final ValueChanged<int> onTap;
  final bool isCenter;
  const _NavItem({
    required this.icon, required this.index,
    required this.current, required this.onTap, this.isCenter = false,
  });

  @override
  Widget build(BuildContext context) {
    final active = index == current;
    if (isCenter) {
      return GestureDetector(
        onTap: () => onTap(index),
        child: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [BK.accent, BK.pink],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(
                color: BK.accent.withOpacity(0.4),
                blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 24),
        ),
      );
    }
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? BK.accentGlow : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: active ? BK.accent : BK.sub),
      ),
    );
  }
}