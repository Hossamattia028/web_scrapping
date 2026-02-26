import 'dart:convert';
import 'currency_utils.dart';
import 'scraped_product_entity.dart';

/// Core service: builds scraping JavaScript and parses product JSON.
/// Use [getEnhancedScrapingScript] to get the script to inject; use
/// [parseProductData] to parse the JSON received from the page (e.g. via FlutterChannel).
class WebScrapingService {
  /// Parse product data from the JSON string sent by the injected script.
  /// If [currencyConfig] is provided, [ScrapedProductEntity.usdPrice] and
  /// [ScrapedProductEntity.iqdPrice] (or target price) are set using
  /// [CurrencyUtils.getCurrencyCode] and [CurrencyUtils.convert].
  /// Throws [FormatException] if title is missing or JSON is invalid.
  ScrapedProductEntity parseProductData(
    String productDataJson, {
    CurrencyConfig? currencyConfig,
  }) {
    final data = json.decode(productDataJson) as Map<String, dynamic>;
    final title = data['title']?.toString().trim() ?? '';
    if (title.isEmpty) {
      throw const FormatException('Product title is required');
    }
    final priceStr = data['price']?.toString().trim() ?? '';
    double? usdPrice;
    double? targetPrice;
    if (currencyConfig != null && priceStr.isNotEmpty) {
      final code = CurrencyUtils.getCurrencyCode(priceStr);
      final numeric = CurrencyUtils.extractNumericPrice(priceStr);
      if (code == 'USD') {
        usdPrice = numeric;
        targetPrice = currencyConfig.convertToTarget(numeric, 'USD');
      } else if (code == 'AED') {
        usdPrice = numeric;
        targetPrice = currencyConfig.convertToTarget(numeric, 'AED');
      } else {
        targetPrice = numeric;
      }
    }
    return ScrapedProductEntity(
      title: title,
      description: data['description']?.toString().trim() ?? '',
      price: priceStr,
      images: _cleanImageUrls(List<String>.from(data['images'] ?? [])),
      options: Map<String, dynamic>.from(data['options'] ?? {}),
      url: data['url']?.toString() ?? '',
      scrapedAt: DateTime.now(),
      usdPrice: usdPrice,
      iqdPrice: targetPrice,
    );
  }

  List<String> _cleanImageUrls(List<String> urls) {
    return urls
        .where((url) => url.isNotEmpty && Uri.tryParse(url) != null)
        .where((url) => !url.contains('data:image'))
        .take(5)
        .toList();
  }

  /// Returns the standard JavaScript to inject into the page.
  /// The script listens for "Add to Cart" clicks, extracts product info
  /// (title, price, images, options, url), and sends one JSON object via
  /// window.FlutterChannel.postMessage(JSON.stringify(product)).
  /// Host must expose FlutterChannel before injecting.
  String getEnhancedScrapingScript() {
    return _enhancedScrapingScript;
  }
}

// Standard payload contract: { title, description, price, images, options, url }
// Host must provide: window.FlutterChannel.postMessage
const _enhancedScrapingScript = r'''
(function() {
  try {
    function extractProductInfo() {
      try {
        var product = {
          title: '', description: '', price: '', images: [], options: {}, url: window.location.href
        };
        var titleSelectors = ['h1#productTitle', 'h2.a-size-base-plus span', 'h1[data-testid="product-title"]', 'h1[data-pl="product-title"]', '.product-title h1', '.product-name h1', 'h1.title', 'h1', '.item-title', '.listing-title'];
        var descSelectors = ['[data-testid="product-description"]', '.product-description', '.product-details', '.description', '.product-summary', '.product-info', '.item-description', '.product-overview', '.product-features'];
        var priceSelectors = ['.a-price .a-offscreen', '.a-price-whole', '[data-testid="price"]', '.price', '.product-price', '.current-price', '.price-current', '[class*="price"]'];
        var imageSelectors = ['#landingImage', 'img.s-image', '.product-gallery img', '.product-image img', '.main-image img', 'img[src*="http"]'];
        for (var i = 0; i < titleSelectors.length; i++) {
          var el = document.querySelector(titleSelectors[i]);
          if (el && el.textContent && el.textContent.trim()) { product.title = el.textContent.trim(); break; }
        }
        for (var i = 0; i < descSelectors.length; i++) {
          var el = document.querySelector(descSelectors[i]);
          if (el && el.textContent && el.textContent.trim()) {
            product.description = el.textContent.trim().substring(0, 500);
            break;
          }
        }
        for (var i = 0; i < priceSelectors.length; i++) {
          var el = document.querySelector(priceSelectors[i]);
          if (el && el.textContent && el.textContent.trim() && el.textContent.trim().match(/[\d,]+\.?\d*/)) {
            product.price = el.textContent.trim(); break;
          }
        }
        var imgs = [];
        for (var i = 0; i < imageSelectors.length; i++) {
          document.querySelectorAll(imageSelectors[i]).forEach(function(img) {
            if (img.src && img.src.indexOf('data:image') === -1 && img.naturalWidth > 50) imgs.push(img.src);
          });
        }
        product.images = imgs.slice(0, 5);
        return product;
      } catch (e) {
        return { title: '', description: '', price: '', images: [], options: {}, url: window.location.href };
      }
    }
    function findContainer(el, level) {
      if (!el || level > 12) return document;
      var selectors = ['[data-component-type="s-search-result"]', '.s-card-container', '.product-card', '.product-item', '.item-container'];
      for (var i = 0; i < selectors.length; i++) {
        if (el.matches && el.matches(selectors[i])) {
          if (el.querySelector('h1, h2, .title') || el.querySelector('.price, [class*="price"]')) return el;
        }
      }
      return findContainer(el.parentElement, level + 1);
    }
    function extractFromContainer(container) {
      var p = { title: '', description: '', price: '', images: [], options: {}, url: window.location.href };
      var ts = ['h2 span', 'h1', '.title', '.product-title'];
      var ps = ['.a-price .a-offscreen', '.a-price', '.price', '[class*="price"]'];
      for (var i = 0; i < ts.length; i++) {
        var el = container.querySelector(ts[i]);
        if (el && el.textContent && el.textContent.trim()) { p.title = el.textContent.trim(); break; }
      }
      for (var i = 0; i < ps.length; i++) {
        var el = container.querySelector(ps[i]);
        if (el && el.textContent && el.textContent.trim() && el.textContent.trim().match(/[\d,]+\.?\d*/)) {
          p.price = el.textContent.trim(); break;
        }
      }
      container.querySelectorAll('img[src*="http"]').forEach(function(img) {
        if (img.src && img.src.indexOf('data:image') === -1) p.images.push(img.src);
      });
      p.images = p.images.slice(0, 5);
      return p;
    }
    function isAddToCart(el, depth) {
      if (!el || depth > 4) return false;
      var t = (el.textContent || '').toLowerCase();
      var c = (el.className || '').toLowerCase();
      var id = (el.id || '').toLowerCase();
      var patterns = ['add to cart', 'add-to-cart', 'add to bag', 'buy now', 'add to basket', 'checkout', 'addtocart', 'cart', 'bag'];
      for (var i = 0; i < patterns.length; i++) {
        if (t.indexOf(patterns[i]) >= 0 || c.indexOf(patterns[i]) >= 0 || id.indexOf(patterns[i]) >= 0) return true;
      }
      return isAddToCart(el.parentElement, depth + 1);
    }
    document.addEventListener('click', function(ev) {
      try {
        if (isAddToCart(ev.target, 0)) {
          setTimeout(function() {
            var container = findContainer(ev.target, 0);
            var info = container !== document ? extractFromContainer(container) : extractProductInfo();
            if ((info.title || info.price) && window.FlutterChannel) {
              window.FlutterChannel.postMessage(JSON.stringify(info));
            }
          }, 800);
        } else if (document.querySelector('h1') && document.querySelector('.price, [class*="price"]')) {
          var btn = ev.target;
          while (btn && btn !== document.body) {
            if (btn.tagName === 'BUTTON' || btn.tagName === 'INPUT' || (btn.tagName === 'A' && (btn.className || '').indexOf('btn') >= 0)) {
              setTimeout(function() {
                var info = extractProductInfo();
                if (info.title && info.price && window.FlutterChannel) {
                  window.FlutterChannel.postMessage(JSON.stringify(info));
                }
              }, 800);
              break;
            }
            btn = btn.parentElement;
          }
        }
      } catch (err) {}
    }, true);
  } catch (e) {}
})();
''';
