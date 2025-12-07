import relationalStore from '@ohos.data.relationalStore';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import common from '@ohos.app.ability.common';

export class DatabaseService {
  private static instance: DatabaseService;
  private rdbStore: relationalStore.RdbStore | null = null;
  private readonly DB_NAME = 'yummy.db';
  private readonly DB_VERSION = 1;
  
  // Table Constants
  static readonly TABLE_FORMULA = 'formula';

  private initListeners: (() => void)[] = [];

  private constructor() {}

  public static getInstance(): DatabaseService {
    if (!DatabaseService.instance) {
      DatabaseService.instance = new DatabaseService();
    }
    return DatabaseService.instance;
  }

  public addInitListener(callback: () => void) {
    if (this.rdbStore) {
      callback(); // Already initialized
    } else {
      this.initListeners.push(callback);
    }
  }

  public async init(context: common.Context): Promise<void> {
    if (this.rdbStore) {
      return;
    }

    const STORE_CONFIG: relationalStore.StoreConfig = {
      name: this.DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };

    try {
      this.rdbStore = await relationalStore.getRdbStore(context, STORE_CONFIG);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, 'RdbStore initialized successfully');
      
      await this.createTables();

      // Notify listeners
      this.initListeners.forEach(listener => listener());
      this.initListeners = [];
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to init RdbStore: ${JSON.stringify(err)}`);
    }
  }

  private async createTables(): Promise<void> {
    if (!this.rdbStore) {
      return;
    }

    const CREATE_FORMULA_TABLE = `
      CREATE TABLE IF NOT EXISTS ${DatabaseService.TABLE_FORMULA} (
        id TEXT PRIMARY KEY,
        name TEXT,
        prompt TEXT,
        ingredients TEXT,
        tools TEXT,
        preparation TEXT,
        steps TEXT,
        tips TEXT,
        tags TEXT,
        date TEXT,
        state INTEGER,
        imgpath TEXT,
        isCuisine INTEGER
      )
    `;

    try {
      await this.rdbStore.executeSql(CREATE_FORMULA_TABLE);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, 'Formula table created/verified');
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Failed to create tables: ${JSON.stringify(err)}`);
    }
  }

  public getRdbStore(): relationalStore.RdbStore | null {
    return this.rdbStore;
  }
}
