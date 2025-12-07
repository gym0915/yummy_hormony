import util from '@ohos.util';
import { DateFormatterUtility } from '../utils/DateFormatterUtility';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';

/**
 * 统一的菜谱生成流程状态，伴随一条记录完整生命周期
 * 对应 iOS: FormulaState
 */
export enum FormulaState {
  loading = 0,     // 正在生成
  upload  = 1,     // 生成完成，等待上传封面
  finish  = 2,     // 封面上传完毕
  error   = 3      // 生成或上传失败，可重试
}

// MARK: - Sub Models

/**
 * 食材模型
 * 对应 iOS: Ingredient
 */
@Observed
export class Ingredient {
  name: string = '';
  quantity: string = '';
  category?: string; // category 字段现在是可选的

  constructor(name: string = '', quantity: string = '', category?: string) {
    this.name = name;
    this.quantity = quantity;
    this.category = category;
  }
}

/**
 * 厨具模型
 * 对应 iOS: Tool
 */
@Observed
export class Tool {
  name: string = '';

  constructor(name: string = '') {
    this.name = name;
  }
}

/**
 * 备菜步骤模型
 * 对应 iOS: PreparationStep
 */
@Observed
export class PreparationStep {
  step: string = '';
  details: string = '';

  constructor(step: string = '', details: string = '') {
    this.step = step;
    this.details = details;
  }
}

/**
 * 烹饪步骤模型
 * 对应 iOS: CookingStep
 */
@Observed
export class CookingStep {
  step: string = '';
  details: string = '';

  constructor(step: string = '', details: string = '') {
    this.step = step;
    this.details = details;
  }
}

/**
 * 酱料食材模型
 * 对应 iOS: SauceIngredient
 */
@Observed
export class SauceIngredient {
  name: string = '';
  quantity: string = '';

  constructor(name: string = '', quantity: string = '') {
    this.name = name;
    this.quantity = quantity;
  }
}

/**
 * 食材集合模型
 * 对应 iOS: Ingredients
 */
@Observed
export class Ingredients {
  mainIngredients: Ingredient[] = [];
  spicesSeasonings: Ingredient[] = [];
  sauce: SauceIngredient[] = [];

  constructor(
    mainIngredients: Ingredient[] = [],
    spicesSeasonings: Ingredient[] = [],
    sauce: SauceIngredient[] = []
  ) {
    this.mainIngredients = mainIngredients;
    this.spicesSeasonings = spicesSeasonings;
    this.sauce = sauce;
  }

  /**
   * 自定义解码逻辑
   * 兼容 sauce 字段返回 [[]] 的情况
   */
  static fromJson(json: Record<string, Object>): Ingredients {
    // 主料 & 香料可以缺省 -> 默认为空数组
    const mainIngredients = ((json['main-ingredients'] as Object[]) || []).map((i: Object): Ingredient => {
      const item = i as Record<string, string>;
      return new Ingredient(item['name'], item['quantity'], item['category']);
    });
    const spicesSeasonings = ((json['spices-seasonings'] as Object[]) || []).map((i: Object): Ingredient => {
      const item = i as Record<string, string>;
      return new Ingredient(item['name'], item['quantity'], item['category']);
    });
    
    // sauce 可能是 []、[{}] 或 [[]]
    let sauce: SauceIngredient[] = [];
    if (json['sauce']) {
      const rawSauce = json['sauce'];
      if (Array.isArray(rawSauce)) {
        if (rawSauce.length > 0 && Array.isArray(rawSauce[0])) {
           // Handle [[SauceIngredient]] -> flatMap (将嵌套数组拍平成一维)
           // ArkTS doesn't support flatMap directly on older versions easily, using reduce
           const flatList: Object[] = (rawSauce as Object[]).reduce((acc: Object[], val: Object): Object[] => {
             return acc.concat(val as Object[]);
           }, [] as Object[]) as Object[];
           sauce = flatList.map((s: Object): SauceIngredient => {
             const item = s as Record<string, string>;
             return new SauceIngredient(item['name'], item['quantity']);
           });
        } else {
           // Handle [SauceIngredient]
           sauce = (rawSauce as Object[]).map((s: Object): SauceIngredient => {
             const item = s as Record<string, string>;
             return new SauceIngredient(item['name'], item['quantity']);
           });
        }
      }
    }

    return new Ingredients(mainIngredients, spicesSeasonings, sauce);
  }

  toJson(): Record<string, Object> {
    const json: Record<string, Object> = {
      'main-ingredients': this.mainIngredients,
      'spices-seasonings': this.spicesSeasonings,
      'sauce': this.sauce
    };
    return json;
  }
}

// MARK: - Formula

/**
 * 菜谱主模型
 * 对应 iOS: Formula
 */
@Observed
export class Formula {
  id: string = util.generateRandomUUID(true);
  
  // MARK: - 基本字段
  name: string;
  
  /** 触发生成时用户输入的原始文案，重试时复用 */
  prompt?: string;
  
  ingredients: Ingredients;
  tools: Tool[];
  preparation: PreparationStep[];
  steps: CookingStep[];
  tips: string[];
  tags: string[];
  date: Date;
  state: FormulaState;
  imgpath?: string;
  isCuisine: boolean = false;

  constructor(
    name: string,
    ingredients: Ingredients,
    tools: Tool[],
    preparation: PreparationStep[],
    steps: CookingStep[],
    tips: string[],
    tags: string[],
    date: Date,
    state: FormulaState,
    prompt?: string,
    imgpath?: string,
    isCuisine: boolean = false
  ) {
    this.name = name;
    this.ingredients = ingredients;
    this.tools = tools;
    this.preparation = preparation;
    this.steps = steps;
    this.tips = tips;
    this.tags = tags;
    this.date = date;
    this.state = state;
    this.prompt = prompt;
    this.imgpath = imgpath;
    this.isCuisine = isCuisine;
  }

  /**
   * 自定义解码初始化
   * 对应 iOS: init(from decoder: Decoder)
   */
  static fromJson(json: Record<string, Object>): Formula {
    const name = (json['name'] as string) || '';
    AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Formula, `Parsing Formula from JSON. Name: ${name}`);
    
    const ingredients = Ingredients.fromJson((json['ingredients'] as Record<string, Object>) || {});
    const tools = ((json['tools'] as Object[]) || []).map((t: Object): Tool => {
      const item = t as Record<string, string>;
      return new Tool(item['name']);
    });
    const preparation = ((json['preparation'] as Object[]) || []).map((p: Object): PreparationStep => {
      const item = p as Record<string, string>;
      return new PreparationStep(item['step'], item['details']);
    });
    const steps = ((json['steps'] as Object[]) || []).map((s: Object): CookingStep => {
      const item = s as Record<string, string>;
      return new CookingStep(item['step'], item['details']);
    });
    const tips = (json['tips'] as string[]) || [];
    const tags = (json['tags'] as string[]) || [];
    
    // Date parsing: 如果 JSON 中没有 date 字段，使用当前日期作为默认值
    let date = DateFormatterUtility.currentDate();
    if (json['date']) {
        date = DateFormatterUtility.parseDate(json['date'] as string);
    }
    
    const state = (json['state'] !== undefined) ? json['state'] as FormulaState : FormulaState.loading;
    const prompt = json['prompt'] as string | undefined;
    const imgpath = json['imgpath'] as string | undefined;
    const isCuisine = (json['isCuisine'] as boolean) || false;

    const formula = new Formula(
      name, ingredients, tools, preparation, steps, tips, tags, date, state, prompt, imgpath, isCuisine
    );
    
    if (json['id']) {
        formula.id = json['id'] as string;
    }
    
    return formula;
  }

  /**
   * 编码
   * 对应 iOS: encode(to encoder: Encoder)
   */
  toJson(): Record<string, Object | undefined | number | boolean | string> {
    const json: Record<string, Object | undefined | number | boolean | string> = {
      'name': this.name,
      'ingredients': this.ingredients.toJson(),
      'tools': this.tools,
      'preparation': this.preparation,
      'steps': this.steps,
      'tips': this.tips,
      'tags': this.tags,
      'date': DateFormatterUtility.formatDate(this.date),
      'imgpath': this.imgpath,
      'isCuisine': this.isCuisine,
      // state, prompt 通常不包含在发送给大模型的 JSON 中，但如果是持久化存储可能需要。
      // 参考 Swift: encode 包含了所有字段
      'state': this.state,
      'prompt': this.prompt,
      'id': this.id
    };
    return json;
  }
}
