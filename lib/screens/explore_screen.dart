import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../services/app_state.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../utils/colors.dart';
import '../../widgets/post_card.dart';
import '../../widgets/shared_widgets.dart';
import 'user_profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _searchType = 'posts';

  final _trendingTags = const [
    {'tag': '#ImmortaLgrind', 'game': 'Valorant', 'color': BK.val},
    {'tag': '#GardenHorizon', 'game': 'Roblox', 'color': BK.rblx},
    {'tag': '#DeepDark', 'game': 'Minecraft', 'color': BK.mc},
    {'tag': '#GhostMode', 'game': 'Crossfire', 'color': BK.cf},
    {'tag': '#DiamondPromo', 'game': 'LoL', 'color': BK.lol},
    {'tag': '#AceClip', 'game': 'Valorant', 'color': BK.val},
  ];

  List<PostModel> get _results {
    final currentUser = AppState.currentUser;
    final baseResults = _query.isEmpty
        ? AppState.posts
        : AppState.posts.where((p) =>
    p.content.toLowerCase().contains(_query.toLowerCase()) ||
        p.username.toLowerCase().contains(_query.toLowerCase()) ||
        p.game.toLowerCase().contains(_query.toLowerCase())).toList();

    return baseResults.where((post) {
      final postOwner = AppState.getUserById(post.userId);
      if (postOwner == null) return true;
      return postOwner.canViewContent(currentUser?.uid);
    }).toList();
  }

  List<UserModel> get _userResults {
    if (_query.isEmpty) return [];
    return AppState.otherUsers.where((user) =>
    user.username.toLowerCase().contains(_query.toLowerCase()) ||
        user.handle.toLowerCase().contains(_query.toLowerCase())).toList();
  }

  void _navigateToUserProfile(UserModel user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(user: user),
      ),
    );
  }

  void _onTagTap(String tag) {
    setState(() {
      _query = tag;
      _searchType = 'posts';
      _searchCtrl.text = tag;
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final userResults = _userResults;

    return Scaffold(
      backgroundColor: BK.bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: BK.bg,
            pinned: true,
            title: Text('Explore',
                style: TextStyle(
                    color: BK.text, fontWeight: FontWeight.bold, fontSize: 20)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: TextStyle(color: BK.text),
                    decoration: InputDecoration(
                      hintText: 'Search posts, players, games...',
                      hintStyle: TextStyle(color: BK.sub),
                      prefixIcon: Icon(Icons.search, color: BK.sub),
                      filled: true,
                      fillColor: BK.card,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: BK.border)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: BK.border)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SearchTypeButton(
                        label: 'Posts',
                        isActive: _searchType == 'posts',
                        onTap: () => setState(() => _searchType = 'posts'),
                      ),
                      const SizedBox(width: 8),
                      _SearchTypeButton(
                        label: 'Players',
                        isActive: _searchType == 'users',
                        onTap: () => setState(() => _searchType = 'users'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_query.isEmpty && _searchType == 'posts') ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('🔥 Trending Tags',
                    style: TextStyle(
                        color: BK.text, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _trendingTags.length,
                  itemBuilder: (_, i) {
                    final t = _trendingTags[i];
                    final color = t['color'] as Color;
                    final tag = t['tag'] as String;
                    final game = t['game'] as String;

                    return GestureDetector(
                      onTap: () => _onTagTap(tag),
                      child: Container(
                        width: 130,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BK.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: color.withOpacity(0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color: color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text(game,
                                  style: TextStyle(
                                      color: color, fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(height: 8),
                            Text(tag,
                                style: TextStyle(
                                    color: BK.text,
                                    fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('📋 All Posts',
                    style: TextStyle(
                        color: BK.text, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ] else if (_query.isNotEmpty && _searchType == 'posts')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Posts Results for "$_query"',
                          style: TextStyle(
                              color: BK.text, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _query = '';
                            _searchCtrl.clear();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: BK.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: BK.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.close,
                                size: 14,
                                color: BK.sub,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Clear',
                                style: TextStyle(
                                  color: BK.sub,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (_query.isNotEmpty && _searchType == 'users')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Players Results for "$_query"',
                          style: TextStyle(
                              color: BK.text, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _query = '';
                            _searchCtrl.clear();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: BK.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: BK.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.close,
                                size: 14,
                                color: BK.sub,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Clear',
                                style: TextStyle(
                                  color: BK.sub,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (_searchType == 'posts')
            results.isEmpty && _query.isNotEmpty
                ? SliverFillRemaining(
              child: EmptyState(
                icon: FontAwesomeIcons.magnifyingGlass,
                message: 'No posts found for "$_query"',
              ),
            )
                : results.isEmpty && _query.isEmpty
                ? SliverFillRemaining(
              child: EmptyState(
                icon: FontAwesomeIcons.gamepad,
                message: 'No posts yet.\nBe the first to post! 🎮',
              ),
            )
                : SliverList(
              delegate: SliverChildBuilderDelegate(
                    (_, i) => PostCard(
                  post: results[i],
                  onLike: () {
                    AppState.toggleLike(results[i].id);
                    setState(() {});
                  },
                  onBookmark: () {
                    AppState.toggleBookmark(results[i].id);
                    setState(() {});
                  },
                  onComment: () {},
                ),
                childCount: results.length,
              ),
            ),
          if (_searchType == 'users')
            userResults.isEmpty && _query.isNotEmpty
                ? SliverFillRemaining(
              child: EmptyState(
                icon: Icons.people_outline,
                message: 'No players found for "$_query"\nTry a different name',
              ),
            )
                : userResults.isEmpty && _query.isEmpty
                ? SliverFillRemaining(
              child: EmptyState(
                icon: Icons.search,
                message: 'Search for players by name or handle\nto add them as friends',
              ),
            )
                : SliverList(
              delegate: SliverChildBuilderDelegate(
                    (_, i) {
                  final user = userResults[i];
                  final isFollowing = AppState.isFollowing(user.uid);
                  final hasPendingRequest = user.hasPendingRequest(AppState.currentUser?.uid ?? '');
                  final isOwnProfile = AppState.currentUser?.uid == user.uid;

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: BK.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: BK.border),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => _navigateToUserProfile(user),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [BK.accent, BK.pink],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _navigateToUserProfile(user),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.username,
                                  style: TextStyle(
                                    color: BK.text,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.handle,
                                  style: TextStyle(
                                    color: BK.sub,
                                    fontSize: 13,
                                  ),
                                ),
                                if (user.bio.isNotEmpty && user.bio != 'New to BLYNK! 🎮')
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      user.bio,
                                      style: TextStyle(
                                        color: BK.sub,
                                        fontSize: 11,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (!isOwnProfile)
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => _navigateToUserProfile(user),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: BK.accent.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.visibility,
                                    color: BK.accent,
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  if (isFollowing) {
                                    AppState.unfollowUser(user.uid);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: BK.card,
                                        content: Text(
                                          'Unfollowed ${user.username}',
                                          style: TextStyle(color: BK.text),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  } else if (hasPendingRequest) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: BK.card,
                                        content: Text(
                                          'Follow request already pending',
                                          style: TextStyle(color: BK.text),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  } else {
                                    AppState.followUser(user.uid);
                                    final message = user.isPrivate
                                        ? 'Follow request sent to ${user.username}'
                                        : 'Now following ${user.username}';
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: BK.card,
                                        content: Text(
                                          message,
                                          style: TextStyle(color: BK.text),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                  setState(() {});
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: (isFollowing || hasPendingRequest)
                                        ? null
                                        : LinearGradient(
                                      colors: [BK.accent, BK.pink],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    color: (isFollowing || hasPendingRequest) ? BK.card : null,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.transparent,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isFollowing
                                            ? Icons.check
                                            : (hasPendingRequest
                                            ? Icons.hourglass_empty
                                            : Icons.person_add),
                                        color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.white,
                                        size: 12,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isFollowing
                                            ? 'Following'
                                            : (hasPendingRequest
                                            ? 'Pending'
                                            : (user.isPrivate ? 'Request' : 'Follow')),
                                        style: TextStyle(
                                          color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                },
                childCount: userResults.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }
}

class _SearchTypeButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SearchTypeButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? BK.accent : BK.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? BK.accent : BK.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : BK.sub,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}