class UserModel {
  final String uid;
  String username;
  String handle;
  final String email;
  String bio;
  int followers;
  int following;
  int posts;
  final List<String> favoriteGames;
  List<String> followersList;
  List<String> followingList;

  // Privacy settings
  bool isPrivate;
  List<String> pendingRequests;  // Requests sent TO this user (from others)
  List<String> approvedFollowers; // Followers approved by this user
  List<String> sentRequests; // Requests sent BY this user (to others)

  // Track if requests have been seen
  bool requestsSeen;

  UserModel({
    required this.uid,
    required this.username,
    required this.handle,
    required this.email,
    this.bio = '',
    this.followers = 0,
    this.following = 0,
    this.posts = 0,
    List<String>? favoriteGames,
    List<String>? followersList,
    List<String>? followingList,
    this.isPrivate = false,
    List<String>? pendingRequests,
    List<String>? approvedFollowers,
    List<String>? sentRequests,
    this.requestsSeen = false,
  }) : favoriteGames = favoriteGames ?? [],
        followersList = followersList ?? [],
        followingList = followingList ?? [],
        pendingRequests = pendingRequests ?? [],
        approvedFollowers = approvedFollowers ?? [],
        sentRequests = sentRequests ?? [];

  bool isFollowing(String userId) {
    return followingList.contains(userId);
  }

  bool isFollowedBy(String userId) {
    return followersList.contains(userId);
  }

  bool canViewContent(String? viewerId) {
    if (viewerId == null) return false;
    if (viewerId == uid) return true;
    if (!isPrivate) return true;
    return approvedFollowers.contains(viewerId);
  }

  bool hasPendingRequest(String userId) {
    return pendingRequests.contains(userId);
  }

  bool hasSentRequest(String userId) {
    return sentRequests.contains(userId);
  }

  bool get hasUnviewedRequests => pendingRequests.isNotEmpty && !requestsSeen;

  int get unviewedRequestsCount => hasUnviewedRequests ? pendingRequests.length : 0;

  // When current user requests to follow someone
  void requestFollow(String userId) {
    if (!sentRequests.contains(userId)) {
      sentRequests.add(userId);
    }
  }

  // When someone requests to follow current user
  void receiveFollowRequest(String userId) {
    if (!pendingRequests.contains(userId)) {
      pendingRequests.add(userId);
    }
    requestsSeen = false;
  }

  // Approve a follower
  void approveFollower(String userId) {
    if (pendingRequests.contains(userId)) {
      pendingRequests.remove(userId);
    }
    if (!approvedFollowers.contains(userId)) {
      approvedFollowers.add(userId);
    }
    if (!followersList.contains(userId)) {
      followersList.add(userId);
      followers = followersList.length;
    }
    if (sentRequests.contains(userId)) {
      sentRequests.remove(userId);
    }
  }

  void rejectFollower(String userId) {
    if (pendingRequests.contains(userId)) {
      pendingRequests.remove(userId);
    }
    if (sentRequests.contains(userId)) {
      sentRequests.remove(userId);
    }
  }

  void removeFollower(String userId) {
    approvedFollowers.remove(userId);
    followersList.remove(userId);
    followers = followersList.length;
  }

  void follow(String userId) {
    if (!followingList.contains(userId)) {
      followingList.add(userId);
      following = followingList.length;
    }
  }

  void unfollow(String userId) {
    followingList.remove(userId);
    following = followingList.length;
    pendingRequests.remove(userId);
    sentRequests.remove(userId);
  }

  void addFollower(String userId) {
    if (!followersList.contains(userId)) {
      followersList.add(userId);
      followers = followersList.length;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'handle': handle,
      'email': email,
      'bio': bio,
      'followers': followers,
      'following': following,
      'posts': posts,
      'favoriteGames': favoriteGames,
      'followersList': followersList,
      'followingList': followingList,
      'isPrivate': isPrivate,
      'pendingRequests': pendingRequests,
      'approvedFollowers': approvedFollowers,
      'sentRequests': sentRequests,
      'requestsSeen': requestsSeen,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      handle: map['handle'] ?? '',
      email: map['email'] ?? '',
      bio: map['bio'] ?? '',
      followers: map['followers'] ?? 0,
      following: map['following'] ?? 0,
      posts: map['posts'] ?? 0,
      favoriteGames: List<String>.from(map['favoriteGames'] ?? []),
      followersList: List<String>.from(map['followersList'] ?? []),
      followingList: List<String>.from(map['followingList'] ?? []),
      isPrivate: map['isPrivate'] ?? false,
      pendingRequests: List<String>.from(map['pendingRequests'] ?? []),
      approvedFollowers: List<String>.from(map['approvedFollowers'] ?? []),
      sentRequests: List<String>.from(map['sentRequests'] ?? []),
      requestsSeen: map['requestsSeen'] ?? false,
    );
  }
}