class MenuItem {
  final String id;
  final String name;
  final double price;
  final bool isVeg;
  final String category; // e.g. "Bestsellers", "Biryani & Bowls", "Starters", "Beverages"
  final String description;
  final double rating;
  final int ratingCount;
  final bool isBestseller;
  final String imageUrl;

  const MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.isVeg,
    this.category = 'Main Course',
    this.description = '',
    this.rating = 4.4,
    this.ratingCount = 85,
    this.isBestseller = false,
    this.imageUrl = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'isVeg': isVeg,
        'category': category,
        'description': description,
        'rating': rating,
        'ratingCount': ratingCount,
        'isBestseller': isBestseller,
        'imageUrl': imageUrl,
      };

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
        id: json['id'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        isVeg: json['isVeg'] as bool? ?? true,
        category: (json['category'] as String?) ?? 'Main Course',
        description: (json['description'] as String?) ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 4.4,
        ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 50,
        isBestseller: json['isBestseller'] as bool? ?? false,
        imageUrl: (json['imageUrl'] as String?) ?? '',
      );
}

class Review {
  final String studentName;
  final double rating;
  final String comment;
  final String timeAgo;

  const Review({
    required this.studentName,
    required this.rating,
    required this.comment,
    required this.timeAgo,
  });
}

class Restaurant {
  final String id;
  final String name;
  final String cuisines; // e.g. "North Indian, Mughlai, Biryani"
  final String area; // e.g. "Civil Lines, South Extension"
  final double distanceKm;
  final int deliveryTimeMinutes;
  final double rating;
  final int ratingCount;
  final double avgCostForTwo;
  final double deliveryFee;
  final bool hasOffer;
  final String offerText; // e.g. "50% OFF up to ₹100", "FREE DELIVERY"
  final bool isPureVeg;
  final List<MenuItem> menu;
  final List<Review> reviews;
  final String imageUrl;
  bool isFavorite;

  Restaurant({
    required this.id,
    required this.name,
    required this.cuisines,
    required this.area,
    required this.distanceKm,
    required this.deliveryTimeMinutes,
    required this.rating,
    required this.ratingCount,
    required this.avgCostForTwo,
    this.deliveryFee = 25.0,
    this.hasOffer = false,
    this.offerText = '',
    this.isPureVeg = false,
    this.imageUrl = '',
    required this.menu,
    required this.reviews,
    this.isFavorite = false,
  });
}

