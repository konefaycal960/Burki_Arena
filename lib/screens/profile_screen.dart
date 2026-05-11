import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';
import '../utils/helpers.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';

// ── Modèles locaux ────────────────────────────────────────
class Story {
  final String id;
  final String userId;
  final String mediaUrl;
  final String? caption;
  final DateTime expiresAt;
  final DateTime createdAt;
  Story.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        userId = m['user_id'],
        mediaUrl = m['media_url'],
        caption = m['caption'],
        expiresAt = DateTime.parse(m['expires_at']),
        createdAt = DateTime.parse(m['created_at']);
}

class Post {
  final String id;
  final String userId;
  final String mediaUrl;
  final String? caption;
  int likes;
  final int commentsCount;
  final DateTime createdAt;
  Post.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        userId = m['user_id'],
        mediaUrl = m['media_url'],
        caption = m['caption'],
        likes = m['likes'] ?? 0,
        commentsCount = m['comments_count'] ?? 0,
        createdAt = DateTime.parse(m['created_at']);
}

// ── Écran de recadrage manuel ─────────────────────────────
class _CropScreen extends StatefulWidget {
  final String imagePath;
  const _CropScreen({required this.imagePath});
  @override
  State<_CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<_CropScreen> {
  Offset _offset = Offset.zero;
  double _scale = 1.0;
  Offset _startOffset = Offset.zero;
  double _startScale = 1.0;
  ui.Image? _image;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    setState(() {
      _image = frame.image;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final cropSize = size.width * 0.85;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text("Recadrer la photo",
            style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, widget.imagePath),
            child: const Text("Utiliser",
                style: TextStyle(
                    color: Colors.deepOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ),
        ],
      ),
      body: _loading
          ? const Center(
          child: CircularProgressIndicator(color: Colors.deepOrange))
          : Column(
        children: [
          const SizedBox(height: 20),
          // Zone de recadrage
          Center(
            child: ClipRect(
              child: SizedBox(
                width: cropSize,
                height: cropSize,
                child: GestureDetector(
                  onScaleStart: (d) {
                    _startOffset = d.focalPoint - _offset;
                    _startScale = _scale;
                  },
                  onScaleUpdate: (d) {
                    setState(() {
                      _scale = (_startScale * d.scale).clamp(0.5, 4.0);
                      _offset = d.focalPoint - _startOffset;
                    });
                  },
                  child: Stack(
                    children: [
                      // Image
                      Transform.translate(
                        offset: _offset,
                        child: Transform.scale(
                          scale: _scale,
                          child: _image != null
                              ? RawImage(image: _image, fit: BoxFit.cover,
                              width: cropSize, height: cropSize)
                              : Container(color: Colors.grey),
                        ),
                      ),
                      // Overlay cercle
                      CustomPaint(
                        size: Size(cropSize, cropSize),
                        painter: _CircleOverlayPainter(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "Pincez pour zoomer • Glissez pour repositionner",
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, null),
                child: const Text("Annuler",
                    style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, widget.imagePath),
                icon: const Icon(Icons.check),
                label: const Text("Confirmer"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black54;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // Fond sombre
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    // Découper le cercle transparent
    canvas.drawCircle(
        center, radius, Paint()..blendMode = BlendMode.clear);

    // Bordure orange
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.deepOrange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Écran principal ───────────────────────────────────────
class ProfileScreen extends StatefulWidget {
  final AppUser? viewedUser;
  const ProfileScreen({super.key, this.viewedUser});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseHelper _dbHelper = SupabaseHelper();
  final ImagePicker _picker = ImagePicker();
  final _supabase = Supabase.instance.client;

  bool _isFriend = false;
  bool _isRequestSent = false;
  int _friendsCount = 0;
  int _terrainsCount = 0;
  int _trainingsCount = 0;
  List<Story> _stories = [];
  List<Post> _posts = [];
  bool _isLoadingPosts = true;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.viewedUser != null) _checkFriendshipStatus();
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadStats(), _loadStories(), _loadPosts()]);
  }

  Future<void> _loadStats() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = widget.viewedUser ?? userProvider.currentUser;
    if (user?.id == null) return;
    final friends = await _dbHelper.getFriends(user!.id!);
    final terrains = await _dbHelper.getUserTerrains(user.id!);
    final trainings = await _dbHelper.getCompletedTrainingsCount(user.id!);
    if (!mounted) return;
    setState(() {
      _friendsCount = friends.length;
      _terrainsCount = terrains.length;
      _trainingsCount = trainings;
    });
  }

  Future<void> _loadStories() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = widget.viewedUser ?? userProvider.currentUser;
    if (user?.id == null) return;
    try {
      final data = await _supabase
          .from('stories')
          .select()
          .eq('user_id', user!.id!)
          .gte('expires_at', DateTime.now().toIso8601String())
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() =>
      _stories = (data as List).map((s) => Story.fromMap(s)).toList());
    } catch (e) {
      print('⚠️ stories: $e');
    }
  }

  Future<void> _loadPosts() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = widget.viewedUser ?? userProvider.currentUser;
    if (user?.id == null) return;
    setState(() => _isLoadingPosts = true);
    try {
      final data = await _supabase
          .from('posts')
          .select()
          .eq('user_id', user!.id!)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _posts = (data as List).map((p) => Post.fromMap(p)).toList();
        _isLoadingPosts = false;
      });
    } catch (e) {
      print('⚠️ posts: $e');
      if (mounted) setState(() => _isLoadingPosts = false);
    }
  }

  Future<void> _checkFriendshipStatus() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null ||
        widget.viewedUser?.id == null) return;
    final isFriend = await _dbHelper.areFriends(
        userProvider.currentUser!.id!, widget.viewedUser!.id!);
    if (!mounted) return;
    setState(() => _isFriend = isFriend);
  }

  Future<void> _sendFriendRequest() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null ||
        widget.viewedUser?.id == null) return;
    await _dbHelper.sendFriendRequest(
        userProvider.currentUser!.id!, widget.viewedUser!.id!);
    setState(() => _isRequestSent = true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Demande d'amitié envoyée ✅")));
  }

  // ── Choisir source image ──────────────────────────────────
  Future<ImageSource?> _showSourceSheet(String title) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
          Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.deepOrange.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child:
                  const Icon(Icons.camera_alt, color: Colors.deepOrange)),
              title: const Text("Prendre une photo"),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.photo_library, color: Colors.blue)),
              title: const Text("Choisir depuis la galerie"),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Changer photo profil avec recadrage ───────────────────
  Future<void> _changeProfileImage() async {
    final source = await _showSourceSheet("Photo de profil");
    if (source == null) return;

    final picked =
    await _picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return;
    if (!mounted) return;

    // Recadrage manuel
    final croppedPath = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
          builder: (_) => _CropScreen(imagePath: picked.path)),
    );
    if (croppedPath == null) return;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final url = await _dbHelper.uploadProfileImage(
        croppedPath, userProvider.currentUser!.id!);

    AppUser updated = userProvider.currentUser!;
    updated.profileImagePath = url ?? croppedPath;
    await userProvider.updateProfile(updated);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Photo mise à jour ✅")));
  }

  // ── Ajouter une story ─────────────────────────────────────
  Future<void> _addStory() async {
    final source = await _showSourceSheet("Ajouter une story");
    if (source == null) return;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final userId = userProvider.currentUser?.id;
    if (userId == null) return;

    final picked =
    await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    try {
      final file = File(picked.path);
      final fileName =
          'stories/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _supabase.storage.from('posts').upload(
        fileName, file,
        fileOptions: const FileOptions(
            contentType: 'image/jpeg', upsert: true),
      );
      final url = _supabase.storage.from('posts').getPublicUrl(fileName);

      await _supabase.from('stories').insert({
        'user_id': userId,
        'media_url': url,
        'media_type': 'image',
        'expires_at': DateTime.now()
            .add(const Duration(hours: 24))
            .toIso8601String(),
      });

      await _loadStories();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Story publiée ✅ (24h)")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Erreur story: $e")));
    }
  }

  // ── Ajouter un post ───────────────────────────────────────
  Future<void> _addPost() async {
    final source = await _showSourceSheet("Nouvelle publication");
    if (source == null) return;

    final picked =
    await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    if (!mounted) return;

    final captionController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.file(File(picked.path),
                height: 250, width: double.infinity, fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              TextField(
                controller: captionController,
                maxLines: 2,
                maxLength: 150,
                decoration: InputDecoration(
                  hintText: "Ajouter une légende...",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text("Annuler"))),
                const SizedBox(width: 12),
                Expanded(
                    child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange),
                        child: const Text("Publier"))),
              ]),
            ]),
          ),
        ]),
      ),
    );
    if (confirmed != true) return;

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final userId = userProvider.currentUser?.id;
    if (userId == null) return;

    try {
      final file = File(picked.path);
      final fileName =
          'posts/$userId/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _supabase.storage.from('posts').upload(
        fileName, file,
        fileOptions: const FileOptions(
            contentType: 'image/jpeg', upsert: true),
      );
      final url = _supabase.storage.from('posts').getPublicUrl(fileName);

      await _supabase.from('posts').insert({
        'user_id': userId,
        'media_url': url,
        'media_type': 'image',
        'caption': captionController.text.trim().isEmpty
            ? null
            : captionController.text.trim(),
      });

      await _loadPosts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Publication ajoutée ✅")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Erreur: $e")));
    }
  }

  // ── Helpers ───────────────────────────────────────────────
  ImageProvider? _getImageProvider(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    final file = File(path);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  void _copyUsername(String username) {
    Clipboard.setData(ClipboardData(text: '@$username'));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Nom d'utilisateur copié ✅"),
        duration: Duration(seconds: 1)));
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays}j';
    return '${date.day}/${date.month}/${date.year}';
  }

  // ── BUILD PRINCIPAL ───────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    if (userProvider.currentUser == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    final isOwnProfile = widget.viewedUser == null ||
        widget.viewedUser?.id == userProvider.currentUser!.id;
    final user =
    isOwnProfile ? userProvider.currentUser! : widget.viewedUser!;
    final username =
        '${user.firstName.toLowerCase()}${user.lastName.toLowerCase()}';

    return Scaffold(
      backgroundColor: Colors.white,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            pinned: true,
            floating: true,
            backgroundColor: Colors.white,
            elevation: 0.5,
            leading: widget.viewedUser != null
                ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.pop(context))
                : null,
            title: GestureDetector(
              onTap: () => _copyUsername(username),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('@$username',
                          style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      const SizedBox(width: 4),
                      const Icon(Icons.copy, size: 13, color: Colors.grey),
                    ]),
                    Text(user.sport,
                        style: TextStyle(
                            color: Colors.grey[500], fontSize: 12)),
                  ]),
            ),
            actions: isOwnProfile
                ? [
              IconButton(
                  icon: const Icon(Icons.add_box_outlined,
                      color: Colors.black),
                  onPressed: _addPost,
                  tooltip: "Nouvelle publication"),
              IconButton(
                  icon: const Icon(Icons.menu, color: Colors.black),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()))),
            ]
                : [
              IconButton(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.black),
                  onPressed: () {}),
            ],
          ),
          SliverToBoxAdapter(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Photo + Stats
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(children: [
                            GestureDetector(
                              onTap: () {
                                final img = _getImageProvider(
                                    user.profileImagePath);
                                if (img == null) return;
                                showDialog(
                                    context: context,
                                    builder: (_) => Dialog(
                                      backgroundColor: Colors.transparent,
                                      child: InteractiveViewer(
                                          child: Image(
                                              image: img,
                                              fit: BoxFit.contain)),
                                    ));
                              },
                              child: Container(
                                width: 90, height: 90,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: _stories.isNotEmpty
                                            ? Colors.deepOrange
                                            : Colors.grey[300]!,
                                        width: 2.5)),
                                child: CircleAvatar(
                                  radius: 43,
                                  backgroundColor: Colors.grey[200],
                                  backgroundImage: _getImageProvider(
                                      user.profileImagePath),
                                  child: user.profileImagePath == null
                                      ? Icon(Icons.person,
                                      size: 45,
                                      color: Colors.grey[400])
                                      : null,
                                ),
                              ),
                            ),
                            if (isOwnProfile)
                              Positioned(
                                bottom: 0, right: 0,
                                child: GestureDetector(
                                  onTap: _changeProfileImage,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: const BoxDecoration(
                                        color: Colors.deepOrange,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt,
                                        color: Colors.white, size: 14),
                                  ),
                                ),
                              ),
                          ]),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceAround,
                              children: [
                                _buildStat('${_posts.length}', "Posts"),
                                _buildStat('$_friendsCount', "Amis"),
                                _buildStat('$_trainingsCount', "Séances"),
                              ],
                            ),
                          ),
                        ]),
                  ),

                  // Infos texte
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Text('${user.firstName} ${user.lastName}',
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            if (user.showSport)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                    color: Colors.deepOrange
                                        .withOpacity(0.1),
                                    borderRadius:
                                    BorderRadius.circular(12)),
                                child: Text(user.sport,
                                    style: const TextStyle(
                                        color: Colors.deepOrange,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ),
                          ]),
                          if (user.bio != null &&
                              user.bio!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(user.bio!,
                                style: const TextStyle(
                                    fontSize: 13, height: 1.4)),
                          ],
                          if (user.showCity && user.city != null) ...[
                            const SizedBox(height: 4),
                            Row(children: [
                              Icon(Icons.location_on,
                                  size: 13, color: Colors.grey[500]),
                              const SizedBox(width: 3),
                              Text(
                                '${user.city}'
                                    '${user.showRegion && user.region != null ? ', ${user.region}' : ''}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600]),
                              ),
                            ]),
                          ],
                          if (user.showBirthDate) ...[
                            const SizedBox(height: 2),
                            Row(children: [
                              Icon(Icons.cake,
                                  size: 13, color: Colors.grey[500]),
                              const SizedBox(width: 3),
                              Text(
                                  '${Helpers.calculateAge(user.birthDate)} ans',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600])),
                            ]),
                          ],
                          // Téléphone — respecte confidentialité
                          if (user.showPhoneNumber || isOwnProfile) ...[
                            const SizedBox(height: 2),
                            Row(children: [
                              Icon(Icons.phone,
                                  size: 13, color: Colors.grey[500]),
                              const SizedBox(width: 3),
                              Text(user.phoneNumber,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600])),
                              if (isOwnProfile &&
                                  !user.showPhoneNumber) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius:
                                      BorderRadius.circular(8)),
                                  child: Text("privé",
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[600])),
                                ),
                              ],
                            ]),
                          ],
                          if (_terrainsCount > 0) ...[
                            const SizedBox(height: 2),
                            Row(children: [
                              Icon(Icons.stadium,
                                  size: 13, color: Colors.grey[500]),
                              const SizedBox(width: 3),
                              Text(
                                  '$_terrainsCount terrain(s) ajouté(s)',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600])),
                            ]),
                          ],
                        ]),
                  ),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: isOwnProfile
                        ? _buildOwnButtons(userProvider)
                        : _buildVisitorButtons(),
                  ),

                  const SizedBox(height: 12),
                  _buildStoriesRow(isOwnProfile),
                  const SizedBox(height: 4),

                  TabBar(
                    controller: _tabController,
                    indicatorColor: Colors.deepOrange,
                    labelColor: Colors.deepOrange,
                    unselectedLabelColor: Colors.grey,
                    tabs: const [
                      Tab(icon: Icon(Icons.grid_on)),
                      Tab(icon: Icon(Icons.info_outline)),
                    ],
                  ),
                ]),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildPostsGrid(isOwnProfile),
            _buildInfoTab(user, isOwnProfile),
          ],
        ),
      ),
    );
  }

  Widget _buildStoriesRow(bool isOwnProfile) {
    return SizedBox(
      height: 90,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          if (isOwnProfile)
            GestureDetector(
              onTap: _addStory,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(children: [
                  Container(
                    width: 58, height: 58,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.grey[300]!, width: 2)),
                    child: const Icon(Icons.add,
                        color: Colors.deepOrange, size: 28),
                  ),
                  const SizedBox(height: 4),
                  Text("Story",
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[600])),
                ]),
              ),
            ),
          ..._stories.map((story) => GestureDetector(
            onTap: () => _viewStory(story),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(children: [
                Container(
                  width: 58, height: 58,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.deepOrange, Colors.orange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(2.5),
                  child: ClipOval(
                    child: Image.network(story.mediaUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image)),
                  ),
                ),
                const SizedBox(height: 4),
                Text("Story",
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey[600])),
              ]),
            ),
          )),
          if (_stories.isEmpty && !isOwnProfile)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text("Aucune story active",
                    style: TextStyle(
                        color: Colors.grey[400], fontSize: 13)),
              ),
            ),
        ],
      ),
    );
  }

  void _viewStory(Story story) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(children: [
          Center(
            child: InteractiveViewer(
              child: Image.network(story.mediaUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, color: Colors.white)),
            ),
          ),
          Positioned(
            top: 40, right: 16,
            child: IconButton(
                icon: const Icon(Icons.close,
                    color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context)),
          ),
          if (story.caption != null)
            Positioned(
              bottom: 40, left: 16, right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(story.caption!,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14)),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _buildPostsGrid(bool isOwnProfile) {
    if (_isLoadingPosts) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_posts.isEmpty) {
      return Center(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_camera_outlined,
                  size: 60, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Text("Aucune publication",
                  style:
                  TextStyle(color: Colors.grey[500], fontSize: 14)),
              if (isOwnProfile) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _addPost,
                  icon: const Icon(Icons.add, color: Colors.deepOrange),
                  label: const Text("Ajouter une publication",
                      style: TextStyle(color: Colors.deepOrange)),
                ),
              ],
            ]),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2),
      itemCount: _posts.length,
      itemBuilder: (context, index) {
        final post = _posts[index];
        return GestureDetector(
          onTap: () => _viewPost(post),
          child: Stack(fit: StackFit.expand, children: [
            Image.network(post.mediaUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image))),
            if (post.likes > 0)
              Positioned(
                bottom: 4, left: 4,
                child: Row(children: [
                  const Icon(Icons.favorite,
                      color: Colors.white, size: 14),
                  const SizedBox(width: 2),
                  Text('${post.likes}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ]),
              ),
          ]),
        );
      },
    );
  }

  void _viewPost(Post post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        builder: (_, ctrl) => Column(children: [
          Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: SingleChildScrollView(
              controller: ctrl,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.network(post.mediaUrl,
                        width: double.infinity, fit: BoxFit.cover),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              IconButton(
                                icon: const Icon(Icons.favorite_border,
                                    color: Colors.red),
                                onPressed: () async {
                                  await _supabase
                                      .from('posts')
                                      .update(
                                      {'likes': post.likes + 1})
                                      .eq('id', post.id);
                                  post.likes++;
                                  setState(() {});
                                  if (mounted) Navigator.pop(context);
                                },
                              ),
                              Text('${post.likes}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(width: 16),
                              const Icon(Icons.comment_outlined,
                                  color: Colors.grey),
                              const SizedBox(width: 4),
                              Text('${post.commentsCount}'),
                            ]),
                            if (post.caption != null) ...[
                              const SizedBox(height: 8),
                              Text(post.caption!,
                                  style:
                                  const TextStyle(fontSize: 14)),
                            ],
                            const SizedBox(height: 8),
                            Text(_formatDate(post.createdAt),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500])),
                          ]),
                    ),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(value,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black)),
      const SizedBox(height: 2),
      Text(label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }

  Widget _buildOwnButtons(UserProvider userProvider) {
    return Row(children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () async {
            AppUser? updated = await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                      currentUser: userProvider.currentUser!)),
            );
            if (updated != null) {
              await userProvider.updateProfile(updated);
              setState(() {});
            }
          },
          style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey[300]!),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(vertical: 8)),
          child: const Text("Modifier le profil",
              style: TextStyle(
                  color: Colors.black, fontWeight: FontWeight.w600)),
        ),
      ),
      const SizedBox(width: 8),
      OutlinedButton(
        onPressed: _addStory,
        style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.grey[300]!),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            padding:
            const EdgeInsets.symmetric(vertical: 8, horizontal: 12)),
        child: const Icon(Icons.add_circle_outline,
            color: Colors.deepOrange, size: 22),
      ),
      const SizedBox(width: 8),
      OutlinedButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SettingsScreen())),
        style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.grey[300]!),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            padding:
            const EdgeInsets.symmetric(vertical: 8, horizontal: 12)),
        child:
        const Icon(Icons.settings, color: Colors.black, size: 20),
      ),
    ]);
  }

  Widget _buildVisitorButtons() {
    return Row(children: [
      Expanded(
        child: ElevatedButton(
          onPressed:
          _isFriend || _isRequestSent ? null : _sendFriendRequest,
          style: ElevatedButton.styleFrom(
              backgroundColor: _isFriend || _isRequestSent
                  ? Colors.grey[300]
                  : Colors.deepOrange,
              foregroundColor: _isFriend || _isRequestSent
                  ? Colors.black
                  : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(vertical: 10)),
          child: Text(
              _isRequestSent
                  ? "Demande envoyée"
                  : _isFriend
                  ? "Déjà ami(e) ✅"
                  : "Ajouter comme ami",
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      if (_isFriend) ...[
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () {},
          style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.deepOrange),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(
                  vertical: 10, horizontal: 16)),
          child: const Icon(Icons.message, color: Colors.deepOrange),
        ),
      ],
    ]);
  }

  Widget _buildInfoTab(AppUser user, bool isOwnProfile) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      _buildInfoSection("Sport", [
        if (user.showSport)
          _buildInfoTile(Icons.sports, "Sport", user.sport),
        if (user.showBirthDate)
          _buildInfoTile(Icons.cake, "Âge",
              "${Helpers.calculateAge(user.birthDate)} ans"),
      ]),
      if (user.showCity || user.showRegion)
        _buildInfoSection("Localisation", [
          if (user.showCity && user.city != null)
            _buildInfoTile(Icons.location_city, "Ville", user.city!),
          if (user.showRegion && user.region != null)
            _buildInfoTile(Icons.map, "Région", user.region!),
        ]),
      if (isOwnProfile || user.showPhoneNumber)
        _buildInfoSection("Contact",
            [_buildInfoTile(Icons.phone, "Téléphone", user.phoneNumber)]),
      _buildInfoSection("Activité", [
        _buildInfoTile(Icons.people, "Amis", "$_friendsCount"),
        _buildInfoTile(Icons.stadium, "Terrains", "$_terrainsCount"),
        _buildInfoTile(
            Icons.fitness_center, "Séances", "$_trainingsCount"),
        _buildInfoTile(
            Icons.photo_library, "Publications", "${_posts.length}"),
      ]),
    ]);
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    final visible = children.where((w) => w is Padding).toList();
    if (visible.isEmpty) return const SizedBox();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title.toUpperCase(),
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.grey[500],
              letterSpacing: 0.8)),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!)),
        child: Column(children: children),
      ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Icon(icon, size: 20, color: Colors.deepOrange),
        const SizedBox(width: 16),
        Text(label,
            style: TextStyle(fontSize: 14, color: Colors.grey[600])),
        const Spacer(),
        Text(value,
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
