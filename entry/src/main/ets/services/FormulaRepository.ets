import relationalStore from '@ohos.data.relationalStore';
import { Formula, FormulaState, Ingredients, Tool, PreparationStep, CookingStep } from '../models/Formula';
import { DatabaseService } from './DatabaseService';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import { DateFormatterUtility } from '../utils/DateFormatterUtility';

export class FormulaRepository {
  private static instance: FormulaRepository;
  private listeners: (() => void)[] = [];
  
  private constructor() {}

  public static getInstance(): FormulaRepository {
    if (!FormulaRepository.instance) {
      FormulaRepository.instance = new FormulaRepository();
    }
    return FormulaRepository.instance;
  }

  public addChangeListener(callback: () => void) {
    this.listeners.push(callback);
  }

  public removeChangeListener(callback: () => void) {
    const index = this.listeners.indexOf(callback);
    if (index !== -1) {
      this.listeners.splice(index, 1);
    }
  }

  private notifyListeners() {
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, '[FlowTrace] FormulaRepository notifying listeners...');
    this.listeners.forEach(callback => callback());
  }

  private getStore(): relationalStore.RdbStore | null {
    return DatabaseService.getInstance().getRdbStore();
  }

  public async save(formula: Formula): Promise<void> {
    const store = this.getStore();
    if (!store) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, 'RdbStore is not initialized');
      return;
    }

    const valueBucket: relationalStore.ValuesBucket = {
      id: formula.id,
      name: formula.name,
      prompt: formula.prompt || '',
      ingredients: JSON.stringify(formula.ingredients.toJson()),
      tools: JSON.stringify(formula.tools),
      preparation: JSON.stringify(formula.preparation),
      steps: JSON.stringify(formula.steps),
      tips: JSON.stringify(formula.tips),
      tags: JSON.stringify(formula.tags),
      date: DateFormatterUtility.formatDate(formula.date),
      state: formula.state,
      imgpath: formula.imgpath || '',
      isCuisine: formula.isCuisine ? 1 : 0
    };

    try {
      // 使用 insert，如果主键冲突会抛错，或者可以使用 replace 语义如果 API 支持
      // RDB 的 insert 如果冲突通常会失败。
      // 我们可以先尝试 update，如果影响行数为 0 再 insert，或者直接用 query 检查是否存在。
      // 为了简单起见，这里假设 save 是新建，update 是更新。或者我们统一用 replace (insert with conflict resolution)
      
      // 鸿蒙 RDB API: insert(table: string, values: ValuesBucket, conflict?: ConflictResolution): Promise<number>
      await store.insert(DatabaseService.TABLE_FORMULA, valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, `Saved formula: ${formula.name} (${formula.id})`);
      this.notifyListeners();
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to save formula: ${JSON.stringify(err)}`);
      throw new Error(`Failed to save formula: ${JSON.stringify(err)}`);
    }
  }

  public async update(formula: Formula): Promise<void> {
    // 实际上 save 用了 RDB_CONFLICT_REPLACE，所以 save 也可以做 update。
    // 但为了语义清晰，保留 update 方法
    await this.save(formula);
  }

  public async delete(id: string): Promise<void> {
    const store = this.getStore();
    if (!store) {
      return;
    }

    const predicates = new relationalStore.RdbPredicates(DatabaseService.TABLE_FORMULA);
    predicates.equalTo('id', id);

    try {
      await store.delete(predicates);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, `Deleted formula: ${id}`);
      this.notifyListeners();
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to delete formula: ${JSON.stringify(err)}`);
    }
  }

  public async getById(id: string): Promise<Formula | null> {
    const store = this.getStore();
    if (!store) {
      return null;
    }

    const predicates = new relationalStore.RdbPredicates(DatabaseService.TABLE_FORMULA);
    predicates.equalTo('id', id);

    let resultSet: relationalStore.ResultSet | null = null;
    try {
      resultSet = await store.query(predicates);
      if (resultSet.goToFirstRow()) {
        return this.mapRowToFormula(resultSet);
      }
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to get formula by id: ${JSON.stringify(err)}`);
    } finally {
      resultSet?.close();
    }
    return null;
  }

  public async getAll(): Promise<Formula[]> {
    const store = this.getStore();
    if (!store) {
      return [];
    }

    const predicates = new relationalStore.RdbPredicates(DatabaseService.TABLE_FORMULA);
    predicates.orderByDesc('date');

    let resultSet: relationalStore.ResultSet | null = null;
    const formulas: Formula[] = [];
    try {
      resultSet = await store.query(predicates);
      while (resultSet.goToNextRow()) {
        formulas.push(this.mapRowToFormula(resultSet));
      }
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to get all formulas: ${JSON.stringify(err)}`);
    } finally {
      resultSet?.close();
    }
    return formulas;
  }

  private mapRowToFormula(resultSet: relationalStore.ResultSet): Formula {
    const id = resultSet.getString(resultSet.getColumnIndex('id'));
    const name = resultSet.getString(resultSet.getColumnIndex('name'));
    const prompt = resultSet.getString(resultSet.getColumnIndex('prompt'));
    const ingredientsJson = resultSet.getString(resultSet.getColumnIndex('ingredients'));
    const toolsJson = resultSet.getString(resultSet.getColumnIndex('tools'));
    const preparationJson = resultSet.getString(resultSet.getColumnIndex('preparation'));
    const stepsJson = resultSet.getString(resultSet.getColumnIndex('steps'));
    const tipsJson = resultSet.getString(resultSet.getColumnIndex('tips'));
    const tagsJson = resultSet.getString(resultSet.getColumnIndex('tags'));
    const dateStr = resultSet.getString(resultSet.getColumnIndex('date'));
    const state = resultSet.getLong(resultSet.getColumnIndex('state')) as number;
    const imgpath = resultSet.getString(resultSet.getColumnIndex('imgpath'));
    const isCuisineVal = resultSet.getLong(resultSet.getColumnIndex('isCuisine'));
    const isCuisine = isCuisineVal === 1;

    // Parse JSON
    // 注意: 数据库中存的是 JSON 字符串，需要反序列化
    // Ingredients.fromJson 需要的是对象，所以先 JSON.parse
    const emptyObj: Record<string, Object> = {};
    const ingredientsObj = ingredientsJson ? (JSON.parse(ingredientsJson) as Record<string, Object>) : emptyObj;
    const ingredients = Ingredients.fromJson(ingredientsObj);

    const tools: Tool[] = toolsJson ? (JSON.parse(toolsJson) as Object[]).map((t: Object): Tool => {
      const item = t as Record<string, string>;
      return new Tool(item['name']);
    }) : [];
    const preparation: PreparationStep[] = preparationJson ? (JSON.parse(preparationJson) as Object[]).map((p: Object): PreparationStep => {
      const item = p as Record<string, string>;
      return new PreparationStep(item['step'], item['details']);
    }) : [];
    const steps: CookingStep[] = stepsJson ? (JSON.parse(stepsJson) as Object[]).map((s: Object): CookingStep => {
      const item = s as Record<string, string>;
      return new CookingStep(item['step'], item['details']);
    }) : [];
    const tips: string[] = tipsJson ? (JSON.parse(tipsJson) as string[]) : [];
    const tags: string[] = tagsJson ? (JSON.parse(tagsJson) as string[]) : [];

    const date = DateFormatterUtility.parseDate(dateStr);

    const formula = new Formula(
      name,
      ingredients,
      tools,
      preparation,
      steps,
      tips,
      tags,
      date,
      state,
      prompt,
      imgpath,
      isCuisine
    );
    formula.id = id;

    return formula;
  }
}
