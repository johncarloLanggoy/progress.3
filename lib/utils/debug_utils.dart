import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DebugUtils {
  static Future<void> printUserData(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        print('========== USER DATA FOR $uid ==========');
        print('Username: ${doc.data()!['username']}');
        print('Is Private: ${doc.data()!['isPrivate']}');
        print('Pending Requests: ${doc.data()!['pendingRequests']}');
        print('Sent Requests: ${doc.data()!['sentRequests']}');
        print('Followers List: ${doc.data()!['followersList']}');
        print('Following List: ${doc.data()!['followingList']}');
        print('=========================================');
      } else {
        print('User document does not exist for: $uid');
      }
    } catch (e) {
      print('Error printing user data: $e');
    }
  }

  static Future<void> printAllUsers() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').get();
      print('========== ALL USERS ==========');
      for (var doc in snapshot.docs) {
        print('${doc.data()['username']} (${doc.id})');
        print('  - Private: ${doc.data()['isPrivate']}');
        print('  - Pending Requests: ${doc.data()['pendingRequests']}');
        print('  - Sent Requests: ${doc.data()['sentRequests']}');
      }
      print('================================');
    } catch (e) {
      print('Error printing all users: $e');
    }
  }
}