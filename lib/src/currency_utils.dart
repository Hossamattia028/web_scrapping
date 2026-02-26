/// Helpers for detecting currency from price strings and converting to a target currency.
/// Use with [CurrencyConfig] when parsing product data so [ScrapedProductEntity.usdPrice]
/// and [ScrapedProductEntity.iqdPrice] (or your target) are set.
class CurrencyUtils {
  CurrencyUtils._();

  /// Detects currency code from a price string (e.g. "\$19.99" -> USD, "50 AED" -> AED).
  static String getCurrencyCode(String priceString) {
    if (priceString.isEmpty) return 'USD';
    final upper = priceString.toUpperCase();
    if (upper.contains('AED') ||
        upper.contains('E£') ||
        upper.contains('U.A.E') ||
        upper.contains('UNITED ARAB EMIRATES')) {
      return 'AED';
    }
    if (upper.contains('USD') ||
        upper.contains('US\$') ||
        priceString.contains('\$') ||
        upper.contains('US DOLLAR') ||
        upper.contains('DOLLAR')) {
      return 'USD';
    }
    if (upper.contains('EUR') || upper.contains('€')) return 'EUR';
    if (upper.contains('GBP') || upper.contains('£')) return 'GBP';
    return 'USD';
  }

  /// Extracts numeric value from a price string (e.g. "\$1,234.56" -> 1234.56).
  static double extractNumericPrice(String priceString) {
    if (priceString.isEmpty) return 0.0;
    final cleaned = priceString
        .replaceAll(RegExp(r'[^\d.,]'), '')
        .replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0.0;
  }
}

/// Configuration for converting scraped prices to a target currency.
/// Pass to [WebScrapingService.parseProductData] to fill [ScrapedProductEntity.iqdPrice]
/// (or use [targetCurrency] for display; the entity still uses [iqdPrice] for the numeric value).
class CurrencyConfig {
  /// Target currency code (e.g. 'IQD'). Used for display; conversion uses [exchangeRates].
  final String targetCurrency;

  /// Exchange rates from source currency to target. E.g. { 'USD': 1500.0, 'AED': 408.0 }
  /// means 1 USD = 1500 target units, 1 AED = 408 target units.
  final Map<String, double> exchangeRates;

  const CurrencyConfig({
    this.targetCurrency = 'IQD',
    this.exchangeRates = const {'USD': 1500.0, 'AED': 408.0},
  });

  /// Converts [amount] in [sourceCurrency] to target currency.
  double convertToTarget(double amount, String sourceCurrency) {
    final rate = exchangeRates[sourceCurrency] ?? 1.0;
    return amount * rate;
  }
}
