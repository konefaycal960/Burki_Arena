import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../providers/user_provider.dart';
import '../database/supabase_helper.dart';
import '../services/news_service.dart';
import 'profile_screen.dart';
import 'friend_requests_screen.dart';
import 'friends_list_screen.dart';
import 'terrains_screen.dart';
import 'training_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseHelper _supabaseHelper = SupabaseHelper();

  // Actualités
  List<NewsArticle> _articles = [];
  bool _isLoading = true;
  String _selectedCategory = 'Tous 🌍';

  // Recherche — type SearchResult (différent de NewsArticle)
  List<SearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _isSearchMode = false;
  int _currentIndex = 0;
  int _pendingRequestsCount = 0;

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('fr', timeago.FrMessages());
    _tabController = TabController(
        length: NewsService.categories.length, vsync: this);
    _tabController.addListener(_onCategoryChanged);
    _loadNews();
    _loadPendingRequestsCount();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadNews() async {
    setState(() => _isLoading = true);
    try {
      final articles =
      await NewsService.loadByCategory(_selectedCategory);
      if (!mounted) return;
      setState(() {
        _articles = articles;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ loadNews: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _onCategoryChanged() {
    if (_tabController.indexIsChanging) return;
    final cat = NewsService.categories[_tabController.index];
    if (cat == _selectedCategory) return;
    setState(() {
      _selectedCategory = cat;
      _isSearchMode = false;
      _searchController.clear();
    });
    _loadNews();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (query.isEmpty) {
      setState(() {
        _isSearchMode = false;
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearchMode = true;
      _isSearching = true;
    });

    _searchDebounce =
        Timer(const Duration(milliseconds: 600), () async {
          // googleSearch retourne List<SearchResult>
          final List<SearchResult> results =
          await NewsService.googleSearch(query);
          if (!mounted) return;
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        });
  }

  Future<void> _loadPendingRequestsCount() async {
    final userProvider =
    Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null) return;
    final requests = await _supabaseHelper
        .getPendingRequests(userProvider.currentUser!.id!);
    if (!mounted) return;
    setState(() => _pendingRequestsCount = requests.length);
  }

  Future<void> _openUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'ouvrir le lien")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildNewsTab(),
          const TerrainsScreen(),
          const TrainingScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.newspaper), label: "Actualités"),
          BottomNavigationBarItem(
              icon: Icon(Icons.stadium), label: "Terrains"),
          BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center), label: "Entraînement"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person), label: "Profil"),
        ],
      ),
    );
  }

  Widget _buildNewsTab() {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            floating: true,
            pinned: true,
            backgroundColor: Colors.deepOrange,
            title: const Text("Actualités Sport",
                style: TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              Stack(children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                            const FriendRequestsScreen()));
                    _loadPendingRequestsCount();
                  },
                ),
                if (_pendingRequestsCount > 0)
                  Positioned(
                    right: 8, top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: Text('$_pendingRequestsCount',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ]),
              IconButton(
                icon: const Icon(Icons.people_outline),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const FriendsListScreen())),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(100),
              child: Column(children: [
                // ── Barre de recherche ─────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 6)
                      ],
                    ),
                    child: Row(children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 12),
                        child: Icon(Icons.search,
                            color: Colors.deepOrange, size: 20),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (q) => _onSearchChanged(q),
                          decoration: InputDecoration(
                            hintText:
                            "Rechercher n'importe quoi...",
                            hintStyle: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 13),
                            border: InputBorder.none,
                            contentPadding:
                            const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 12),
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.close,
                              color: Colors.grey, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        ),
                    ]),
                  ),
                ),

                // ── Onglets catégories ─────────────────
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: Colors.white,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12),
                  tabs: NewsService.categories
                      .map((cat) => Tab(text: cat))
                      .toList(),
                ),
              ]),
            ),
          ),
        ],
        body: _isSearchMode
            ? _buildSearchResults()
            : _isLoading
            ? _buildSkeletonLoader()
            : RefreshIndicator(
          onRefresh: _loadNews,
          color: Colors.deepOrange,
          child: _articles.isEmpty
              ? _buildEmptyState()
              : _buildArticlesList(),
        ),
      ),
    );
  }

  // ── Liste actualités ──────────────────────────────────────
  Widget _buildArticlesList() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _articles.length,
      itemBuilder: (context, index) {
        final article = _articles[index];
        if (index == 0 && article.isBurkina) {
          return _buildFeaturedCard(article);
        }
        return _buildArticleCard(article);
      },
    );
  }

  // ── Résultats recherche (SearchResult) ────────────────────
  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.deepOrange),
            SizedBox(height: 12),
            Text("Recherche en cours...",
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 60, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                  "Aucun résultat pour '${_searchController.text}'",
                  style: TextStyle(
                      color: Colors.grey[600], fontSize: 15)),
            ]),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResults.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              "${_searchResults.length} résultat(s) pour '${_searchController.text}'",
              style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                  fontStyle: FontStyle.italic),
            ),
          );
        }
        // Utilise SearchResult ici (pas NewsArticle)
        return _buildSearchCard(_searchResults[index - 1]);
      },
    );
  }

  // ── Carte résultat recherche (SearchResult) ───────────────
  Widget _buildSearchCard(SearchResult result) {
    return GestureDetector(
      onTap: () => _openUrl(result.url),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(12)),
                child: SizedBox(
                  width: 90, height: 90,
                  child: result.imageUrl != null
                      ? Image.network(result.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _buildIconBox(result.source))
                      : _buildIconBox(result.source),
                ),
              ),

              // Contenu
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Source en vert comme Google
                        Row(children: [
                          const Icon(Icons.public,
                              size: 12, color: Colors.green),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(result.source,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.green,
                                    fontWeight: FontWeight.w500),
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (result.publishedAt != null)
                            Text(
                              timeago.format(result.publishedAt!,
                                  locale: 'fr'),
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey[500]),
                            ),
                        ]),
                        const SizedBox(height: 4),

                        // Titre en bleu comme Google
                        Text(result.title,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A0DAB),
                                height: 1.3),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),

                        // Description
                        Text(result.description,
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[700],
                                height: 1.3),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ]),
                ),
              ),
            ]),
      ),
    );
  }

  Widget _buildIconBox(String source) {
    return Container(
      color: Colors.deepOrange.withOpacity(0.08),
      child: Center(
        child: Text(
          source.isNotEmpty ? source[0].toUpperCase() : 'W',
          style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.deepOrange.withOpacity(0.4)),
        ),
      ),
    );
  }

  // ── Carte vedette Burkina ─────────────────────────────────
  Widget _buildFeaturedCard(NewsArticle article) {
    return GestureDetector(
      onTap: () => _openUrl(article.url),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(children: [
            Positioned.fill(
              child: article.imageUrl != null
                  ? Image.network(article.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      _colorBg(article.category))
                  : _colorBg(article.category),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.9)
                    ],
                    stops: const [0.3, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        _badge("🇧🇫 Burkina Faso", Colors.deepOrange),
                        const SizedBox(width: 6),
                        _badge(article.category,
                            _catColor(article.category).withOpacity(0.9)),
                      ]),
                      const SizedBox(height: 8),
                      Text(article.title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              height: 1.3),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: Text(
                            '${article.source} • ${timeago.format(article.publishedAt, locale: 'fr')}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.deepOrange,
                              borderRadius: BorderRadius.circular(20)),
                          child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text("Lire",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                                SizedBox(width: 4),
                                Icon(Icons.open_in_new,
                                    color: Colors.white, size: 12),
                              ]),
                        ),
                      ]),
                    ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Carte article normale (NewsArticle) ───────────────────
  Widget _buildArticleCard(NewsArticle article) {
    return GestureDetector(
      onTap: () => _openUrl(article.url),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(12)),
                child: SizedBox(
                  width: 100, height: 100,
                  child: article.imageUrl != null
                      ? Image.network(article.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _colorBg(article.category, size: 100))
                      : _colorBg(article.category, size: 100),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(spacing: 4, runSpacing: 4, children: [
                          if (article.isBurkina)
                            _badge("🇧🇫", Colors.deepOrange, small: true),
                          _badge(article.category, _catColor(article.category),
                              small: true),
                        ]),
                        const SizedBox(height: 6),
                        Text(article.title,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                height: 1.3),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        if (article.description.isNotEmpty)
                          Text(article.description,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                  height: 1.3),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Row(children: [
                          Expanded(
                            child: Text(
                              '${article.source} • ${timeago.format(article.publishedAt, locale: 'fr')}',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey[500]),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: Colors.deepOrange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10)),
                            child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("Lire",
                                      style: TextStyle(
                                          color: Colors.deepOrange,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                  SizedBox(width: 3),
                                  Icon(Icons.open_in_new,
                                      color: Colors.deepOrange, size: 11),
                                ]),
                          ),
                        ]),
                      ]),
                ),
              ),
            ]),
      ),
    );
  }

  // ── Skeleton ──────────────────────────────────────────────
  Widget _buildSkeletonLoader() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      itemBuilder: (_, i) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        height: i == 0 ? 220 : 100,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey[200]),
        child: const Center(
            child: CircularProgressIndicator(
                color: Colors.deepOrange, strokeWidth: 2)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.newspaper_outlined,
                size: 70, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text("Aucune actualité disponible",
                style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Text("Vérifie ta connexion internet",
                style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadNews,
              icon: const Icon(Icons.refresh),
              label: const Text("Actualiser"),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
            ),
          ]),
    );
  }

  // ── Helpers visuels ───────────────────────────────────────
  Widget _badge(String text, Color color, {bool small = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 5 : 8, vertical: small ? 2 : 3),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(text,
          style: TextStyle(
              color: Colors.white,
              fontSize: small ? 9 : 10,
              fontWeight: FontWeight.bold)),
    );
  }

  Widget _colorBg(String category, {double size = 220}) {
    return Container(
      width: size, height: size,
      color: _catColor(category).withOpacity(0.12),
      child: Center(
        child: Icon(_catIcon(category),
            size: size * 0.35,
            color: _catColor(category).withOpacity(0.4)),
      ),
    );
  }

  Color _catColor(String cat) {
    if (cat.contains('Burkina')) return Colors.green;
    if (cat.contains('Football')) return Colors.blue[700]!;
    if (cat.contains('Basketball')) return Colors.orange;
    if (cat.contains('Athlétisme')) return Colors.red;
    if (cat.contains('Tennis')) return Colors.yellow[800]!;
    if (cat.contains('Cyclisme')) return Colors.purple;
    if (cat.contains('Rugby')) return Colors.brown;
    return Colors.deepOrange;
  }

  IconData _catIcon(String cat) {
    if (cat.contains('Football')) return Icons.sports_soccer;
    if (cat.contains('Basketball')) return Icons.sports_basketball;
    if (cat.contains('Athlétisme')) return Icons.directions_run;
    if (cat.contains('Tennis')) return Icons.sports_tennis;
    if (cat.contains('Cyclisme')) return Icons.directions_bike;
    if (cat.contains('Rugby')) return Icons.sports_rugby;
    return Icons.sports;
  }
}
