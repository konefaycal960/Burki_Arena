import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';
import '../utils/helpers.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppUser? viewedUser;
  const ProfileScreen({super.key, this.viewedUser});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseHelper _dbHelper = SupabaseHelper();
  final ImagePicker _picker = ImagePicker();
  bool _isFriend = false;
  bool _isRequestSent = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewedUser != null) _checkFriendshipStatus();
  }

  Future<void> _checkFriendshipStatus() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser == null || widget.viewedUser == null) return;
    final isFriend = await _dbHelper.areFriends(
        userProvider.currentUser!.id!, widget.viewedUser!.id!);
    setState(() => _isFriend = isFriend);
  }

  Future<void> _sendFriendRequest() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser == null || widget.viewedUser == null) return;
    await _dbHelper.sendFriendRequest(
        userProvider.currentUser!.id!, widget.viewedUser!.id!);
    setState(() => _isRequestSent = true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Demande d'amitié envoyée ✅")),
    );
  }

  Future<void> _changeProfileImage() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser == null) return;

    final pickedFile =
    await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile == null) return;

    // Upload vers Supabase Storage
    final imageUrl = await _dbHelper.uploadProfileImage(
        pickedFile.path, userProvider.currentUser!.id!);

    AppUser updatedUser = userProvider.currentUser!;
    // Utiliser l'URL Supabase si disponible, sinon le chemin local
    updatedUser.profileImagePath = imageUrl ?? pickedFile.path;

    await userProvider.updateProfile(updatedUser);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Photo de profil mise à jour ✅")),
    );
  }

  /// Affiche l'image de profil (URL Supabase ou fichier local)
  ImageProvider? _getImageProvider(String? imagePath) {
    if (imagePath == null) return null;
    if (imagePath.startsWith('http')) {
      return NetworkImage(imagePath);
    }
    final file = File(imagePath);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  void _showFullImage(String imagePath) {
    final imageProvider = _getImageProvider(imagePath);
    if (imageProvider == null) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(
          child: Image(image: imageProvider, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    if (userProvider.currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isOwnProfile = widget.viewedUser == null ||
        widget.viewedUser?.id == userProvider.currentUser!.id;
    final user = widget.viewedUser ?? userProvider.currentUser!;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            pinned: true,
            backgroundColor: Colors.white,
            elevation: 0,
            leading: widget.viewedUser != null
                ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context))
                : null,
            title: Text(
              isOwnProfile
                  ? "Mon profil"
                  : "@${user.firstName.toLowerCase()}",
              style: const TextStyle(
                  color: Colors.black, fontWeight: FontWeight.bold),
            ),
            actions: isOwnProfile
                ? [
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.black),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SettingsScreen())),
              )
            ]
                : null,
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (user.profileImagePath != null) {
                          _showFullImage(user.profileImagePath!);
                        }
                      },
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: Colors.grey[300]!, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 48,
                          backgroundColor: Colors.grey[200],
                          backgroundImage:
                          _getImageProvider(user.profileImagePath),
                          child: user.profileImagePath == null
                              ? Icon(Icons.person,
                              size: 50, color: Colors.grey[400])
                              : null,
                        ),
                      ),
                    ),
                    if (isOwnProfile)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _changeProfileImage,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.deepOrange,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "${user.firstName} ${user.lastName}",
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "@${user.firstName.toLowerCase()}${user.lastName.toLowerCase()}",
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      if (user.showSport)
                        _buildInfoRow(Icons.sports, user.sport),
                      if (user.showCity && user.city != null)
                        _buildInfoRow(Icons.location_city, user.city!),
                      if (user.showRegion && user.region != null)
                        _buildInfoRow(Icons.map, user.region!),
                      if (isOwnProfile || user.showPhoneNumber)
                        _buildInfoRow(Icons.phone, user.phoneNumber),
                      if (user.showBirthDate)
                        _buildInfoRow(Icons.cake,
                            "${Helpers.calculateAge(user.birthDate)} ans"),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (user.bio != null && user.bio!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(user.bio!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, height: 1.5)),
                    ),
                  ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: isOwnProfile
                      ? _buildOwnProfileButtons()
                      : _buildVisitorButtons(),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
      ]),
    );
  }

  Widget _buildOwnProfileButtons() {
    return ElevatedButton(
      onPressed: () async {
        final userProvider =
        Provider.of<UserProvider>(context, listen: false);
        AppUser? updatedUser = await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  EditProfileScreen(currentUser: userProvider.currentUser!)),
        );
        if (updatedUser != null) await userProvider.updateProfile(updatedUser);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[200],
        foregroundColor: Colors.black,
        elevation: 0,
        minimumSize: const Size(double.infinity, 45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: const Text("Modifier le profil",
          style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildVisitorButtons() {
    return ElevatedButton(
      onPressed: _isFriend || _isRequestSent ? null : _sendFriendRequest,
      style: ElevatedButton.styleFrom(
        backgroundColor:
        _isFriend || _isRequestSent ? Colors.grey[300] : Colors.deepOrange,
        foregroundColor:
        _isFriend || _isRequestSent ? Colors.black : Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        _isRequestSent
            ? "Demande envoyée"
            : _isFriend
            ? "Déjà ami(e)"
            : "Ajouter",
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
