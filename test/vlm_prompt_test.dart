import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/data/api/vlm_client.dart';
import 'package:munchi/data/api/vlm_prompt.dart';
import 'package:munchi/domain/models/food_item.dart';

void main() {
  test('解析正常回傳', () {
    final items = VlmPrompt.parse(
      '{"items":[{"name":"滷肉飯","portion":"M","kcal":520,"health":"unhealthy"},'
      '{"name":"燙青菜","portion":"s","kcal":"80","health":"very_healthy"}]}',
    );
    expect(items, hasLength(2));
    expect(items[0].health, HealthLevel.unhealthy);
    expect(items[0].aiHealth, HealthLevel.unhealthy);
    expect(items[1].portion, Portion.s);
    expect(items[1].kcal, 80);
  });

  test('去掉 ```json 圍欄', () {
    final items = VlmPrompt.parse('```json\n{"items":[{"name":"a","portion":"L","kcal":1,"health":"okay"}]}\n```');
    expect(items.single.portion, Portion.l);
  });

  test('沒有食物 → noFood', () {
    expect(
      () => VlmPrompt.parse('{"items":[]}'),
      throwsA(isA<VlmException>().having((e) => e.failure, 'failure', VlmFailure.noFood)),
    );
  });

  test('格式錯誤 → badResponse', () {
    expect(
      () => VlmPrompt.parse('not json'),
      throwsA(isA<VlmException>().having((e) => e.failure, 'failure', VlmFailure.badResponse)),
    );
  });
}
