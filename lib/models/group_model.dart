// lib/models/group_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class GroupMember {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String? upiId;

  GroupMember({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.upiId,
  });

  factory GroupMember.fromMap(Map<String, dynamic> map) {
    return GroupMember(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
      upiId: map['upiId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'upiId': upiId,
    };
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

enum GroupCategory { trip, home, food, work, event, other }

extension GroupCategoryExt on GroupCategory {
  String get label {
    switch (this) {
      case GroupCategory.trip: return 'Trip';
      case GroupCategory.home: return 'Home';
      case GroupCategory.food: return 'Food';
      case GroupCategory.work: return 'Work';
      case GroupCategory.event: return 'Event';
      case GroupCategory.other: return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case GroupCategory.trip: return '✈️';
      case GroupCategory.home: return '🏠';
      case GroupCategory.food: return '🍕';
      case GroupCategory.work: return '💼';
      case GroupCategory.event: return '🎉';
      case GroupCategory.other: return '📦';
    }
  }
}

class GroupModel {
  final String id;
  final String name;
  final String createdBy;
  final List<GroupMember> members;
  final GroupCategory category;
  final DateTime createdAt;
  final double totalExpenses;
  final bool isSettled;

  GroupModel({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.members,
    this.category = GroupCategory.other,
    required this.createdAt,
    this.totalExpenses = 0,
    this.isSettled = false,
  });

  factory GroupModel.fromMap(Map<String, dynamic> map, String docId) {
    return GroupModel(
      id: docId,
      name: map['name'] ?? '',
      createdBy: map['createdBy'] ?? '',
      members: (map['members'] as List<dynamic>?)
              ?.map((m) => GroupMember.fromMap(m as Map<String, dynamic>))
              .toList() ??
          [],
      category: GroupCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => GroupCategory.other,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalExpenses: (map['totalExpenses'] as num?)?.toDouble() ?? 0,
      isSettled: map['isSettled'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'createdBy': createdBy,
      'members': members.map((m) => m.toMap()).toList(),
      'category': category.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'totalExpenses': totalExpenses,
      'isSettled': isSettled,
    };
  }

  GroupModel copyWith({
    String? name,
    List<GroupMember>? members,
    GroupCategory? category,
    double? totalExpenses,
    bool? isSettled,
  }) {
    return GroupModel(
      id: id,
      name: name ?? this.name,
      createdBy: createdBy,
      members: members ?? this.members,
      category: category ?? this.category,
      createdAt: createdAt,
      totalExpenses: totalExpenses ?? this.totalExpenses,
      isSettled: isSettled ?? this.isSettled,
    );
  }
}