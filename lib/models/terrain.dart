import 'dart:math';

class Terrain {
  String? id;
  String name;
  String sport;
  String address;
  double latitude;
  double longitude;
  String? description;
  String? imagePath;
  String? createdBy;
  String createdAt;
  bool isPublic;
  String? contactInfo;

  Terrain({
    this.id,
    required this.name,
    required this.sport,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.description,
    this.imagePath,
    this.createdBy,
    required this.createdAt,
    this.isPublic = true,
    this.contactInfo,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'sport': sport,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'description': description,
      'image_path': imagePath,
      'created_by': createdBy,
      'created_at': createdAt,
      'is_public': isPublic,
      'contact_info': contactInfo,
    };
  }

  factory Terrain.fromMap(Map<String, dynamic> map) {
    return Terrain(
      id: map['id']?.toString(),
      name: map['name'] ?? '',
      sport: map['sport'] ?? '',
      address: map['address'] ?? '',
      latitude: (map['latitude'] ?? 0).toDouble(),
      longitude: (map['longitude'] ?? 0).toDouble(),
      description: map['description'],
      imagePath: map['image_path'] ?? map['imagePath'],
      createdBy: map['created_by']?.toString() ?? map['createdBy']?.toString(),
      createdAt: map['created_at'] ?? map['createdAt'] ?? DateTime.now().toIso8601String(),
      isPublic: map['is_public'] ?? map['isPublic'] ?? true,
      contactInfo: map['contact_info'] ?? map['contactInfo'],
    );
  }

  double distanceFrom(double userLat, double userLon) {
    const double earthRadius = 6371;
    double dLat = _toRadians(latitude - userLat);
    double dLon = _toRadians(longitude - userLon);

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(userLat)) *
            cos(_toRadians(latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * pi / 180;
  }
}
