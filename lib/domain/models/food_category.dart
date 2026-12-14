/// 食物類別：決定吃得不健康時丟哪一張食物圖。
/// 飯類統一用滷肉飯、麵類統一用炸醬麵。
library;

enum FoodCategory {
  rice('rice', 'lurou_rice'),
  noodles('noodles', 'zhajiang_noodles'),
  burger('burger', 'burger'),
  pizza('pizza', 'pizza'),
  bubbleTea('bubble_tea', 'bubble_tea'),
  soda('soda', 'soda'),
  dumpling('dumpling', 'potsticker'),
  eggCrepe('egg_crepe', 'egg_crepe'),
  sandwich('sandwich', 'sandwich'),
  friedChicken('fried_chicken', 'fried_chicken'),
  dessert('dessert', 'dessert'),
  other('other', null);

  const FoodCategory(this.code, this.image);

  /// 存進資料庫、與 AI 溝通用的代碼。
  final String code;

  /// assets/images/food/ 底下的圖檔名（不含副檔名）；[other] 沒有專屬圖。
  final String? image;

  static List<String> get codes => [for (final c in values) c.code];

  static FoodCategory fromCode(String? code) =>
      values.firstWhere((c) => c.code == code, orElse: () => other);

  /// 使用者手動新增的食物沒有 AI 類別，用名稱關鍵字猜。猜不到回傳 [other]。
  static FoodCategory guess(String name) {
    final n = name.toLowerCase();
    for (final (category, words) in _keywords) {
      if (words.any(n.contains)) return category;
    }
    return other;
  }

  // 順序有意義：越特定的放越前面（例如「蛋餅」要比「餅」「蛋」先比對）。
  static const _keywords = [
    (bubbleTea, ['珍奶', '珍珠', '奶茶', '手搖', 'boba', 'bubble tea', 'milk tea']),
    (soda, ['可樂', '汽水', '雪碧', '飲料', 'soda', 'cola', 'coke', 'sprite', 'soft drink']),
    (eggCrepe, ['蛋餅', 'egg crepe', 'egg pancake']),
    (dumpling, ['餃', '鍋貼', 'dumpling', 'potsticker', 'gyoza']),
    (friedChicken, ['炸雞', '雞排', '鹽酥雞', '雞腿', '雞塊', 'fried chicken', 'nugget', 'chicken cutlet']),
    (burger, ['漢堡', 'burger']),
    (pizza, ['披薩', '比薩', 'pizza']),
    (sandwich, ['三明治', '吐司', 'sandwich', 'toast']),
    (
      dessert,
      [
        '蛋糕',
        '甜點',
        '甜甜圈',
        '冰淇淋',
        '布丁',
        '餅乾',
        'cake',
        'dessert',
        'donut',
        'ice cream',
        'cookie',
        'pudding',
      ],
    ),
    (noodles, ['麵', '面', '拉麵', '義大利麵', 'noodle', 'ramen', 'pasta', 'spaghetti', 'udon', 'pho']),
    (rice, ['飯', '丼', '炒飯', 'rice', 'risotto', 'bibimbap']),
  ];
}
