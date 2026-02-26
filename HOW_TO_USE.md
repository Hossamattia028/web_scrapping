# How to Use This Service

This package is a **standard scraping service** that works on **all sites**: it builds JavaScript to extract product data (title, price, images, description, options) from any e-commerce page and parses the result into a single entity. Use it inside a WebView (Flutter, Electron, etc.) by injecting the script and listening for messages.

---

## 1. Add the package

In your app’s `pubspec.yaml`:

```yaml
dependencies:
  web_scraping_service:
    path: ../web_scraping_service   # or your path / git URL
```

Then:

```dart
import 'package:web_scraping_service/web_scraping_service.dart';
```

---

## 2. Use inside your app (WebView flow)

### Step 1: Get the scraper for the current URL

```dart
final scraper = ScraperFactory.getScraperForUrl(currentUrl);
// Always returns a scraper; GenericScraper is used for any URL
```

### Step 2: Expose a JavaScript channel before injecting

The script sends data via **`window.FlutterChannel.postMessage(JSON.stringify(product))`**.

**Flutter example:**

```dart
controller.addJavaScriptChannel(
  'FlutterChannel',
  onMessageReceived: (JavaScriptMessage message) {
    final product = scraper.parseProductData(message.message);
    // Add to cart, show dialog, etc.
  },
);
```

Ensure the channel is added before or when you inject the script (e.g. on first load or before `runJavaScript`).

### Step 3: Inject the scraping script after the page loads

```dart
// e.g. in WebView onPageFinished or similar
final script = scraper.getScrapingScript();
controller.runJavaScript(script);
```

### Step 4: Parse incoming messages and use the entity

When the user clicks “Add to Cart” (or similar) on the page, the script extracts product info and posts one JSON object. In your channel callback:

```dart
final product = scraper.parseProductData(message.message);
// product is ScrapedProductEntity: title, description, price, images, options, url
// Optionally use product.usdPrice, product.iqdPrice if you passed CurrencyConfig (see below)
```

---

## 3. Currency and country

### 3.1 Detecting and converting currency

The package can **detect currency** from the price string and **convert to a target currency** (e.g. IQD) when parsing.

- **CurrencyUtils**
  - `CurrencyUtils.getCurrencyCode(priceString)` → `'USD'`, `'AED'`, `'EUR'`, `'GBP'`, or default `'USD'`.
  - `CurrencyUtils.extractNumericPrice(priceString)` → numeric value (e.g. `19.99` from `"$19.99"`).

- **CurrencyConfig**
  - Holds **target currency** and **exchange rates** (e.g. USD → IQD, AED → IQD).
  - Pass it when parsing so the entity gets `usdPrice` and `iqdPrice` (target price) filled.

**Example: parse with conversion**

```dart
final service = WebScrapingService();
const config = CurrencyConfig(
  targetCurrency: 'IQD',
  exchangeRates: {'USD': 1500.0, 'AED': 408.0},  // from your backend or settings
);
final product = service.parseProductData(
  message.message,
  currencyConfig: config,
);
// product.price  = original string e.g. "$19.99"
// product.usdPrice = 19.99 (if USD)
// product.iqdPrice = 19.99 * 1500 (converted to IQD)
```

If you don’t pass `currencyConfig`, `parseProductData` still works; `usdPrice` and `iqdPrice` will be null. You can then do your own conversion using `CurrencyUtils.getCurrencyCode` and `CurrencyUtils.extractNumericPrice`.

### 3.2 Changing currency or country

- **Currency:** Use your own exchange rates when creating `CurrencyConfig` (e.g. from app settings or API). Adjust `exchangeRates` for each source currency (USD, AED, etc.).
- **Country:** The package does not change the site’s country. To show prices for a specific country, use the appropriate partner/site URL (e.g. amazon.ae vs amazon.com) or implement site-specific automation (e.g. set delivery address) in your app and inject it separately from this package.

---

## 4. What the script extracts (DOM methods)

The built-in script tries many selectors so it works across sites:

| Data         | Method |
|-------------|--------|
| **Title**   | Tries in order: `h1#productTitle`, `h2.a-size-base-plus span`, `h1[data-testid="product-title"]`, `h1[data-pl="product-title"]`, `.product-title h1`, `.product-name h1`, `h1.title`, `h1`, `.item-title`, `.listing-title`. |
| **Description** | Tries: `[data-testid="product-description"]`, `.product-description`, `.product-details`, `.description`, `.product-summary`, `.product-info`, etc. (first non-empty, trimmed, max 500 chars). |
| **Price**   | Tries: `.a-price .a-offscreen`, `.a-price-whole`, `[data-testid="price"]`, `.price`, `.product-price`, `.current-price`, `.price-current`, `[class*="price"]`. Keeps only text that looks like a number. |
| **Images**  | Collects from `#landingImage`, `img.s-image`, `.product-gallery img`, `.product-image img`, `.main-image img`, `img[src*="http"]`; skips data URIs and small images; max 5 URLs. |
| **Options**  | From the standard payload if your custom script sends them (e.g. Color, Size). |

For **listing pages**, the script also finds a product container around the clicked “Add to Cart” and extracts title, price, and images from that container.

---

## 5. Standard product payload

The script posts one JSON object with:

| Field         | Type   | Description                |
|---------------|--------|----------------------------|
| `title`       | string | Product title (required)   |
| `description` | string | Optional, can be empty    |
| `price`       | string | As shown (e.g. `"$29.99"`) |
| `images`      | array  | List of image URLs         |
| `options`     | object | e.g. `{ "Color": "Black" }`|
| `url`         | string | Current or product URL     |

---

## 6. Adding a site-specific scraper

For a known site you can register a scraper that runs **before** the generic one:

1. Implement `BaseScraper`: `domain`, `platformName`, `canHandle(url)`, `getScrapingScript()`, `parseProductData(json)`, and the selector getters.
2. Register it:

```dart
ScraperFactory.registerScraper(MyStoreScraper());
```

`ScraperFactory.getScraperForUrl(url)` will use your scraper when `canHandle(url)` is true; otherwise it uses `GenericScraper`.

---

## 7. File reference (package)

| File | Role |
|------|------|
| `lib/src/base_scraper.dart` | Base class for all scrapers |
| `lib/src/generic_scraper.dart` | Fallback scraper for any URL |
| `lib/src/scraper_factory.dart` | Picks scraper by URL; register custom scrapers here |
| `lib/src/web_scraping_service.dart` | Builds script, parses JSON, optional `CurrencyConfig` |
| `lib/src/scraped_product_entity.dart` | Standard product entity (title, price, images, etc.) |
| `lib/src/currency_utils.dart` | `CurrencyUtils`, `CurrencyConfig` for currency detection and conversion |

---

## 8. Quick checklist

- [ ] Add dependency and import `package:web_scraping_service/web_scraping_service.dart`.
- [ ] Get scraper: `ScraperFactory.getScraperForUrl(currentUrl)`.
- [ ] Expose `FlutterChannel` (or equivalent) before injecting script.
- [ ] Inject script after page load: `scraper.getScrapingScript()` then `runJavaScript(script)`.
- [ ] On message: `scraper.parseProductData(message)` or `WebScrapingService().parseProductData(message, currencyConfig: config)`.
- [ ] Optional: use `CurrencyConfig` and exchange rates to get `usdPrice` / `iqdPrice` (or your target currency).
