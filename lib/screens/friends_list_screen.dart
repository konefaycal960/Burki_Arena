// ======================================================
// friends_list_screen.dart — CORRIGÉ
// Gère les images URL (Supabase) et chemins locaux
// ======================================================
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';
import 'profile_screen.dart';

class FriendsListScreen extends StatefulWidget {
  const FriendsListScreen({super.key});

  @override
  State<FriendsListScreen> createState() => _FriendsListScreenState();
}

class _FriendsListScreenState extends State<FriendsListScreen> {
  final SupabaseHelper _supabaseHelper = SupabaseHelper();
  List<AppUser> friends = [];
  List<AppUser> filteredFriends = [];
  TextEditingController searchController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFriends();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null) return;

    setState(() => _isLoading = true);
    final friendsMaps =
    await _supabaseHelper.getFriends(userProvider.currentUser!.id!);

    final String myId = userProvider.currentUser!.id!;
    List<AppUser> friendsList = [];

    for (var f in friendsMaps) {
      // Récupérer l'ami (pas soi-même)
      if (f['friend'] != null && f['friend']['id'] != myId) {
        friendsList.add(AppUser.fromMap(f['friend']));
      } else if (f['user'] != null && f['user']['id'] != myId) {
        friendsList.add(AppUser.fromMap(f['user']));
      }
    }

    setState(() {
      friends = friendsList;
      filteredFriends = friendsList;
      _isLoading = false;
    });
  }

  void _onSearchChanged() {
    String query = searchController.text.toLowerCase();
    setState(() {
      filteredFriends = friends.where((user) {
        return user.firstName.toLowerCase().contains(query) ||
            user.lastName.toLowerCase().contains(query);
      }).toList();
    });
  }

  /// Retourne le bon ImageProvider selon le chemin (URL ou local)
  ImageProvider? _getImageProvider(String? path) {
    if (path == null) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    final file = File(path);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  Future<void> _removeFriend(AppUser friend) async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null || friend.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer l'ami"),
        content: Text(
            "Voulez-vous vraiment supprimer ${friend.firstName} ${friend.lastName} ?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Annuler")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text("Supprimer")),
        ],
      ),
    );

    if (confirm == true) {
      await _supabaseHelper.removeFriend(
          userProvider.currentUser!.id!, friend.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${friend.firstName} retiré de vos amis")));
      _loadFriends();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Mes amis (${friends.length})"),
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadFriends)
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Rechercher un ami...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30)),
                filled: true,
                fillColor: Colors.grey[200],
              ),
            ),
          ),
          Expanded(
            child: filteredFriends.isEmpty
                ? Center(
                child: Text(friends.isEmpty
                    ? "Vous n'avez pas encore d'amis"
                    : "Aucun ami trouvé"))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredFriends.length,
              itemBuilder: (context, index) {
                final friend = filteredFriends[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 25,
                      backgroundImage:
                      _getImageProvider(friend.profileImagePath),
                      child: friend.profileImagePath == null
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    title: Text(
                        "${friend.firstName} ${friend.lastName}",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    subtitle: Text("Sport: ${friend.sport}"),
                    trailing: IconButton(
                      icon: const Icon(Icons.person_remove,
                          color: Colors.red),
                      onPressed: () => _removeFriend(friend),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              ProfileScreen(viewedUser: friend)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


// ======================================================
// friend_requests_screen.dart — CORRIGÉ
// ======================================================
