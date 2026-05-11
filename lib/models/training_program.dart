class TrainingProgram {
  String? id;
  String userId;
  String sport;
  int dayNumber;
  String title;
  String description;
  List<Exercise> exercises;
  DateTime date;
  bool isCompleted;

  TrainingProgram({
    this.id,
    required this.userId,
    required this.sport,
    required this.dayNumber,
    required this.title,
    required this.description,
    required this.exercises,
    required this.date,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'sport': sport,
      'day_number': dayNumber,
      'title': title,
      'description': description,
      'exercises': exercises.map((e) => e.toJson()).toList(),
      'date': date.toIso8601String(),
      'is_completed': isCompleted,
    };
  }

  factory TrainingProgram.fromMap(Map<String, dynamic> map) {
    List<Exercise> exercisesList = [];
    if (map['exercises'] != null) {
      if (map['exercises'] is List) {
        exercisesList = (map['exercises'] as List)
            .map((e) => Exercise.fromJson(e is Map<String, dynamic> ? e : {}))
            .toList();
      }
    }

    return TrainingProgram(
      id: map['id']?.toString(),
      userId: map['user_id']?.toString() ?? map['userId']?.toString() ?? '',
      sport: map['sport'] ?? '',
      dayNumber: map['day_number'] ?? map['dayNumber'] ?? 0,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      exercises: exercisesList,
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      isCompleted: map['is_completed'] ?? map['isCompleted'] ?? false,
    );
  }
}

class Exercise {
  String name;
  String duration;
  String sets;
  String reps;
  String description;

  Exercise({
    required this.name,
    required this.duration,
    required this.sets,
    required this.reps,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'duration': duration,
      'sets': sets,
      'reps': reps,
      'description': description,
    };
  }

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      name: json['name'] ?? '',
      duration: json['duration'] ?? '',
      sets: json['sets'] ?? '',
      reps: json['reps'] ?? '',
      description: json['description'] ?? '',
    );
  }
}

class Subscription {
  String? id;
  String userId;
  DateTime startDate;
  DateTime endDate;
  bool isActive;
  String paymentMethod;
  int amount;

  Subscription({
    this.id,
    required this.userId,
    required this.startDate,
    required this.endDate,
    this.isActive = true,
    required this.paymentMethod,
    required this.amount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_active': isActive,
      'payment_method': paymentMethod,
      'amount': amount,
    };
  }

  factory Subscription.fromMap(Map<String, dynamic> map) {
    return Subscription(
      id: map['id']?.toString(),
      userId: map['user_id']?.toString() ?? map['userId']?.toString() ?? '',
      startDate: DateTime.parse(map['start_date'] ?? map['startDate']),
      endDate: DateTime.parse(map['end_date'] ?? map['endDate']),
      isActive: map['is_active'] ?? map['isActive'] ?? true,
      paymentMethod: map['payment_method'] ?? map['paymentMethod'] ?? '',
      amount: map['amount'] ?? 0,
    );
  }

  bool get isExpired => DateTime.now().isAfter(endDate);

  int get daysRemaining {
    if (isExpired) return 0;
    return endDate.difference(DateTime.now()).inDays;
  }
}