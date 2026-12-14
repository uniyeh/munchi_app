import 'dart:convert';

import '../../domain/models/food_item.dart';
import 'vlm_client.dart';

/// 與服務商無關的部分：提示詞、回傳格式、解析。
/// 每個 VlmClient 實作都共用這裡，確保不同服務商回傳一樣的資料。
class VlmPrompt {
  const VlmPrompt._();

  static const healthCodes = {
    'very_healthy': HealthLevel.veryHealthy,
    'healthy': HealthLevel.healthy,
    'okay': HealthLevel.okay,
    'unhealthy': HealthLevel.unhealthy,
    'junk': HealthLevel.junk,
  };

  static String _languageName(String language) =>
      language == 'zh' ? 'Traditional Chinese (Taiwan)' : 'English';

  static String forPhoto(String language) =>
      '''
You are the food recognizer of a playful calorie-logging app.
Look at the photo and list every distinct food or drink you can see.
For each one give:
- name: a short dish name in ${_languageName(language)}
- portion: S, M or L compared with a typical single serving
- kcal: your best estimate of calories for that portion (integer)
- health: one of very_healthy, healthy, okay, unhealthy, junk
- category: one of ${FoodCategory.codes.join(', ')}
  (rice = any rice dish, noodles = any noodle or pasta dish, bubble_tea = milk tea or hand-shaken tea drinks,
  soda = sugary soft drinks, dumpling = dumplings or potstickers, egg_crepe = Taiwanese egg crepe,
  fried_chicken = any fried chicken, dessert = cakes, sweets, ice cream; anything else = other)
Accuracy is not critical; a reasonable guess is fine.
If there is no food or drink in the photo, return an empty items list.
''';

  static String forText(String text, String language) =>
      '''
You are the food recognizer of a playful calorie-logging app.
The user described what they ate:
"""$text"""
List every distinct food or drink in the description.
For each one give:
- name: a short dish name in ${_languageName(language)}
- portion: S, M or L (use M unless the user says otherwise)
- kcal: your best estimate of calories for that portion (integer)
- health: one of very_healthy, healthy, okay, unhealthy, junk
- category: one of ${FoodCategory.codes.join(', ')}
  (rice = any rice dish, noodles = any noodle or pasta dish, bubble_tea = milk tea or hand-shaken tea drinks,
  soda = sugary soft drinks, dumpling = dumplings or potstickers, egg_crepe = Taiwanese egg crepe,
  fried_chicken = any fried chicken, dessert = cakes, sweets, ice cream; anything else = other)
If the text is not about food, return an empty items list.
''';

  static const _categoryCodes = [
    'rice',
    'noodles',
    'burger',
    'pizza',
    'bubble_tea',
    'soda',
    'dumpling',
    'egg_crepe',
    'sandwich',
    'fried_chicken',
    'dessert',
    'other',
  ];

  /// JSON schema（OpenAPI 子集，Gemini 與 OpenAI 都能用）。
  static const Map<String, Object> schema = {
    'type': 'object',
    'properties': {
      'items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string'},
            'portion': {
              'type': 'string',
              'enum': ['S', 'M', 'L'],
            },
            'kcal': {'type': 'integer'},
            'health': {
              'type': 'string',
              'enum': ['very_healthy', 'healthy', 'okay', 'unhealthy', 'junk'],
            },
            'category': {'type': 'string', 'enum': _categoryCodes},
          },
          'required': ['name', 'portion', 'kcal', 'health', 'category'],
        },
      },
    },
    'required': ['items'],
  };

  /// 把 AI 回傳的 JSON 字串轉成食物清單。
  /// 格式錯誤丟 [VlmFailure.badResponse]；沒有食物丟 [VlmFailure.noFood]。
  static List<FoodItem> parse(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(_stripFence(raw));
    } on FormatException catch (e) {
      throw VlmException(VlmFailure.badResponse, e.message);
    }
    if (decoded is! Map || decoded['items'] is! List) {
      throw const VlmException(VlmFailure.badResponse, 'missing items');
    }
    final items = <FoodItem>[];
    for (final it in decoded['items'] as List) {
      if (it is! Map) continue;
      final name = (it['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      final kcal = switch (it['kcal']) {
        final num n => n.round(),
        final String s => int.tryParse(s) ?? 0,
        _ => 0,
      };
      final health = healthCodes[it['health']] ?? HealthLevel.okay;
      items.add(
        FoodItem(
          name: name,
          portion: Portion.fromCode(it['portion']?.toString()),
          kcal: kcal.clamp(0, 9999),
          health: health,
          aiHealth: health,
          category: FoodCategory.fromCode(it['category']?.toString()),
        ),
      );
    }
    if (items.isEmpty) throw const VlmException(VlmFailure.noFood);
    return items;
  }

  static String _stripFence(String raw) {
    final t = raw.trim();
    if (!t.startsWith('```')) return t;
    return t.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '').replaceFirst(RegExp(r'```$'), '').trim();
  }
}
