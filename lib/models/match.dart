class Match {
  int? id;
  String name;
  int terrainId;
  String sport;
  String date; // Format: YYYY-MM-DD
  String time; // Format: HH:mm
  int organizerId;
  String? description;
  int maxPlayers;
  String status; // 'planned', 'confirmed', 'cancelled', 'completed'
  String createdAt;

  Match({
    this.id,
    required this.name,
    required this.terrainId,
    required this.sport,
    required this.date,
    required this.time,
    required this.organizerId,
    this.description,
    this.maxPlayers = 10,
    this.status = 'planned',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'terrainId': terrainId,
      'sport': sport,
      'date': date,
      'time': time,
      'organizerId': organizerId,
      'description': description,
      'maxPlayers': maxPlayers,
      'status': status,
      'createdAt': createdAt,
    };
  }

  factory Match.fromMap(Map<String, dynamic> map) {
    return Match(
      id: map['id'],
      name: map['name'],
      terrainId: map['terrainId'],
      sport: map['sport'],
      date: map['date'],
      time: map['time'],
      organizerId: map['organizerId'],
      description: map['description'],
      maxPlayers: map['maxPlayers'] ?? 10,
      status: map['status'] ?? 'planned',
      createdAt: map['createdAt'],
    );
  }

  // Format pour affichage
  String getFormattedDateTime() {
    try {
      final dateParts = date.split('-');
      return '${dateParts[2]}/${dateParts[1]}/${dateParts[0]} à $time';
    } catch (e) {
      return '$date à $time';
    }
  }
}

// Participation aux matchs
class MatchParticipant {
  int? id;
  int matchId;
  int userId;
  String status; // 'confirmed', 'pending', 'declined'
  String joinedAt;

  MatchParticipant({
    this.id,
    required this.matchId,
    required this.userId,
    this.status = 'confirmed',
    required this.joinedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'matchId': matchId,
      'userId': userId,
      'status': status,
      'joinedAt': joinedAt,
    };
  }

  factory MatchParticipant.fromMap(Map<String, dynamic> map) {
    return MatchParticipant(
      id: map['id'],
      matchId: map['matchId'],
      userId: map['userId'],
      status: map['status'] ?? 'confirmed',
      joinedAt: map['joinedAt'],
    );
  }
}