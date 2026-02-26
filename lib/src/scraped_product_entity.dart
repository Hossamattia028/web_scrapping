/// Canonical product entity returned by the web scraping service.
/// All site-specific scrapers must parse their JSON into this shape.
class ScrapedProductEntity {
  final String title;
  final String description;
  final String price;
  final List<String> images;
  final Map<String, dynamic> options;
  final String url;
  final String partnerName;
  final String partnerId;
  final DateTime scrapedAt;
  final double? usdPrice;
  final double? iqdPrice;
  final String? note;

  ScrapedProductEntity({
    required this.title,
    required this.description,
    required this.price,
    required this.images,
    required this.options,
    required this.url,
    this.partnerName = '',
    this.partnerId = '',
    DateTime? scrapedAt,
    this.usdPrice,
    this.iqdPrice,
    this.note,
  }) : scrapedAt = scrapedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'price': price,
      'images': images,
      'options': options,
      'url': url,
      'partner_name': partnerName,
      'partner_id': partnerId,
      'scraped_at': scrapedAt.toIso8601String(),
      'usd_price': usdPrice,
      'iqd_price': iqdPrice,
      'note': note,
    };
  }

  @override
  String toString() {
    return 'ScrapedProductEntity(title: $title, price: $price, url: $url, partner: $partnerName)';
  }
}
