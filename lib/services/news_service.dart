import 'dart:convert';
import 'package:http/http.dart' as http;

// ── Modèle article ────────────────────────────────────────
class NewsArticle {
  final String title;
  final String description;
  final String? imageUrl;
  final String source;
  final String url;
  final DateTime publishedAt;
  final String category;
  final bool isBurkina;

  NewsArticle({
    required this.title,
    required this.description,
    this.imageUrl,
    required this.source,
    required this.url,
    required this.publishedAt,
    required this.category,
    required this.isBurkina,
  });

  factory NewsArticle.fromGoogle(Map<String, dynamic> item,
      {required String category, required bool isBurkina}) {
    String? imageUrl;
    final pagemap = item['pagemap'] as Map?;
    if (pagemap != null) {
      final cseThumb = pagemap['cse_thumbnail'] as List?;
      final cseImage = pagemap['cse_image'] as List?;
      if (cseThumb != null && cseThumb.isNotEmpty) {
        imageUrl = cseThumb[0]['src'];
      } else if (cseImage != null && cseImage.isNotEmpty) {
        imageUrl = cseImage[0]['src'];
      }
    }

    DateTime publishedAt = DateTime.now();
    if (pagemap != null) {
      final metatags = pagemap['metatags'] as List?;
      if (metatags != null && metatags.isNotEmpty) {
        final meta = metatags[0] as Map;
        final dateStr = meta['article:published_time'] ??
            meta['og:updated_time'] ??
            meta['datePublished'];
        if (dateStr != null) {
          publishedAt = DateTime.tryParse(dateStr) ?? DateTime.now();
        }
      }
    }

    final displayLink = item['displayLink']?.toString() ?? '';
    final source = displayLink.replaceAll('www.', '').split('/').first;

    return NewsArticle(
      title: item['title'] ?? 'Sans titre',
      description: item['snippet'] ?? '',
      imageUrl: imageUrl,
      source: source,
      url: item['link'] ?? '',
      publishedAt: publishedAt,
      category: category,
      isBurkina: isBurkina,
    );
  }
}

// ── Interface Provider ─────────────────────────
abstract class NewsProvider {
  Future<List<NewsArticle>> fetchNews({
    required String query,
    required String category,
    required bool isBurkina,
  });
}

// ── GOOGLE API ─────────────────────────
class GoogleNewsProvider implements NewsProvider {
  final String apiKey;
  final String cseId;

  GoogleNewsProvider({
    required this.apiKey,
    required this.cseId,
  });

  @override
  Future<List<NewsArticle>> fetchNews({
    required String query,
    required String category,
    required bool isBurkina,
  }) async {
    final url = Uri.parse(
      'https://www.googleapis.com/customsearch/v1?'
          'key=$apiKey&cx=$cseId&q=${Uri.encodeComponent(query)}&num=10&sort=date',
    );

    final response = await http.get(url);

    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final items = data['items'] as List? ?? [];

    return items.map((item) {
      return NewsArticle.fromGoogle(
        item,
        category: category,
        isBurkina: isBurkina,
      );
    }).toList();
  }
}

// ── GNEWS API ─────────────────────────
class GNewsProvider implements NewsProvider {
  final String apiKey;

  GNewsProvider(this.apiKey);

  @override
  Future<List<NewsArticle>> fetchNews({
    required String query,
    required String category,
    required bool isBurkina,
  }) async {
    final url = Uri.parse(
      'https://gnews.io/api/v4/search?'
          'q=${Uri.encodeComponent(query)}&lang=fr&max=10&token=$apiKey',
    );

    final response = await http.get(url);

    if (response.statusCode != 200) return [];

    final data = json.decode(response.body);
    final articles = data['articles'] as List? ?? [];

    return articles.map((item) {
      return NewsArticle(
        title: item['title'] ?? '',
        description: item['description'] ?? '',
        imageUrl: item['image'],
        source: item['source']?['name'] ?? '',
        url: item['url'] ?? '',
        publishedAt:
        DateTime.tryParse(item['publishedAt'] ?? '') ?? DateTime.now(),
        category: category,
        isBurkina: isBurkina,
      );
    }).toList();
  }
}

// ── SERVICE PRINCIPAL ─────────────────────────
class NewsService {

  // 🔑🔑🔑 METS TES CLÉS API ICI 🔑🔑🔑
  static final List<NewsProvider> providers = [

    // 👉 GOOGLE API
    GoogleNewsProvider(
      apiKey: 'METS_TA_CLE_GOOGLE_ICI', // 🔴 REMPLACE ICI
      cseId: 'METS_TON_CSE_ID_ICI',     // 🔴 REMPLACE ICI
    ),

    // 👉 GNEWS API
    GNewsProvider(
      'METS_TA_CLE_GNEWS_ICI', // 🔴 REMPLACE ICI
    ),

  ];

  // ── Catégories ─────────────────────────
  static const List<String> categories = [
    'Tous 🌍',
    'Burkina 🇧🇫',
    'Football ⚽',
    'Basketball 🏀',
    'Athlétisme 🏃',
    'Tennis 🎾',
    'Cyclisme 🚴',
    'Rugby 🏉',
  ];

  // ── Fusion multi API ──────────────────
  static Future<List<NewsArticle>> _fetchFromAllProviders(
      String query, String category, bool isBurkina) async {

    final results = await Future.wait(
      providers.map((p) => p.fetchNews(
        query: query,
        category: category,
        isBurkina: isBurkina,
      )),
    );

    final all = results.expand((x) => x).toList();

    final seen = <String>{};
    final deduped = all.where((a) => seen.add(a.url)).toList();

    deduped.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    return deduped;
  }

  // ── Burkina ─────────────────────────
  static Future<List<NewsArticle>> getBurkinaNews() async {
    return _fetchFromAllProviders(
      'actualité sport Burkina Faso',
      'Burkina 🇧🇫',
      true,
    );
  }

  // ── Monde ─────────────────────────
  static Future<List<NewsArticle>> getWorldSportNews() async {
    return _fetchFromAllProviders(
      'actualité sport monde',
      'Tous 🌍',
      false,
    );
  }

  // ── Par sport ─────────────────────────
  static Future<List<NewsArticle>> getSportNews(String sport) async {
    final queries = {
      'Football ⚽': 'actualité football',
      'Basketball 🏀': 'actualité NBA basketball',
      'Athlétisme 🏃': 'actualité athlétisme',
      'Tennis 🎾': 'actualité tennis',
      'Cyclisme 🚴': 'actualité cyclisme',
      'Rugby 🏉': 'actualité rugby',
    };

    final query = queries[sport] ?? sport;

    return _fetchFromAllProviders(
      query,
      sport,
      false,
    );
  }

  // ── Charger tout ──────────────────────
  static Future<List<NewsArticle>> loadAll() async {
    final results = await Future.wait([
      getBurkinaNews(),
      getWorldSportNews(),
    ]);

    final all = [...results[0], ...results[1]];
    final seen = <String>{};
    return all.where((a) => seen.add(a.url)).toList();
  }

  // ── Par catégorie ─────────────────────
  static Future<List<NewsArticle>> loadByCategory(
      String category) async {
    if (category == 'Tous 🌍') return loadAll();
    if (category == 'Burkina 🇧🇫') return getBurkinaNews();
    return getSportNews(category);
  }
}