import 'base_scraper.dart';
import 'generic_scraper.dart';

/// Picks the right scraper for a URL. Add your site-specific scrapers here.
class ScraperFactory {
  static final List<BaseScraper> _scrapers = [
    GenericScraper(), // Fallback for any URL
  ];

  /// Get the scraper for this URL. Never null (falls back to GenericScraper).
  static BaseScraper getScraperForUrl(String url) {
    for (final scraper in _scrapers) {
      if (scraper.canHandle(url)) return scraper;
    }
    return GenericScraper();
  }

  /// Register a new scraper (e.g. for Amazon, Nike). Prepend to check before generic.
  static void registerScraper(BaseScraper scraper) {
    _scrapers.insert(0, scraper);
  }

  static List<BaseScraper> getAllScrapers() =>
      List.unmodifiable(_scrapers);

  static List<String> getSupportedDomains() =>
      _scrapers.map((s) => s.domain).toList();
}
