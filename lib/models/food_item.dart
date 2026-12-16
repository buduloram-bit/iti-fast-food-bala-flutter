
class FoodItem {
  final String id;
  final String name;
  final String description;
  final int price;
  final String image;
  final bool isAvailable;

  const FoodItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    this.isAvailable = true,
  });

  factory FoodItem.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return FoodItem(
      id: id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] as num?)?.toInt() ?? 0,
      image: data['image'] ?? '',
      isAvailable: data['isAvailable'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'image': image,
      'isAvailable': isAvailable,
    };
  }

  FoodItem copyWith({
    String? name,
    String? description,
    int? price,
    String? image,
    bool? isAvailable,
  }) {
    return FoodItem(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      image: image ?? this.image,
      isAvailable: isAvailable ?? this.isAvailable,
    );

  }
}
