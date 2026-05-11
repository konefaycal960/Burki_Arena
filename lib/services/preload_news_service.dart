import '../models/sport_news.dart';
import '../database/supabase_helper.dart';

class PreloadNewsService {
  static List<SportNews> getPreloadedNews() {
    final now = DateTime.now();

    return [
      SportNews(
        title: "Les Étalons battent le Ghana 2-1 !",
        content: "Une victoire historique pour le Burkina Faso lors des éliminatoires de la CAN 2025.",
        source: "Facebook",
        category: "Football",
        publishedAt: now.subtract(const Duration(hours: 2)),
        likes: 1247,
        comments: 89,
      ),
      SportNews(
        title: "Nouveau record au Marathon de Ouaga",
        content: "Issouf Ouédraogo pulvérise le record du marathon international de Ouagadougou.",
        source: "Google News",
        category: "Athlétisme",
        publishedAt: now.subtract(const Duration(hours: 5)),
        likes: 892,
        comments: 43,
      ),
      SportNews(
        title: "USFA champion du Burkina !",
        content: "L'USFA de Ouagadougou remporte le championnat national de basketball.",
        source: "TikTok",
        category: "Basketball",
        publishedAt: now.subtract(const Duration(hours: 8)),
        likes: 2341,
        comments: 156,
      ),
    ];
  }

  static Future<void> preloadNewsIfNeeded(SupabaseHelper supabaseHelper) async {
    try {
      final existingNews = await supabaseHelper.getAllNews();
      if (existingNews.isEmpty) {
        print("📰 Chargement des actualités sportives...");
        final newsList = getPreloadedNews();
        for (var news in newsList) {
          await supabaseHelper.insertNews(news);
        }
        print("✅ ${newsList.length} actualités chargées !");
      }
    } catch (e) {
      print("❌ Erreur lors du chargement des actualités: $e");
    }
  }
}