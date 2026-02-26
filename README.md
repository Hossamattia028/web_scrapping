# Web Scraping Service

A **reusable Dart package** that builds and injects JavaScript to extract product data (title, price, images, options, URL) from any e-commerce site. Designed for WebView-based apps (Flutter, Electron, etc.): you load the page, inject the script, and receive one standard JSON payload when the user clicks "Add to Cart".

---

## Idea

- **One service, many sites**: The service doesn’t fetch pages; it **builds JavaScript** that runs inside the page and sends back a **standard product object**.
- **Scraper abstraction**: Each site can have a dedicated scraper (selectors + script + parser). A **generic** scraper works for any URL using a broad set of selectors.
- **Standard contract**: The injected script posts one JSON: `{ title, description, price, images, options, url }`. Your app parses it into one entity and stays site-agnostic.

---

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  web_scraping_service:
    path: ../web_scraping_service   # or git: https://github.com/YOUR_USERNAME/web_scraping_service.git
```

Then:

```dart
import 'package:web_scraping_service/web_scraping_service.dart';
```

---

## Usage

### 1. Get the script and inject it

```dart
final factory = ScraperFactory();
final scraper = factory.getScraperForUrl(currentUrl);
final script = scraper.getScrapingScript();
// Inject `script` into your WebView (e.g. after onPageFinished)
// In Flutter: controller.runJavaScript(script);
```

### 2. Expose a channel for the script

The script sends data via **`window.FlutterChannel.postMessage(JSON.stringify(product))`**.  
Your host must expose this before or when injecting:

- **Flutter**: `WebViewController.addJavaScriptChannel('FlutterChannel', onMessageReceived: (msg) { ... })`
- **Electron / other**: Implement a bridge that sets `window.FlutterChannel = { postMessage: (str) => ... }`

### 3. Parse the message

When you receive the JSON string from the channel:

```dart
final product = scraper.parseProductData(message.message);
// product is ScrapedProductEntity: title, price, images, options, url, etc.
```

---

## Standard product payload (from the page)

The script must post a **single JSON object** with at least:

| Field        | Type   | Description                    |
|-------------|--------|--------------------------------|
| `title`     | string | Product title                  |
| `description` | string | Optional, can be empty      |
| `price`     | string | As shown (e.g. `"$29.99"`)   |
| `images`    | array  | List of image URLs            |
| `options`   | object | e.g. `{ "Color": "Black", "Size": "M" }` |
| `url`       | string | Current or product URL        |

---

## Adding a new site (custom scraper)

1. **Implement `BaseScraper`**:
   - `domain`, `platformName`
   - `canHandle(url)` → `true` for your site
   - `getScrapingScript()` → full JS string (use your selectors; you can build it from `titleSelectors`, `priceSelectors`, etc.)
   - `parseProductData(json)` → return a `ScrapedProductEntity`
   - Optionally: `containerSelectors`, `titleSelectors`, `priceSelectors`, `imageSelectors`, `addToCartPatterns` (for template-based script building)

2. **Register it**:
   ```dart
   ScraperFactory.registerScraper(MyStoreScraper());
   ```
   Site-specific scrapers are tried before the generic one.

3. **Optional**: If the site needs extra JS (e.g. hide banners), add something like `getInjectAutomationScript()` and inject it when the URL matches.

---

## Host integration checklist

- [ ] Get script: `scraper.getScrapingScript()` or `WebScrapingService().getEnhancedScrapingScript()`
- [ ] Expose JS channel (e.g. `FlutterChannel`) before injecting
- [ ] On channel message: decode JSON → `scraper.parseProductData(message)` → use entity (e.g. add to cart)
- [ ] On URL change: `ScraperFactory.getScraperForUrl(newUrl)` and re-inject script

---

## License

MIT (or your choice). Use and extend freely.

---

## Related

- A **longer spec and record-friendly article** for this service (script-building idea, standard instructions, how to add sites) lives in the bridge-point app repo: `lib/features/web_scraping/MEDIUM_ARTICLE_WEB_SCRAPING_SERVICE.md`. You can use it as a video script or contributor guide.
# web_scrapping
