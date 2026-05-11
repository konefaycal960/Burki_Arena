class SportNews {
  String? id;
  String title;
  String content;
  String source;
  String? imageUrl;
  String? videoUrl;
  String category;
  DateTime publishedAt;
  String? externalLink;
  int likes;
  int comments;

  SportNews({
    this.id,
    required this.title,
    required this.content,
    required this.source,
    this.imageUrl,
    this.videoUrl,
    required this.category,
    required this.publishedAt,
    this.externalLink,
    this.likes = 0,
    this.comments = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'source': source,
      'image_url': imageUrl,
      'video_url': videoUrl,
      'category': category,
      'published_at': publishedAt.toIso8601String(),
      'external_link': externalLink,
      'likes': likes,
      'comments': comments,
    };
  }

  factory SportNews.fromMap(Map<String, dynamic> map) {
    return SportNews(
      id: map['id']?.toString(),
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      source: map['source'] ?? '',
      imageUrl: map['image_url'] ?? map['imageUrl'],
      videoUrl: map['video_url'] ?? map['videoUrl'],
      category: map['category'] ?? '',
      publishedAt: map['published_at'] != null
          ? DateTime.parse(map['published_at'])
          : (map['publishedAt'] != null ? DateTime.parse(map['publishedAt']) : DateTime.now()),
      externalLink: map['external_link'] ?? map['externalLink'],
      likes: map['likes'] ?? 0,
      comments: map['comments'] ?? 0,
    );
  }
}