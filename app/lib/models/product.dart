/// A thing we sell, e.g. "Cow Milk" 500 ml at Rs 60.
class Product {
  final String id;
  final String name;
  final String unit; // "500 ml", "200 g"
  final int price; // whole rupees
  final String category; // milk, curd, paneer, ghee, butter
  final bool active;

  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.price,
    required this.category,
    this.active = true,
  });

  String get title => '$name $unit';

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
        id: id,
        name: m['name'] ?? '',
        unit: m['unit'] ?? '',
        price: (m['price'] ?? 0) as int,
        category: m['category'] ?? 'milk',
        active: m['active'] ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'unit': unit,
        'price': price,
        'category': category,
        'active': active,
      };

  Product copyWith({String? name, String? unit, int? price, String? category, bool? active}) =>
      Product(
        id: id,
        name: name ?? this.name,
        unit: unit ?? this.unit,
        price: price ?? this.price,
        category: category ?? this.category,
        active: active ?? this.active,
      );
}
