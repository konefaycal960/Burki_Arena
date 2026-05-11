import '../models/training_program.dart';

class TrainingGeneratorService {
  static List<TrainingProgram> generateYearProgram(String userId, String sport) {
    List<TrainingProgram> programs = [];
    DateTime startDate = DateTime.now();

    for (int day = 1; day <= 365; day++) {
      final program = _generateDayProgram(
        userId: userId,
        sport: sport,
        dayNumber: day,
        date: startDate.add(Duration(days: day - 1)),
      );
      programs.add(program);
    }

    return programs;
  }

  static TrainingProgram _generateDayProgram({
    required String userId,
    required String sport,
    required int dayNumber,
    required DateTime date,
  }) {
    String phase;
    if (dayNumber <= 90) {
      phase = "Débutant";
    } else if (dayNumber <= 180) {
      phase = "Intermédiaire";
    } else if (dayNumber <= 270) {
      phase = "Avancé";
    } else {
      phase = "Expert";
    }

    bool isRestDay = dayNumber % 7 == 0;

    if (isRestDay) {
      return TrainingProgram(
        userId: userId,
        sport: sport,
        dayNumber: dayNumber,
        title: "Jour de repos",
        description: "Récupération active. Étirements légers.",
        exercises: [
          Exercise(
            name: "Étirements complets",
            duration: "15 min",
            sets: "1",
            reps: "-",
            description: "Étirements doux",
          ),
        ],
        date: date,
      );
    }

    switch (sport) {
      case 'Football':
        return _generateFootballProgram(userId, dayNumber, phase, date);
      case 'Basketball':
        return _generateBasketballProgram(userId, dayNumber, phase, date);
      case 'Athlétisme':
        return _generateAthleticsProgram(userId, dayNumber, phase, date);
      case 'Tennis':
        return _generateTennisProgram(userId, dayNumber, phase, date);
      case 'Volleyball':
        return _generateVolleyballProgram(userId, dayNumber, phase, date);
      default:
        return _generateGeneralProgram(userId, dayNumber, phase, date, sport);
    }
  }

  static TrainingProgram _generateFootballProgram(
      String userId, int dayNumber, String phase, DateTime date) {
    return TrainingProgram(
      userId: userId,
      sport: 'Football',
      dayNumber: dayNumber,
      title: "Jour $dayNumber - Football ($phase)",
      description: "Entraînement de football",
      exercises: [
        Exercise(name: "Échauffement", duration: "15 min", sets: "1", reps: "-", description: "Course légère"),
        Exercise(name: "Contrôle de balle", duration: "20 min", sets: "4", reps: "10", description: "Jonglages"),
        Exercise(name: "Tirs au but", duration: "20 min", sets: "3", reps: "15", description: "Tirs"),
      ],
      date: date,
    );
  }

  static TrainingProgram _generateBasketballProgram(
      String userId, int dayNumber, String phase, DateTime date) {
    return TrainingProgram(
      userId: userId,
      sport: 'Basketball',
      dayNumber: dayNumber,
      title: "Jour $dayNumber - Basket ($phase)",
      description: "Entraînement de basketball",
      exercises: [
        Exercise(name: "Dribbles", duration: "20 min", sets: "4", reps: "10", description: "Dribbles"),
        Exercise(name: "Tirs", duration: "30 min", sets: "5", reps: "20", description: "Tirs"),
      ],
      date: date,
    );
  }

  static TrainingProgram _generateAthleticsProgram(
      String userId, int dayNumber, String phase, DateTime date) {
    return TrainingProgram(
      userId: userId,
      sport: 'Athlétisme',
      dayNumber: dayNumber,
      title: "Jour $dayNumber - Athlé ($phase)",
      description: "Programme d'athlétisme",
      exercises: [
        Exercise(name: "Endurance", duration: "30 min", sets: "1", reps: "-", description: "Course"),
        Exercise(name: "Fractionné", duration: "20 min", sets: "8", reps: "400m", description: "Sprints"),
      ],
      date: date,
    );
  }

  static TrainingProgram _generateTennisProgram(
      String userId, int dayNumber, String phase, DateTime date) {
    return TrainingProgram(
      userId: userId,
      sport: 'Tennis',
      dayNumber: dayNumber,
      title: "Jour $dayNumber - Tennis ($phase)",
      description: "Entraînement tennis",
      exercises: [
        Exercise(name: "Coups droits", duration: "25 min", sets: "5", reps: "20", description: "Frappes"),
        Exercise(name: "Service", duration: "20 min", sets: "4", reps: "25", description: "Service"),
      ],
      date: date,
    );
  }

  static TrainingProgram _generateVolleyballProgram(
      String userId, int dayNumber, String phase, DateTime date) {
    return TrainingProgram(
      userId: userId,
      sport: 'Volleyball',
      dayNumber: dayNumber,
      title: "Jour $dayNumber - Volley ($phase)",
      description: "Entraînement volleyball",
      exercises: [
        Exercise(name: "Passes", duration: "20 min", sets: "4", reps: "30", description: "Manchettes"),
        Exercise(name: "Smashes", duration: "25 min", sets: "5", reps: "15", description: "Attaques"),
      ],
      date: date,
    );
  }

  static TrainingProgram _generateGeneralProgram(
      String userId, int dayNumber, String phase, DateTime date, String sport) {
    return TrainingProgram(
      userId: userId,
      sport: sport,
      dayNumber: dayNumber,
      title: "Jour $dayNumber - $sport ($phase)",
      description: "Programme général",
      exercises: [
        Exercise(name: "Échauffement", duration: "15 min", sets: "1", reps: "-", description: "Mobilité"),
        Exercise(name: "Technique", duration: "30 min", sets: "4", reps: "15", description: "Technique"),
        Exercise(name: "Cardio", duration: "20 min", sets: "1", reps: "-", description: "Endurance"),
      ],
      date: date,
    );
  }
}