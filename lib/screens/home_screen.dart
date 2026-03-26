// screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/app_state.dart';
import '../../models/post_model.dart';
import '../../utils/colors.dart';
import '../../widgets/post_card.dart';
import '../../widgets/shared_widgets.dart';
import 'comments_sheet.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onRefresh;
  final ScrollController? scrollController;
  final Map<String, GlobalKey<PostCardState>>? postKeys;
  final String? scrollToPostId;
  final VoidCallback? onPostScrolled;

  const HomeScreen({
    super.key,
    required this.onRefresh,
    this.scrollController,
    this.postKeys,
    this.scrollToPostId,
    this.onPostScrolled,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _filter = 'All';
  late ScrollController _scrollController;
  final Map<String, GlobalKey<PostCardState>> _postKeys = {};
  bool _hasScrolledToPost = false;
  bool _isLoading = true;

  final _filterDefs = const [
    {'name': 'All', 'color': BK.val},
    {'name': 'Valorant', 'color': BK.val},
    {'name': 'Roblox', 'color': BK.rblx},
    {'name': 'Minecraft', 'color': BK.mc},
    {'name': 'Crossfire', 'color': BK.cf},
    {'name': 'LoL', 'color': BK.lol},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_onScroll);

    // Add listener to refresh when posts change
    AppState.addListener(_onPostsChanged);

    // Check and load posts
    _checkAndLoadPosts();
  }

  void _onPostsChanged() {
    if (mounted) {
      // Only update the UI, don't rebuild everything
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _checkAndLoadPosts() {
    if (AppState.posts.isEmpty) {
      _refreshPosts();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onScroll() {
    if (_hasScrolledToPost && widget.onPostScrolled != null && mounted) {
      widget.onPostScrolled!();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.scrollToPostId != null && !_hasScrolledToPost && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToPost(widget.scrollToPostId!);
      });
    }
  }

  void _scrollToPost(String postId) {
    if (!mounted) return;

    final posts = _displayed;
    final postIndex = posts.indexWhere((p) => p.id == postId);

    if (postIndex != -1 && _scrollController.hasClients) {
      _hasScrolledToPost = true;
      final double position = (postIndex * 580.0).clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.animateTo(
        position,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
      );

      Future.delayed(const Duration(milliseconds: 550), () {
        if (mounted) {
          final postKey = widget.postKeys?[postId] ?? _postKeys[postId];
          if (postKey != null && postKey.currentState != null) {
            postKey.currentState?.highlight();
          }
        }
      });
    } else {
      _hasScrolledToPost = true;
    }
  }

  List<PostModel> get _displayed {
    final currentUser = AppState.currentUser;
    final allPosts = _filter == 'All'
        ? AppState.posts
        : AppState.posts.where((p) => p.game == _filter).toList();

    return allPosts.where((post) {
      final postOwner = AppState.getUserById(post.userId);
      if (postOwner == null) return true;
      return postOwner.canViewContent(currentUser?.uid);
    }).toList();
  }

  void _showComments(PostModel post) {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CommentsSheet(
        post: post,
        onChanged: () {
          // Don't call setState here - let the AppState listener handle it
          // The listener will automatically update the UI when comments change
        },
      ),
    );
  }

  Future<void> _refreshPosts() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    // Force reload posts from Firebase
    AppState.listenToPosts();

    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    AppState.removeListener(_onPostsChanged);
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppState.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: BK.bg,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final posts = _displayed;

    if (_isLoading && posts.isEmpty) {
      return Scaffold(
        backgroundColor: BK.bg,
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading posts...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: BK.bg,
      body: RefreshIndicator(
        onRefresh: _refreshPosts,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              backgroundColor: BK.bg,
              pinned: true,
              title: ShaderMask(
                shaderCallback: (b) => LinearGradient(
                  colors: [BK.accent, BK.cyan],
                ).createShader(b),
                child: const Text(
                  'BLYNK',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: _filterDefs.map((f) {
                    final active = _filter == f['name'];
                    final color = f['color'] as Color;
                    return GestureDetector(
                      onTap: () {
                        if (mounted) setState(() => _filter = f['name'] as String);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? color : BK.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: active ? color : BK.border),
                        ),
                        child: Center(
                          child: Text(
                            f['name'] as String,
                            style: TextStyle(
                              color: active ? Colors.white : BK.sub,
                              fontSize: 13,
                              fontWeight: active ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            if (posts.isEmpty)
              SliverFillRemaining(
                child: EmptyState(
                  icon: FontAwesomeIcons.gamepad,
                  message: _filter == 'All'
                      ? 'No posts yet!\nBe the first to post a highlight 🎮'
                      : 'No $_filter posts yet.\nBe the first!',
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (_, i) {
                    final post = posts[i];
                    final postKey = GlobalKey<PostCardState>();
                    _postKeys[post.id] = postKey;
                    if (widget.postKeys != null) {
                      widget.postKeys![post.id] = postKey;
                    }

                    return PostCard(
                      key: postKey,
                      post: post,
                      onLike: () {
                        // Don't call setState here - let the AppState listener handle it
                        AppState.toggleLike(post.id);
                      },
                      onBookmark: () {
                        // Don't call setState here - let the AppState listener handle it
                        AppState.toggleBookmark(post.id);
                      },
                      onComment: () => _showComments(post),
                    );
                  },
                  childCount: posts.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }
}