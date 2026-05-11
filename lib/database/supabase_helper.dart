import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart';
import '../models/terrain.dart';
import '../models/sport_news.dart';
import '../models/training_program.dart';

class SupabaseHelper {
  final supabase = Supabase.instance.client;

  // ===================================================
  //                   UTILISATEURS
  // ===================================================

  Future<AppUser?> signUpUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String sport,
    required String birthDate,
    String? city,
    String? region,
    String? profileImagePath,
  }) async {
    try {
      print('🔄 Début inscription...');

      // 1. Upload photo si présente
      String? imageUrl;
      if (profileImagePath != null && profileImagePath.isNotEmpty) {
        imageUrl = await uploadProfileImage(
            profileImagePath,
            email.replaceAll('@', '_').replaceAll('.', '_'));
      }

      // 2. Créer le compte Auth
      final authResponse = await supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        throw Exception('Erreur lors de la création du compte');
      }

      print('✅ Auth créé: ${authResponse.user!.id}');

      // 3. Attendre le trigger
      await Future.delayed(const Duration(milliseconds: 800));

      // 4. Créer/mettre à jour le profil complet
      final existingProfile = await supabase
          .from('profiles')
          .select()
          .eq('id', authResponse.user!.id)
          .maybeSingle();

      final profileData = {
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'phone_number': phoneNumber,
        'sport': sport,
        'birth_date': birthDate,
        'city': city,
        'region': region,
        'profile_image_path': imageUrl ?? profileImagePath,
        'show_phone_number': false,
        'show_city': true,
        'show_region': true,
        'show_birth_date': false,
        'show_sport': true,
      };

      if (existingProfile == null) {
        await supabase.from('profiles').insert({
          'id': authResponse.user!.id,
          ...profileData,
        });
        print('✅ Profil créé');
      } else {
        await supabase
            .from('profiles')
            .update(profileData)
            .eq('id', authResponse.user!.id);
        print('✅ Profil mis à jour');
      }

      // 5. Récupérer le profil complet
      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', authResponse.user!.id)
          .single();

      return AppUser.fromMap(profile);
    } catch (e) {
      print('❌ Erreur inscription: $e');
      rethrow;
    }
  }

  Future<AppUser?> signInUser(String email, String password) async {
    try {
      final authResponse = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (authResponse.user == null) return null;

      final profileData = await supabase
          .from('profiles')
          .select()
          .eq('id', authResponse.user!.id)
          .single();

      print('✅ Connexion réussie: ${authResponse.user!.id}');
      return AppUser.fromMap(profileData);
    } catch (e) {
      print('❌ Erreur connexion: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  Future<AppUser?> getCurrentUser() async {
    try {
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) return null;

      final profileData = await supabase
          .from('profiles')
          .select()
          .eq('id', currentUser.id)
          .single();

      return AppUser.fromMap(profileData);
    } catch (e) {
      print('❌ Erreur getCurrentUser: $e');
      return null;
    }
  }

  // ✅ CORRIGÉ — sauvegarde TOUS les champs dans Supabase
  Future<void> updateUser(AppUser user) async {
    if (user.id == null) {
      print('❌ updateUser: id null, annulé');
      return;
    }

    try {
      print('🔄 Mise à jour profil Supabase: ${user.id}');

      await supabase.from('profiles').update({
        'first_name': user.firstName,
        'last_name': user.lastName,
        'phone_number': user.phoneNumber,
        'sport': user.sport,
        'birth_date': user.birthDate,
        'city': user.city,
        'region': user.region,
        'profile_image_path': user.profileImagePath,
        'bio': user.bio,
        'show_phone_number': user.showPhoneNumber,
        'show_city': user.showCity,
        'show_region': user.showRegion,
        'show_birth_date': user.showBirthDate,
        'show_sport': user.showSport,
      }).eq('id', user.id!);

      print('✅ Profil mis à jour avec succès');
    } catch (e) {
      print('❌ Erreur updateUser: $e');
      rethrow;
    }
  }

  Future<void> deleteUser(String userId) async {
    await supabase.from('profiles').delete().eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> getUsers() async {
    final response = await supabase.from('profiles').select();
    return List<Map<String, dynamic>>.from(response);
  }

  // ===================================================
  //                UPLOAD D'IMAGES
  // ===================================================

  Future<String?> uploadProfileImage(String localPath, String userId) async {
    try {
      final file = File(localPath);
      if (!file.existsSync()) {
        print('⚠️ Fichier introuvable: $localPath');
        return null;
      }

      final fileName =
          'profiles/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabase.storage.from('avatars').upload(
        fileName,
        file,
        fileOptions:
        const FileOptions(contentType: 'image/jpeg', upsert: true),
      );

      final url = supabase.storage.from('avatars').getPublicUrl(fileName);
      print('✅ Image uploadée: $url');
      return url;
    } catch (e) {
      print('⚠️ Erreur upload image: $e');
      return null;
    }
  }

  Future<String?> uploadTerrainImage(
      String localPath, String terrainId) async {
    try {
      final file = File(localPath);
      if (!file.existsSync()) return null;

      final fileName =
          'terrains/$terrainId/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabase.storage.from('terrains').upload(
        fileName,
        file,
        fileOptions:
        const FileOptions(contentType: 'image/jpeg', upsert: true),
      );

      return supabase.storage.from('terrains').getPublicUrl(fileName);
    } catch (e) {
      print('⚠️ Erreur upload terrain: $e');
      return localPath;
    }
  }

  // ===================================================
  //                     TERRAINS
  // ===================================================

  Future<void> insertTerrain(Terrain terrain) async {
    final currentUser = supabase.auth.currentUser;
    final terrainId = DateTime.now().millisecondsSinceEpoch.toString();

    String? imagePath = terrain.imagePath;
    if (imagePath != null && !imagePath.startsWith('http')) {
      imagePath = await uploadTerrainImage(imagePath, terrainId);
    }

    await supabase.from('terrains').insert({
      'name': terrain.name,
      'sport': terrain.sport,
      'address': terrain.address,
      'latitude': terrain.latitude,
      'longitude': terrain.longitude,
      'description': terrain.description,
      'image_path': imagePath,
      'created_by': terrain.createdBy ?? currentUser?.id,
      'is_public': terrain.isPublic,
      'contact_info': terrain.contactInfo,
    });
  }

  Future<List<Map<String, dynamic>>> getAllTerrains() async {
    final response = await supabase
        .from('terrains')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getTerrainsBySport(String sport) async {
    final response = await supabase
        .from('terrains')
        .select()
        .eq('sport', sport)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> deleteTerrain(String terrainId) async {
    await supabase.from('terrains').delete().eq('id', terrainId);
  }

  Future<List<Map<String, dynamic>>> getUserTerrains(String userId) async {
    final response = await supabase
        .from('terrains')
        .select()
        .eq('created_by', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // ===================================================
  //                  ACTUALITÉS
  // ===================================================

  Future<void> insertNews(SportNews news) async {
    await supabase.from('sport_news').insert({
      'title': news.title,
      'content': news.content,
      'source': news.source,
      'image_url': news.imageUrl,
      'video_url': news.videoUrl,
      'category': news.category,
      'published_at': news.publishedAt.toIso8601String(),
      'external_link': news.externalLink,
      'likes': news.likes,
      'comments': news.comments,
    });
  }

  Future<List<Map<String, dynamic>>> getAllNews() async {
    final response = await supabase
        .from('sport_news')
        .select()
        .order('published_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateNewsLikes(String newsId, int likes) async {
    await supabase
        .from('sport_news')
        .update({'likes': likes}).eq('id', newsId);
  }

  Future<void> deleteNews(String newsId) async {
    await supabase.from('sport_news').delete().eq('id', newsId);
  }

  // ===================================================
  //                     AMITIÉS
  // ===================================================

  Future<void> sendFriendRequest(String senderId, String receiverId) async {
    await supabase.from('friend_requests').insert({
      'sender_id': senderId,
      'receiver_id': receiverId,
      'status': 'pending',
    });
  }

  Future<List<Map<String, dynamic>>> getPendingRequests(String userId) async {
    final response = await supabase
        .from('friend_requests')
        .select('*, sender:profiles!friend_requests_sender_id_fkey(*)')
        .eq('receiver_id', userId)
        .eq('status', 'pending');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getSentRequests(String userId) async {
    final response = await supabase
        .from('friend_requests')
        .select('*, receiver:profiles!friend_requests_receiver_id_fkey(*)')
        .eq('sender_id', userId)
        .eq('status', 'pending');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> acceptFriendRequest(String requestId) async {
    final request = await supabase
        .from('friend_requests')
        .select()
        .eq('id', requestId)
        .single();

    await supabase.from('friends').insert({
      'user_id': request['sender_id'],
      'friend_id': request['receiver_id'],
    });

    await supabase
        .from('friend_requests')
        .update({'status': 'accepted'}).eq('id', requestId);
  }

  Future<void> rejectFriendRequest(String requestId) async {
    await supabase
        .from('friend_requests')
        .update({'status': 'rejected'}).eq('id', requestId);
  }

  Future<void> deleteFriendRequest(String requestId) async {
    await supabase.from('friend_requests').delete().eq('id', requestId);
  }

  Future<List<Map<String, dynamic>>> getFriends(String userId) async {
    final response = await supabase
        .from('friends')
        .select(
        '*, friend:profiles!friends_friend_id_fkey(*), user:profiles!friends_user_id_fkey(*)')
        .or('user_id.eq.$userId,friend_id.eq.$userId');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<bool> areFriends(String userId, String friendId) async {
    final response = await supabase
        .from('friends')
        .select()
        .or('and(user_id.eq.$userId,friend_id.eq.$friendId),and(user_id.eq.$friendId,friend_id.eq.$userId)')
        .limit(1);
    return response.isNotEmpty;
  }

  Future<void> removeFriend(String userId, String friendId) async {
    await supabase.from('friends').delete().or(
        'and(user_id.eq.$userId,friend_id.eq.$friendId),and(user_id.eq.$friendId,friend_id.eq.$userId)');
  }

  // ===================================================
  //              PROGRAMMES D'ENTRAÎNEMENT
  // ===================================================

  Future<void> insertTrainingProgram(TrainingProgram program) async {
    await supabase.from('training_programs').insert({
      'user_id': program.userId,
      'sport': program.sport,
      'day_number': program.dayNumber,
      'title': program.title,
      'description': program.description,
      'exercises': program.exercises.map((e) => e.toJson()).toList(),
      'date': program.date.toIso8601String(),
      'is_completed': program.isCompleted,
    });
  }

  Future<List<Map<String, dynamic>>> getUserTrainingPrograms(
      String userId) async {
    final response = await supabase
        .from('training_programs')
        .select()
        .eq('user_id', userId)
        .order('day_number');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> getTodayTraining(String userId) async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final response = await supabase
        .from('training_programs')
        .select()
        .eq('user_id', userId)
        .gte('date', startOfDay.toIso8601String())
        .lt('date', endOfDay.toIso8601String())
        .limit(1);

    if (response.isEmpty) return null;
    return response.first;
  }

  Future<void> markTrainingCompleted(String trainingId) async {
    await supabase
        .from('training_programs')
        .update({'is_completed': true}).eq('id', trainingId);
  }

  Future<int> getCompletedTrainingsCount(String userId) async {
    final response = await supabase
        .from('training_programs')
        .select()
        .eq('user_id', userId)
        .eq('is_completed', true);
    return response.length;
  }

  // ===================================================
  //                   ABONNEMENTS
  // ===================================================

  Future<void> insertSubscription(Subscription subscription) async {
    await supabase.from('subscriptions').insert({
      'user_id': subscription.userId,
      'start_date': subscription.startDate.toIso8601String(),
      'end_date': subscription.endDate.toIso8601String(),
      'is_active': subscription.isActive,
      'payment_method': subscription.paymentMethod,
      'amount': subscription.amount,
    });
  }

  Future<Subscription?> getActiveSubscription(String userId) async {
    final response = await supabase
        .from('subscriptions')
        .select()
        .eq('user_id', userId)
        .eq('is_active', true)
        .order('end_date', ascending: false)
        .limit(1);

    if (response.isEmpty) return null;

    final sub = Subscription.fromMap(response.first);

    if (sub.isExpired && sub.id != null) {
      await supabase
          .from('subscriptions')
          .update({'is_active': false}).eq('id', sub.id!);
      return null;
    }

    return sub;
  }

  Future<List<Map<String, dynamic>>> getUserSubscriptions(
      String userId) async {
    final response = await supabase
        .from('subscriptions')
        .select()
        .eq('user_id', userId)
        .order('start_date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<DateTime?> getUserRegistrationDate(String userId) async {
    final response = await supabase
        .from('profiles')
        .select('created_at')
        .eq('id', userId)
        .single();

    if (response['created_at'] != null) {
      return DateTime.parse(response['created_at']);
    }
    return null;
  }
}
