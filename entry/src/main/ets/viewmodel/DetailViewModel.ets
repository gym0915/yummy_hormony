import { Formula } from '../models/Formula';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import { FormulaRepository } from '../services/FormulaRepository';
import router from '@ohos.router';

@Observed
export class DetailViewModel {
  formula: Formula | null = null;
  private repository: FormulaRepository = FormulaRepository.getInstance();

  constructor(formula?: Formula) {
    if (formula) {
      this.formula = formula;
    }
  }

  setFormula(formula: Formula) {
    this.formula = formula;
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.UI, `DetailViewModel setFormula: ${formula.name}`);
  }

  async refresh() {
    if (this.formula) {
      const updated = await this.repository.getById(this.formula.id);
      if (updated) {
        this.formula = updated;
        AppLogger.getInstance().log(LogLevel.Info, LogCategory.UI, `DetailViewModel refreshed: ${this.formula.name}, img: ${this.formula.imgpath}`);
      }
    }
  }

  get shouldShowUploadView(): boolean {
    return !this.formula?.imgpath || this.formula.imgpath === '';
  }

  handleTakePhoto() {
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.UI, 'Handle Take Photo');
    if (this.formula) {
      router.pushUrl({
        url: 'pages/CameraPage',
        params: {
          formula: this.formula
        }
      }).catch((err: Error) => {
        AppLogger.error(`Failed to push to CameraPage: ${err.message}`, LogCategory.UI);
      });
    }
  }
}
