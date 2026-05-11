class AppUser {
  String? id;
  String? email; // 👈 AJOUTÉ ICI
  String firstName;
  String lastName;
  String phoneNumber;
  String password;
  String sport;
  String birthDate;
  String? profileImagePath;
  String? city;
  String? region;
  String? bio;
  bool showPhoneNumber;
  bool showCity;
  bool showRegion;
  bool showBirthDate;
  bool showSport;

  AppUser({
    this.id,
    this.email, // 👈 AJOUTÉ ICI
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.password,
    required this.sport,
    required this.birthDate,
    this.profileImagePath,
    this.city,
    this.region,
    this.bio,
    this.showPhoneNumber = false,
    this.showCity = true,
    this.showRegion = true,
    this.showBirthDate = false,
    this.showSport = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email, // 👈 AJOUTÉ ICI
      'first_name': firstName,
      'last_name': lastName,
      'phone_number': phoneNumber,
      'sport': sport,
      'birth_date': birthDate,
      'profile_image_path': profileImagePath,
      'city': city,
      'region': region,
      'bio': bio,
      'show_phone_number': showPhoneNumber,
      'show_city': showCity,
      'show_region': showRegion,
      'show_birth_date': showBirthDate,
      'show_sport': showSport,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id']?.toString(),
      email: map['email'], // 👈 AJOUTÉ ICI
      firstName: map['first_name'] ?? map['firstName'] ?? '',
      lastName: map['last_name'] ?? map['lastName'] ?? '',
      phoneNumber: map['phone_number'] ?? map['phoneNumber'] ?? '',
      password: map['password'] ?? '',
      sport: map['sport'] ?? '',
      birthDate: map['birth_date'] ?? map['birthDate'] ?? '',
      profileImagePath: map['profile_image_path'] ?? map['profileImagePath'],
      city: map['city'],
      region: map['region'],
      bio: map['bio'],
      showPhoneNumber: map['show_phone_number'] ?? map['showPhoneNumber'] ?? false,
      showCity: map['show_city'] ?? map['showCity'] ?? true,
      showRegion: map['show_region'] ?? map['showRegion'] ?? true,
      showBirthDate: map['show_birth_date'] ?? map['showBirthDate'] ?? false,
      showSport: map['show_sport'] ?? map['showSport'] ?? true,
    );
  }
}