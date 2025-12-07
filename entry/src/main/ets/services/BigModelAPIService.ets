import http from '@ohos.net.http';
import { BusinessError } from '@kit.BasicServicesKit';
import { Formula } from '../models/Formula';
import { PromptConstants } from '../common/PromptConstants';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';
import { BigModelRepository } from './BigModelRepository';

export class BigModelAPIService {
  private static instance: BigModelAPIService;

  private constructor() {}

  public static getInstance(): BigModelAPIService {
    if (!BigModelAPIService.instance) {
      BigModelAPIService.instance = new BigModelAPIService();
    }
    return BigModelAPIService.instance;
  }

  public async generateFormula(prompt: string): Promise<Formula> {
    const apiKey = await BigModelRepository.getInstance().getApiKey();
    const modelName = await BigModelRepository.getInstance().getModelName();

    if (!apiKey || apiKey === "YOUR_API_KEY_HERE") {
      throw new Error("API Key not configured");
    }

    const httpRequest = http.createHttp();
    const url = "https://open.bigmodel.cn/api/paas/v4/chat/completions";

    const messages: Record<string, string>[] = [
      {
        'role': "system",
        'content': PromptConstants.systemPrompt
      },
      {
        'role': "user",
        'content': PromptConstants.userPrompt + "\n\n" + prompt
      }
    ];

    const requestBody: Record<string, Object> = {
      'model': modelName,
      'messages': messages,
      'top_p': 0.95,
      'temperature': 0.6,
      'max_tokens': 4096, // Adjusted, iOS used 16384 but 4096 is often safer for basic tier
      'stream': false
    };

    try {
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Network, `Sending request to BigModel: ${modelName}`);
      AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Network, `Prompt sent: ${prompt.substring(0, 100)}...`);

      const response = await httpRequest.request(url, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${apiKey}`
        },
        extraData: JSON.stringify(requestBody),
        readTimeout: 60000,
        connectTimeout: 60000
      });

      if (response.responseCode !== 200) {
        throw new Error(`HTTP Error: ${response.responseCode} - ${JSON.stringify(response.result)}`);
      }

      const result = JSON.parse(response.result as string) as Record<string, Object>;
      let content = '';
      const choices = result['choices'] as Record<string, Object>[];
      if (choices && choices.length > 0) {
        const firstChoice = choices[0];
        const message = firstChoice['message'] as Record<string, Object>;
        if (message) {
          content = message['content'] as string;
        }
      }

      if (!content) {
        throw new Error("Empty content in response");
      }

      AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Network, `Received content length: ${content.length}`);
      AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Network, `Raw content preview: ${content.substring(0, 200)}...`);

      // Parse Content (Strip Markdown)
      const jsonString = this.extractJson(content);
      AppLogger.getInstance().log(LogLevel.Debug, LogCategory.Network, `Extracted JSON string preview: ${jsonString.substring(0, 200)}...`);
      
      const formulaData = JSON.parse(jsonString) as Record<string, Object>;
      
      AppLogger.getInstance().log(LogLevel.Info, LogCategory.Formula, `Successfully parsed JSON from BigModel response. Calling Formula.fromJson...`);
      return Formula.fromJson(formulaData);

    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Network, `API Call Failed: ${JSON.stringify(err)}`);
      throw new Error(`API Call Failed: ${JSON.stringify(err)}`);
    } finally {
      httpRequest.destroy();
    }
  }

  private extractJson(content: string): string {
    // 尝试提取 ```json ... ``` 或 ``` ... ``` 包裹的内容
    const jsonBlockRegex = /```(?:json)?\s*([\s\S]*?)\s*```/i;
    const match = content.match(jsonBlockRegex);
    if (match && match[1]) {
      return match[1];
    }
    // 如果没有代码块，尝试寻找第一个 { 和最后一个 }
    const firstBrace = content.indexOf('{');
    const lastBrace = content.lastIndexOf('}');
    if (firstBrace !== -1 && lastBrace !== -1 && lastBrace > firstBrace) {
      return content.substring(firstBrace, lastBrace + 1);
    }
    return content;
  }
}
