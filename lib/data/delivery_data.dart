import '../models/restaurant.dart';

final List<Map<String, String>> deliveryCategories = [
  {'name': 'Biryani', 'icon': '🍚'},
  {'name': 'Pizza', 'icon': '🍕'},
  {'name': 'Burgers', 'icon': '🍔'},
  {'name': 'North Indian', 'icon': '🍛'},
  {'name': 'Rolls', 'icon': '🌯'},
  {'name': 'Chai & Snacks', 'icon': '☕'},
  {'name': 'Chinese', 'icon': '🍜'},
  {'name': 'Desserts', 'icon': '🍰'},
];

final List<String> promoBanners = [
  'FLAT 50% OFF UP TO ₹100 • CODE: WELCOME50',
  'FREE DELIVERY ON ORDERS ABOVE ₹199',
  'STUDENT COMBO FEST: MEALS STARTING @ ₹79',
];

final List<Restaurant> popularRestaurants = [
  Restaurant(
    id: 'r1',
    name: 'Behrouz Biryani',
    cuisines: 'Biryani, North Indian, Kebabs',
    area: 'Civil Lines',
    distanceKm: 2.1,
    deliveryTimeMinutes: 28,
    rating: 4.5,
    ratingCount: 1420,
    avgCostForTwo: 450,
    deliveryFee: 25.0,
    hasOffer: true,
    offerText: '50% OFF up to ₹100',
    imageUrl:
        'https://res.cloudinary.com/axqmifkq/image/upload/v1793530471/bir_r.png',
    menu: const [
      MenuItem(
        id: 'm1_1',
        name: 'Dum Gosht Mutton Biryani',
        price: 360,
        isVeg: false,
        category: 'Bestsellers',
        description:
            'Slow-cooked succulent mutton in aromatic spices and aged basmati rice.',
        rating: 4.7,
        ratingCount: 420,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531398/nonvege.png',
      ),
      MenuItem(
        id: 'm1_2',
        name: 'Subz-e-Biryani (Veg)',
        price: 240,
        isVeg: true,
        category: 'Bestsellers',
        description:
            'Fresh vegetables with golden fried onions and long grain saffron rice.',
        rating: 4.4,
        ratingCount: 310,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531395/veg.png',
      ),
      MenuItem(
        id: 'm1_3',
        name: 'Chicken Seekh Kebab (4pcs)',
        price: 210,
        isVeg: false,
        category: 'Starters',
        description:
            'Mince chicken skewers infused with fresh herbs and roasted over charcoal.',
        rating: 4.6,
        ratingCount: 180,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531397/seekh.png',
      ),
      MenuItem(
        id: 'm1_4',
        name: 'Gulab Jamun (2 pcs)',
        price: 70,
        isVeg: true,
        category: 'Desserts',
        description:
            'Warm melt-in-mouth milk dumplings soaked in cardamom sugar syrup.',
        rating: 4.8,
        ratingCount: 520,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531396/guja.png',
      ),
    ],
    reviews: const [
      Review(
          studentName: 'Ankit S.',
          rating: 5,
          comment: 'Packed super securely and delivered warm within 25 mins!',
          timeAgo: '20m ago'),
      Review(
          studentName: 'Pooja V.',
          rating: 4.5,
          comment: 'Authentic royal taste. Raita and salan were great.',
          timeAgo: '2h ago'),
    ],
  ),
  Restaurant(
    id: 'r2',
    name: 'La Pino\'z Pizza',
    cuisines: 'Pizzas, Pastas, Garlic Bread',
    area: 'Campus Main Market',
    distanceKm: 1.4,
    deliveryTimeMinutes: 22,
    rating: 4.3,
    ratingCount: 2210,
    avgCostForTwo: 350,
    deliveryFee: 20.0,
    hasOffer: true,
    offerText: 'FREE Garlic Bread on ₹299+',
    imageUrl:
        'https://res.cloudinary.com/axqmifkq/image/upload/v1793530467/pizz_r.png',
    menu: const [
      MenuItem(
        id: 'm2_1',
        name: 'Cheesy 7 Pizza (Regular)',
        price: 245,
        isVeg: true,
        category: 'Bestsellers',
        description:
            'Loaded with 7 delicious gourmet cheeses with classic herb crust.',
        rating: 4.6,
        ratingCount: 650,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531397/pizza.png',
      ),
      MenuItem(
        id: 'm2_2',
        name: 'Chicken Tikka Lababdar Pizza',
        price: 285,
        isVeg: false,
        category: 'Bestsellers',
        description:
            'Smoked chicken tikka chunks with capsicum, red paprika, and lababdar sauce.',
        rating: 4.5,
        ratingCount: 430,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531395/ch_pizza.png',
      ),
      MenuItem(
        id: 'm2_3',
        name: 'Stuffed Garlic Breadsticks',
        price: 135,
        isVeg: true,
        category: 'Starters',
        description:
            'Freshly baked breadsticks stuffed with cheese, jalapeños & sweet corn.',
        rating: 4.7,
        ratingCount: 890,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531388/stick.png.jpg',
      ),
      MenuItem(
        id: 'm2_4',
        name: 'Choco Lava Cake',
        price: 99,
        isVeg: true,
        category: 'Desserts',
        description: 'Warm chocolate cake with a molten chocolate center.',
        rating: 4.8,
        ratingCount: 940,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531384/lava_cake.png',
      ),
    ],
    reviews: const [
      Review(
          studentName: 'Kunal K.',
          rating: 5,
          comment: 'Best pizza crust around campus hands down.',
          timeAgo: '1h ago'),
    ],
  ),
  Restaurant(
    id: 'r3',
    name: 'Faasos - Wraps & Bowls',
    cuisines: 'Rolls, Fast Food, North Indian',
    area: 'South Extension',
    distanceKm: 1.8,
    deliveryTimeMinutes: 25,
    rating: 4.4,
    ratingCount: 980,
    avgCostForTwo: 280,
    deliveryFee: 20.0,
    hasOffer: true,
    offerText: 'Flat ₹50 OFF',
    imageUrl:
        'https://res.cloudinary.com/axqmifkq/image/upload/v1793530472/bowl_r.png',
    menu: const [
      MenuItem(
        id: 'm3_1',
        name: 'Signature Paneer Tikka Wrap',
        price: 169,
        isVeg: true,
        category: 'Bestsellers',
        description:
            'Soft malai paneer cubes tossed in tandoori spices and mint mayo rolled in paratha.',
        rating: 4.5,
        ratingCount: 320,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531387/panner.png',
      ),
      MenuItem(
        id: 'm3_2',
        name: 'Classic Chicken Egg Roll',
        price: 189,
        isVeg: false,
        category: 'Bestsellers',
        description:
            'Golden fried egg layered on crispy paratha loaded with grilled chicken chunks.',
        rating: 4.6,
        ratingCount: 510,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531387/eggroll.png',
      ),
      MenuItem(
        id: 'm3_3',
        name: 'Potato Wedges with Dip',
        price: 89,
        isVeg: true,
        category: 'Starters',
        description:
            'Crispy skin-on seasoned potato wedges served with spicy salsa.',
        rating: 4.3,
        ratingCount: 120,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531386/french.png',
      ),
    ],
    reviews: const [
      Review(
          studentName: 'Divya M.',
          rating: 4,
          comment: 'Perfect wrap for midnight cravings during study sessions.',
          timeAgo: '3h ago'),
    ],
  ),
  Restaurant(
    id: 'r4',
    name: 'Haldiram\'s Sweets & Snacks',
    cuisines: 'North Indian, Street Food, Sweets',
    area: 'Metro Station Walk',
    distanceKm: 0.9,
    deliveryTimeMinutes: 18,
    rating: 4.7,
    ratingCount: 3410,
    avgCostForTwo: 300,
    deliveryFee: 15.0,
    isPureVeg: true,
    hasOffer: true,
    offerText: '20% OFF up to ₹60',
    imageUrl:
        'https://res.cloudinary.com/axqmifkq/image/upload/v1793530469/chaat_r.png',
    menu: const [
      MenuItem(
        id: 'm4_1',
        name: 'Special Chole Bhature (2pcs)',
        price: 160,
        isVeg: true,
        category: 'Bestsellers',
        description:
            'Fluffy bhaturas served with spicy Punjabi chole, pickle and onion salad.',
        rating: 4.8,
        ratingCount: 1420,
        isBestseller: true,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531387/bhature.png',
      ),
      MenuItem(
        id: 'm4_2',
        name: 'Dahi Bhalla Papdi Chaat',
        price: 120,
        isVeg: true,
        category: 'Starters',
        description:
            'Lentil dumplings and crisp papdi dunked in sweet yogurt and tangy tamarind chutney.',
        rating: 4.7,
        ratingCount: 880,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531389/chaat.png',
      ),
      MenuItem(
        id: 'm4_3',
        name: 'Raj Kachori Special',
        price: 140,
        isVeg: true,
        category: 'Starters',
        description:
            'Crispy king kachori stuffed with sprouts, potatoes and drenched in yogurt & chutneys.',
        rating: 4.6,
        ratingCount: 650,
        imageUrl:
            'https://res.cloudinary.com/axqmifkq/image/upload/v1793531379/raj_chat.png',
      ),
    ],
    reviews: const [
      Review(
          studentName: 'Saurabh T.',
          rating: 5,
          comment: 'Hot bhaturas delivered fresh! Loved the packaging.',
          timeAgo: 'Yesterday'),
    ],
  ),
];
