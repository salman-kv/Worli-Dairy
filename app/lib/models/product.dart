/// A thing we sell, e.g. "Cow Milk" 500 ml at Rs 60.
class Product {
  final String id;
  final String name;
  final String unit; // "500 ml", "200 g"
  final int price; // whole rupees
  final String category; // milk, curd, paneer, ghee, butter
  final bool active;
  final String description;
  final List<String> tags; // "Single Origin", "Non Pasteurised"
  final String nutrition; // one "Name: value" per line
  final String deliveryInfo;
  final List<String> images; // asset paths; empty = the default photo

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.price,
    required this.category,
    this.active = true,
    this.description = '',
    this.tags = const [],
    this.nutrition = '',
    this.deliveryInfo = '',
    this.images = const [],
  });

  String get title => '$name $unit';

  /// The nutrition text as (name, value) rows.
  List<(String, String)> get nutritionRows {
    final rows = <(String, String)>[];
    for (final line in nutrition.split('\n')) {
      final at = line.indexOf(':');
      if (line.trim().isEmpty) continue;
      rows.add(at < 0 ? (line.trim(), '') : (line.substring(0, at).trim(), line.substring(at + 1).trim()));
    }
    return rows;
  }

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
        id: id,
        name: m['name'] ?? '',
        unit: m['unit'] ?? '',
        price: (m['price'] ?? 0) as int,
        category: m['category'] ?? 'milk',
        active: m['active'] ?? true,
        description: m['description'] ?? '',
        tags: [for (final t in (m['tags'] ?? const []) as List) t.toString()],
        nutrition: m['nutrition'] ?? '',
        deliveryInfo: m['deliveryInfo'] ?? '',
        images: [for (final i in (m['images'] ?? const []) as List) i.toString()],
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'unit': unit,
        'price': price,
        'category': category,
        'active': active,
        'description': description,
        'tags': tags,
        'nutrition': nutrition,
        'deliveryInfo': deliveryInfo,
        'images': images,
      };

  Product copyWith({
    String? name,
    String? unit,
    int? price,
    String? category,
    bool? active,
    String? description,
    List<String>? tags,
    String? nutrition,
    String? deliveryInfo,
    List<String>? images,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        unit: unit ?? this.unit,
        price: price ?? this.price,
        category: category ?? this.category,
        active: active ?? this.active,
        description: description ?? this.description,
        tags: tags ?? this.tags,
        nutrition: nutrition ?? this.nutrition,
        deliveryInfo: deliveryInfo ?? this.deliveryInfo,
        images: images ?? this.images,
      );
}
