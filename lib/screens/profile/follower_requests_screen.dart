import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../models/user_model.dart';
import '../../utils/colors.dart';
import '../../utils/debug_utils.dart';
import '../user_profile_screen.dart';

class FollowerRequestsScreen extends StatefulWidget {
  const FollowerRequestsScreen({super.key});

  @override
  State<FollowerRequestsScreen> createState() => _FollowerRequestsScreenState();
}

class _FollowerRequestsScreenState extends State<FollowerRequestsScreen> {
  List<UserModel> _requests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
    AppState.addListener(_onUserChanged);
    _markRequestsAsSeen();
    _debugPrintUserData();
  }

  @override
  void dispose() {
    AppState.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    _loadRequests();
  }

  Future<void> _debugPrintUserData() async {
    final currentUser = AppState.currentUser;
    if (currentUser != null) {
      print('===== CURRENT USER IN REQUESTS SCREEN =====');
      print('Username: ${currentUser.username}');
      print('UID: ${currentUser.uid}');
      print('Pending Requests: ${currentUser.pendingRequests}');
      print('Sent Requests: ${currentUser.sentRequests}');
      print('Is Private: ${currentUser.isPrivate}');
      print('==========================================');

      // Also check Firebase directly
      await DebugUtils.printUserData(currentUser.uid);
    }
  }

  void _loadRequests() {
    print('Loading pending requests...');
    final pendingRequests = AppState.getPendingRequests();
    print('Pending requests count: ${pendingRequests.length}');

    setState(() {
      _requests = pendingRequests;
      _isLoading = false;
    });
  }

  Future<void> _markRequestsAsSeen() async {
    if (AppState.currentUser != null && AppState.currentUser!.pendingRequests.isNotEmpty) {
      await AppState.markPendingRequestsAsSeen();
    }
  }

  void _approveRequest(UserModel requester) async {
    print('Approving request from: ${requester.username}');
    await AppState.approveFollower(requester.uid);
    setState(() {
      _requests.remove(requester);
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BK.card,
          content: Text(
            'Approved ${requester.username} as a follower',
            style: TextStyle(color: BK.text),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _rejectRequest(UserModel requester) async {
    print('Rejecting request from: ${requester.username}');
    await AppState.rejectFollower(requester.uid);
    setState(() {
      _requests.remove(requester);
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BK.card,
          content: Text(
            'Rejected ${requester.username}\'s follow request',
            style: TextStyle(color: BK.text),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        elevation: 0,
        title: Text(
          'Follow Requests',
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
            icon: Icon(Icons.refresh, color: BK.accent),
            onPressed: () {
              _loadRequests();
              _debugPrintUserData();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: BK.card,
                  content: Text('Refreshing...', style: TextStyle(color: BK.text)),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _requests.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_add_disabled,
              size: 64,
              color: BK.sub.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No pending requests',
              style: TextStyle(
                color: BK.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When someone requests to follow you,\nthey will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: BK.sub,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _debugPrintUserData,
              icon: const Icon(Icons.bug_report, size: 16),
              label: const Text('Debug Info'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BK.card,
                foregroundColor: BK.accent,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _requests.length,
        itemBuilder: (context, index) {
          final requester = _requests[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: BK.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BK.border),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(
                          user: requester,
                        ),
                      ),
                    );
                  },
                  child: Container(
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
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => UserProfileScreen(
                            user: requester,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          requester.username,
                          style: TextStyle(
                            color: BK.text,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          requester.handle,
                          style: TextStyle(
                            color: BK.sub,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BK.accent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Wants to follow you',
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
                ),
                Column(
                  children: [
                    GestureDetector(
                      onTap: () => _approveRequest(requester),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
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
                          'Approve',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _rejectRequest(requester),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: BK.card,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: BK.border),
                        ),
                        child: Text(
                          'Reject',
                          style: TextStyle(
                            color: BK.sub,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}