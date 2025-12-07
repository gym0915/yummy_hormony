import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { Ingredients, Ingredient, SauceIngredient } from '../../../main/ets/models/Formula';

export default function formulaTest() {
  describe('FormulaModelTest', () => {
    
    it('testIngredientsFromJson_StandardFormat', 0, () => {
      // 使用明确的类型定义以满足 ArkTS 严格模式检查
      let beef: Record<string, string> = { 'name': 'Beef', 'quantity': '500g' };
      let salt: Record<string, string> = { 'name': 'Salt', 'quantity': '1tsp' };
      let soySauce: Record<string, string> = { 'name': 'Soy Sauce', 'quantity': '1tbsp' };

      let mainIngredients: Record<string, string>[] = [beef];
      let spicesSeasonings: Record<string, string>[] = [salt];
      let sauce: Record<string, string>[] = [soySauce];

      let json: Record<string, Object> = {
        'main-ingredients': mainIngredients,
        'spices-seasonings': spicesSeasonings,
        'sauce': sauce
      };

      const ingredients = Ingredients.fromJson(json);

      expect(ingredients.mainIngredients.length).assertEqual(1);
      expect(ingredients.mainIngredients[0].name).assertEqual('Beef');
      
      expect(ingredients.spicesSeasonings.length).assertEqual(1);
      expect(ingredients.sauce.length).assertEqual(1);
      expect(ingredients.sauce[0].name).assertEqual('Soy Sauce');
    });

    it('testIngredientsFromJson_NestedSauceArray', 0, () => {
      // 模拟 AI 有时返回的嵌套数组格式 [[{}]]
      let vinegar: Record<string, string> = { 'name': 'Vinegar', 'quantity': '1tbsp' };
      let innerSauceList: Record<string, string>[] = [vinegar];
      // 这里构造嵌套数组，需要声明为 Object[] 才能赋值给 Record<string, Object> 的 value
      let nestedSauceList: Object[] = [innerSauceList];

      let emptyList: Record<string, string>[] = [];

      let json: Record<string, Object> = {
        'main-ingredients': emptyList,
        'spices-seasonings': emptyList,
        'sauce': nestedSauceList
      };

      const ingredients = Ingredients.fromJson(json);

      expect(ingredients.sauce.length).assertEqual(1);
      expect(ingredients.sauce[0].name).assertEqual('Vinegar');
    });

    it('testIngredientsFromJson_EmptyFields', 0, () => {
      let json: Record<string, Object> = {};

      const ingredients = Ingredients.fromJson(json);

      expect(ingredients.mainIngredients.length).assertEqual(0);
      expect(ingredients.spicesSeasonings.length).assertEqual(0);
      expect(ingredients.sauce.length).assertEqual(0);
    });
  })
}
