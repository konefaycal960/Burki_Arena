// Fonctions utilitaires partagées dans toute l'application

class Helpers {
  /// Calcule l'âge à partir d'une date de naissance au format "YYYY-MM-DD"
  static int calculateAge(String birthDateString) {
    try {
      List<String> parts = birthDateString.split('-');
      if (parts.length != 3) return 0;

      DateTime birthDate = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );

      DateTime today = DateTime.now();
      int age = today.year - birthDate.year;

      if (today.month < birthDate.month ||
          (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }

      return age;
    } catch (e) {
      return 0;
    }
  }

  /// Formate une date ISO en texte relatif (ex: "Il y a 2 heures")
  static String formatRelativeTime(String? dateStr) {
    if (dateStr == null) return '';

    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inSeconds < 60) {
        return 'À l\'instant';
      } else if (diff.inMinutes < 60) {
        return 'Il y a ${diff.inMinutes} min';
      } else if (diff.inHours < 24) {
        return 'Il y a ${diff.inHours} h';
      } else if (diff.inDays < 7) {
        return 'Il y a ${diff.inDays} j';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return '';
    }
  }

  /// Formate une date au format "JJ/MM/AAAA"
  static String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  /// Valide un email
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// Valide un mot de passe (minimum 6 caractères)
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return "Veuillez entrer un mot de passe";
    }
    if (password.length < 6) {
      return "Minimum 6 caractères";
    }
    return null;
  }

  /// Valide un champ obligatoire
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return "Veuillez entrer $fieldName";
    }
    return null;
  }
}