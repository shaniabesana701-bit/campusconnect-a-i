class Announcement {
  final int id;
  final String title;
  final String body;
  final String category;
  final String? priority;
  final bool isPinned;
  final String? imageUrl;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final AnnouncementUser? user;

  Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    this.priority,
    required this.isPinned,
    this.imageUrl,
    this.expiresAt,
    this.createdAt,
    this.user,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: int.parse(json['id'].toString()),
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      category: json['category'] ?? '',
      priority: json['priority'],
      isPinned:
          json['is_pinned'] == true ||
          json['is_pinned'] == 1 ||
          json['is_pinned'] == '1',
      imageUrl: json['image_url'],
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      user: json['user'] != null
          ? AnnouncementUser.fromJson(Map<String, dynamic>.from(json['user']))
          : null,
    );
  }
}

class AnnouncementUser {
  final String id;
  final String name;
  final String? role;

  AnnouncementUser({required this.id, required this.name, this.role});

  factory AnnouncementUser.fromJson(Map<String, dynamic> json) {
    return AnnouncementUser(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      role: json['role'],
    );
  }
}
