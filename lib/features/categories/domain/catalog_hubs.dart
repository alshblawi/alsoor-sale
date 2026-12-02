import 'ad_subcategory.dart';
import 'category_hub_tile.dart';

CategoryHubTile catalogTile(String slug, String imageSlug) {
  final item = AdSubcategory.values.firstWhere((entry) => entry.slug == slug);
  return CategoryHubTile(
    slug: slug,
    imageSlug: imageSlug,
    nameEn: item.nameEn,
    nameAr: item.nameAr,
  );
}

const _animals = 'animals';
const _dogs = 'animals-dogs';
const _fashion = 'fashion-family';
const _clothing = 'fashion-clothing';
const _shoes = 'fashion-shoes';
const _bags = 'fashion-bags';
const _kids = 'fashion-kids';
const _gifts = 'gifts';
const _flowers = 'gifts-flowers';
const _furniture = 'furniture';
const _bedroom = 'furniture-bedroom';
const _living = 'furniture-living';
const _office = 'furniture-office';
const _education = 'education';
const _supplies = 'education-supplies';
const _tutoring = 'education-tutoring';
const _misc = 'miscellaneous';
const _jobs = 'jobs';

final animalsHubTiles = <CategoryHubTile>[
  catalogTile('animals-dogs', _dogs),
  catalogTile('animals-cats', 'animals-cats'),
  catalogTile('animals-birds', 'animals-birds'),
  catalogTile('animals-horses', _animals),
  catalogTile('animals-livestock', 'animals-livestock'),
  catalogTile('animals-camels', _animals),
  catalogTile('animals-equipment', 'animals-supplies'),
  catalogTile('animals-feed', 'animals-supplies'),
  catalogTile('animals-dog-services', _dogs),
  catalogTile('animals-horse-services', _animals),
  catalogTile('animals-livestock-services', 'animals-livestock'),
  catalogTile('animals-other', _animals),
];

final mensFashionHubTiles = <CategoryHubTile>[
  catalogTile('fashion-dishdasha', _clothing),
  catalogTile('fashion-ghutra', _clothing),
  catalogTile('fashion-agal', _clothing),
  catalogTile('fashion-gahfiya', _clothing),
  catalogTile('fashion-bisht', _clothing),
  catalogTile('fashion-shirts', _clothing),
  catalogTile('fashion-tshirts', _clothing),
  catalogTile('fashion-pants', _clothing),
  catalogTile('fashion-jackets', _clothing),
  catalogTile('fashion-socks', _clothing),
  catalogTile('fashion-hoodies', _clothing),
  catalogTile('fashion-pullovers', _clothing),
  catalogTile('fashion-sweatshirts', _clothing),
  catalogTile('fashion-mens-shoes', _shoes),
  catalogTile('fashion-mens-accessories', 'fashion-accessories'),
  catalogTile('fashion-personal-care', _fashion),
];

final womensFashionHubTiles = <CategoryHubTile>[
  catalogTile('fashion-womens-clothing', _clothing),
  catalogTile('fashion-womens-shoes', _shoes),
  catalogTile('fashion-womens-bags', _bags),
  catalogTile('fashion-cosmetics', _fashion),
  catalogTile('fashion-womens-accessories', 'fashion-accessories'),
];

final childrenFamilyHubTiles = <CategoryHubTile>[
  catalogTile('fashion-childrens-clothing', _kids),
  catalogTile('fashion-childrens-shoes', _shoes),
  catalogTile('fashion-baby-supplies', _kids),
];

final giftsHubTiles = <CategoryHubTile>[
  catalogTile('gifts-flowers', _flowers),
  catalogTile('gifts-prayer-beads', _gifts),
  catalogTile('gifts-rings', _gifts),
  catalogTile('gifts-gemstones', _gifts),
  catalogTile('gifts-wallets', _gifts),
  catalogTile('gifts-watches', _gifts),
  catalogTile('gifts-pens', _gifts),
  catalogTile('gifts-perfumes', _gifts),
  catalogTile('gifts-glasses', _gifts),
  catalogTile('gifts-bags', _bags),
  catalogTile('gifts-art', _gifts),
  catalogTile('gifts-collectibles', _gifts),
  catalogTile('gifts-incense', _gifts),
  catalogTile('gifts-other', _gifts),
];

final furnitureHubTiles = <CategoryHubTile>[
  catalogTile('furniture-buying', _furniture),
  catalogTile('furniture-bedroom', _bedroom),
  catalogTile('furniture-living', _living),
  catalogTile('furniture-tables', _furniture),
  catalogTile('furniture-diwaniya', _furniture),
  catalogTile('furniture-kitchens', _furniture),
  catalogTile('furniture-decoration', _furniture),
  catalogTile('furniture-housewares', _furniture),
  catalogTile('furniture-office', _office),
  catalogTile('furniture-upholstery', _furniture),
  catalogTile('furniture-curtains', _furniture),
  catalogTile('furniture-rugs', _furniture),
  catalogTile('furniture-carpets', _furniture),
  catalogTile('furniture-medical-bedding', _bedroom),
  catalogTile('furniture-bedcovers', _bedroom),
  catalogTile('furniture-other', _furniture),
];

final educationHubTiles = <CategoryHubTile>[
  catalogTile('education-supplies', _supplies),
  catalogTile('education-arabic', _tutoring),
  catalogTile('education-english', _tutoring),
  catalogTile('education-french', _tutoring),
  catalogTile('education-biology', _education),
  catalogTile('education-chemistry', _education),
  catalogTile('education-physics', _education),
  catalogTile('education-mathematics', _tutoring),
  catalogTile('education-other-subjects', _education),
  catalogTile('education-university', _education),
  catalogTile('education-services', _education),
];

final miscellaneousHubTiles = <CategoryHubTile>[
  catalogTile('miscellaneous-coins', _misc),
  catalogTile('miscellaneous-stamps', _misc),
  catalogTile('miscellaneous-instruments', _misc),
  catalogTile('miscellaneous-books', 'education-books'),
  catalogTile('miscellaneous-wholesale', _misc),
  catalogTile('miscellaneous-printing', _misc),
  catalogTile('miscellaneous-lost-found', _misc),
  catalogTile('miscellaneous-other', 'miscellaneous-other'),
];

final jobsHubTiles = <CategoryHubTile>[
  catalogTile('jobs-vacancies', _jobs),
  catalogTile('jobs-seekers', _jobs),
];
