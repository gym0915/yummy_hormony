import { Formula, FormulaState, Ingredients } from '../models/Formula';
import { FormulaRepository } from './FormulaRepository';
import { BigModelAPIService } from './BigModelAPIService';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import { DateFormatterUtility } from '../utils/DateFormatterUtility';

export class FormulaGenerationService {
  private static instance: FormulaGenerationService;

  private constructor() {}

  public static getInstance(): FormulaGenerationService {
    if (!FormulaGenerationService.instance) {
      FormulaGenerationService.instance = new FormulaGenerationService();
    }
    return FormulaGenerationService.instance;
  }

  public async generateAndSave(prompt: string): Promise<void> {
    if (!prompt || prompt.trim().length === 0) {
      AppLogger.getInstance().log(LogLevel.Warning, LogCategory.Formula, 'Empty prompt, skipping generation');
      return;
    }

    AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `Starting generation for prompt: ${prompt.substring(0, 50)}...`);

    // 1. Create Placeholder
    const placeholder = new Formula(
      "整理中...", // Name
      new Ingredients(), // Empty ingredients
      [], // Empty tools
      [], // Empty preparation
      [], // Empty steps
      [], // Empty tips
      [], // Empty tags
      DateFormatterUtility.currentDate(),
      FormulaState.loading,
      prompt,
      undefined, // imgpath
      false // isCuisine
    );

    AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Formula, `Created placeholder formula with ID: ${placeholder.id}`);

    try {
      // 2. Save Placeholder
      await FormulaRepository.getInstance().save(placeholder);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `[FlowTrace] Saved placeholder: ${placeholder.id}, State: ${placeholder.state} (0=loading)`);
      
      // 3. Call AI Service (Async)
      // We don't await this if we want to return immediately to UI (fire and forget logic), 
      // but usually we want to handle the promise chain.
      // Since the UI will react to DB changes (if we had an observer), or we just let it run.
      // For now, we'll just execute it.
      await this.executeGeneration(placeholder);

    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Formula, `Failed to save placeholder: ${JSON.stringify(err)}`);
    }
  }

  public async retryGeneration(formula: Formula): Promise<void> {
    if (!formula.prompt || formula.prompt.trim().length === 0) {
       AppLogger.getInstance().log(LogLevel.Warning, LogCategory.Formula, 'Empty prompt, cannot retry');
       return;
    }
    
    AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `Retrying generation for ID: ${formula.id}`);
    
    // Reset state to loading
    formula.state = FormulaState.loading;
    // Reset date to current time so progress bar starts from 0
    formula.date = DateFormatterUtility.currentDate();

    try {
        await FormulaRepository.getInstance().update(formula);
        AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `[FlowTrace] Reset state to loading for retry: ${formula.id}`);
        
        // Execute generation
        await this.executeGeneration(formula);
    } catch (err) {
        AppLogger.getInstance().log(LogLevel.Error, LogCategory.Formula, `Failed to retry generation: ${JSON.stringify(err)}`);
    }
  }

  private async executeGeneration(placeholder: Formula): Promise<void> {
    try {
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `Requesting BigModel for ID: ${placeholder.id}`);
      
      // Call API
      const generatedFormula = await BigModelAPIService.getInstance().generateFormula(placeholder.prompt || "");
      
      // Merge result into placeholder (keep ID and prompt)
      generatedFormula.id = placeholder.id;
      generatedFormula.prompt = placeholder.prompt;
      generatedFormula.state = FormulaState.upload; // Ready for image upload
      generatedFormula.isCuisine = placeholder.isCuisine;
      generatedFormula.date = placeholder.date; // Keep creation date or update? Usually keep creation.

      // Save updated formula
      await FormulaRepository.getInstance().update(generatedFormula);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `[FlowTrace] Updated formula success: ${generatedFormula.id}, State: ${generatedFormula.state} (1=upload)`);
      
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `Generation success for ID: ${generatedFormula.id}`);

      // TODO: Send Notification or Vibrate

    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Formula, `Generation failed for ID: ${placeholder.id}, Error: ${JSON.stringify(err)}`);
      
      // Update state to error
      placeholder.state = FormulaState.error;
      // We might want to save the error message somewhere, but Formula model doesn't have error field yet.
      // Just update state.
      await FormulaRepository.getInstance().update(placeholder);
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `[FlowTrace] Updated formula failed: ${placeholder.id}, State: ${placeholder.state} (3=error)`);
    }
  }
}
