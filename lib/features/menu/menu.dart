class Variant {
  final String id;
  final String name;
  final int extraPrice;

  const Variant({required this.id, required this.name, this.extraPrice = 0});

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
    id: j['id'] as String,
    name: j['name'] as String,
    extraPrice: ((j['extra_price'] as num?) ?? 0).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'extra_price': extraPrice,
  };
}

class Menu {
  final String id;
  final String category;
  final String name;
  final int price;
  final bool available;
  final List<Variant> variants;

  const Menu({
    required this.id,
    required this.category,
    required this.name,
    required this.price,
    this.available = true,
    this.variants = const [],
  });

  /// Bentuk yang sama dipakai untuk jawaban server dan cache lokal.
  factory Menu.fromJson(Map<String, dynamic> j) {
    final raw = (j['menu_variants'] as List?) ?? const [];
    return Menu(
      id: j['id'] as String,
      category: j['category'] as String,
      name: j['name'] as String,
      price: (j['price'] as num).toInt(),
      available: (j['available'] as bool?) ?? true,
      variants: raw
          .map((v) => Variant.fromJson(v as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'name': name,
    'price': price,
    'available': available,
    'menu_variants': variants.map((v) => v.toJson()).toList(),
  };
}
