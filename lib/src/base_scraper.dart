import 'scraped_product_entity.dart';

/// Abstract base class for all web scrapers.
/// Implement this to add support for a new e-commerce site.
abstract class BaseScraper {
  /// The domain this scraper handles (e.g., 'amazon.com', 'aliexpress.com')
  String get domain;

  /// Display name for this platform
  String get platformName;

  /// Check if this scraper can handle the given URL
  bool canHandle(String url);

  /// Get US-specific URL with location parameters (override if needed)
  String getUsUrl(String originalUrl) => originalUrl;

  /// Generate the JavaScript injection script for this platform
  String getScrapingScript();

  /// Parse the extracted product data from JavaScript JSON
  ScrapedProductEntity parseProductData(String productDataJson);

  /// Platform-specific container selectors (for script building)
  List<String> get containerSelectors;

  /// Platform-specific title selectors
  List<String> get titleSelectors;

  /// Platform-specific price selectors
  List<String> get priceSelectors;

  /// Platform-specific image selectors
  List<String> get imageSelectors;

  /// Platform-specific add-to-cart button patterns (text/class/id)
  List<String> get addToCartPatterns;
}
