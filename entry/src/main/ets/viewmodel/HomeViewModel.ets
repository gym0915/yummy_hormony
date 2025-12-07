import { Formula } from '../models/Formula';
import { FormulaRepository } from '../services/FormulaRepository';
import { DatabaseService } from '../services/DatabaseService';
import { FormulaGenerationService } from '../services/FormulaGenerationService';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import { BasicDataSource } from '../common/BasicDataSource';
import curves from '@ohos.curves';

@Observed
export class HomeViewModel {
  formulaList: Formula[] = [];
  dataSource: BasicDataSource<Formula> = new BasicDataSource();
  private repository: FormulaRepository = FormulaRepository.getInstance();
  private dataChangeListener: () => void;
  public onDataUpdate: ((count: number) => void) | undefined;
  
  // Delete Overlay State
  public deleteOverlayTargetId: string | null = null;
  private overlayAutoHideTimer: number | null = null;

  constructor() {
    this.dataChangeListener = () => {
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Business, '[FlowTrace] HomeViewModel received data change notification.');
      this.loadFormulas();
    };
    this.repository.addChangeListener(this.dataChangeListener);
    
    // Use DatabaseService init listener to ensure DB is ready before loading
    DatabaseService.getInstance().addInitListener(() => {
      this.loadFormulas();
    });
  }

  async loadFormulas() {
    try {
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Business, '[FlowTrace] HomeViewModel loading formulas...');
      const list = await this.repository.getAll();
      
      // 增加日志展示数据详情
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Business, `[FlowTrace] HomeViewModel loaded ${list.length} formulas`);
      list.forEach((f, index) => {
        AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Business, `[${index}] ${f.name} (State: ${f.state}, ID: ${f.id})`);
      });

      animateTo({ curve: curves.springMotion() }, () => {
        this.formulaList = list;
        this.dataSource.setData(list);
        
        if (this.onDataUpdate) {
          this.onDataUpdate(list.length);
        }
      });
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Business, `HomeViewModel failed to load formulas: ${JSON.stringify(err)}`);
    }
  }

  retry(formula: Formula) {
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.Business, `User requested retry for formula: ${formula.id}`);
    FormulaGenerationService.getInstance().retryGeneration(formula);
  }
  
  deleteFormula(formula: Formula) {
    this.clearAutoHideTimer();
    this.repository.delete(formula.id);
    this.deleteOverlayTargetId = null;
  }

  requestDeleteConfirmation(id: string) {
    // 1. Cancel existing timer
    this.clearAutoHideTimer();

    // 2. If same ID, just reschedule
    if (this.deleteOverlayTargetId === id) {
      this.scheduleOverlayAutoHide(id);
      return;
    }

    // 3. If different ID exists, clear first then set new (to handle visual race condition)
    if (this.deleteOverlayTargetId !== null) {
      this.deleteOverlayTargetId = null;
      // Use setTimeout with 0 delay to perform update in next tick, ensuring UI reacts to "null" first if needed,
      // or simply to match the async nature of the iOS Task logic.
      setTimeout(() => {
        this.deleteOverlayTargetId = id;
        this.scheduleOverlayAutoHide(id);
      }, 0);
    } else {
      // 4. No current overlay, just set
      this.deleteOverlayTargetId = id;
      this.scheduleOverlayAutoHide(id);
    }
  }

  cancelDeleteConfirmation() {
    this.clearAutoHideTimer();
    this.deleteOverlayTargetId = null;
  }

  private scheduleOverlayAutoHide(targetId: string, delayMs: number = 3000) {
    this.clearAutoHideTimer();
    
    this.overlayAutoHideTimer = setTimeout(() => {
      if (this.deleteOverlayTargetId === targetId) {
        this.deleteOverlayTargetId = null;
      }
      this.overlayAutoHideTimer = null;
    }, delayMs);
  }

  private clearAutoHideTimer() {
    if (this.overlayAutoHideTimer !== null) {
      clearTimeout(this.overlayAutoHideTimer);
      this.overlayAutoHideTimer = null;
    }
  }
}
