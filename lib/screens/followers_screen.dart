import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../models/user_model.dart';
import '../utils/colors.dart';
import '../widgets/shared_widgets.dart';
import 'user_profile_screen.dart';  // This is correct - same directory

class FollowersScreen extends StatefulWidget {
  final String type;
  const FollowersScreen({super.key, required this.type});

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  List<UserModel> _users = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
    AppState.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    AppState.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    _loadUsers();
  }

  void _loadUsers() {
    if (widget.type == 'followers') {
      _users = AppState.getFollowers();
    } else {
      _users = AppState.getFollowingUsers();
    }
    setState(() {});
  }

  List<UserModel> get _filteredUsers {
    if (_searchQuery.isEmpty) return _users;
    return _users.where((user) =>
    user.username.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        user.handle.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = _filteredUsers;

    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        title: Text(
          widget.type == 'followers' ? 'Followers' : 'Following',
          style: TextStyle(color: BK.text, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: BK.text),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: TextStyle(color: BK.text),
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: TextStyle(color: BK.sub),
                prefixIcon: Icon(Icons.search, color: BK.sub),
                filled: true,
                fillColor: BK.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: BK.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: BK.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: BK.accent),
                ),
              ),
            ),
          ),
          Expanded(
            child: filteredUsers.isEmpty
                ? EmptyState(
              icon: Icons.people_outline,
              message: widget.type == 'followers'
                  ? 'No followers yet.\nShare your profile to get followers!'
                  : 'Not following anyone yet.\nSearch for players in Explore tab to follow them!',
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredUsers.length,
              itemBuilder: (context, index) {
                final user = filteredUsers[index];
                final isFollowing = AppState.isFollowing(user.uid);

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(user: user),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BK.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BK.border),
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
                        const SizedBox(width: 14),
                        Expanded(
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
                        if (widget.type == 'following')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BK.accent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: BK.accent.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              'Following',
                              style: TextStyle(
                                color: BK.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        if (widget.type == 'followers' && !isFollowing)
                          GestureDetector(
                            onTap: () {
                              AppState.followUser(user.uid);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: BK.card,
                                  content: Text(
                                    'Now following ${user.username}',
                                    style: TextStyle(color: BK.text),
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [BK.accent, BK.pink],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Follow Back',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        if (widget.type == 'followers' && isFollowing)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BK.accent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: BK.accent.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              'Mutual',
                              style: TextStyle(
                                color: BK.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}