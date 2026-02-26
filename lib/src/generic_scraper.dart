import 'base_scraper.dart';
import 'scraped_product_entity.dart';
import 'web_scraping_service.dart';

/// Generic scraper for any URL. Uses the enhanced script and generic parser.
/// Register this as the fallback when no site-specific scraper matches.
class GenericScraper extends BaseScraper {
  final WebScrapingService _service = WebScrapingService();

  @override
  String get domain => '*';

  @override
  String get platformName => 'Generic';

  @override
  bool canHandle(String url) => true;

  @override
  String getScrapingScript() => _service.getEnhancedScrapingScript();

  @override
  ScrapedProductEntity parseProductData(String productDataJson) =>
      _service.parseProductData(productDataJson);

  @override
  List<String> get containerSelectors => [
        '[data-component-type="s-search-result"]',
        '.s-card-container',
        '.product-card',
        '.product-item',
        '.item-container',
      ];

  @override
  List<String> get titleSelectors => [
        'h1#productTitle',
        'h2.a-size-base-plus span',
        'h1[data-testid="product-title"]',
        '.product-title h1',
        'h1',
        '.item-title',
      ];

  @override
  List<String> get priceSelectors => [
        '.a-price .a-offscreen',
        '.a-price-whole',
        '[data-testid="price"]',
        '.price',
        '.product-price',
        '.current-price',
      ];

  @override
  List<String> get imageSelectors => [
        '#landingImage',
        'img.s-image',
        '.product-gallery img',
        '.product-image img',
        'img[src*="http"]',
      ];

  @override
  List<String> get addToCartPatterns => [
        'add to cart',
        'add-to-cart',
        'add to bag',
        'buy now',
        'add to basket',
        'checkout',
      ];
}
