import huks from '@ohos.security.huks';
import common from '@ohos.app.ability.common';
import preferences from '@ohos.data.preferences';
import util from '@ohos.util';
import { AppLogger, LogCategory, LogLevel } from '../utils/AppLogger';

const PREF_NAME = 'secure_config';
const PREF_KEY_API_KEY = 'api_key_enc';
const PREF_KEY_MODEL_NAME = 'model_name_enc';
const KEY_ALIAS = 'big_model_encryption_key';

// 默认值 - 仅用于首次初始化时的自动注入，注入后即加密存储
const INITIAL_API_KEY = "8946f316485cc465bd418d136c0c2f62.AxhSJAxchC05mffW";
const INITIAL_MODEL_NAME = "glm-4-flash-250414";

interface EncryptedData {
  iv: number[];
  cipherText: number[];
}

export class BigModelRepository {
  private static instance: BigModelRepository;
  private context: common.UIAbilityContext | null = null;
  private cachedApiKey: string = "";
  private cachedModelName: string = "";
  private isInitialized: boolean = false;

  private constructor() {}

  public static getInstance(): BigModelRepository {
    if (!BigModelRepository.instance) {
      BigModelRepository.instance = new BigModelRepository();
    }
    return BigModelRepository.instance;
  }

  public setContext(context: common.UIAbilityContext) {
    this.context = context;
  }

  /**
   * 获取 API Key (支持异步加载)
   */
  public async getApiKey(): Promise<string> {
    if (this.cachedApiKey) {
      return this.cachedApiKey;
    }
    await this.initOrLoad();
    return this.cachedApiKey;
  }

  /**
   * 获取 Model Name (支持异步加载)
   */
  public async getModelName(): Promise<string> {
    if (this.cachedModelName) {
      return this.cachedModelName;
    }
    await this.initOrLoad();
    return this.cachedModelName;
  }

  /**
   * 初始化或加载密钥
   */
  private async initOrLoad() {
    if (this.isInitialized) return;
    if (!this.context) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, 'Context not set for BigModelRepository');
      return;
    }

    try {
      const pref = await preferences.getPreferences(this.context, PREF_NAME);
      const hasKey = await pref.has(PREF_KEY_API_KEY);

      if (!hasKey) {
        AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, 'Initializing secure storage with default keys');
        // 1. 确保 HUKS 密钥存在
        await this.generateKeyIfNotExist();

        // 2. 加密并存储
        const encApiKey = await this.encrypt(INITIAL_API_KEY);
        const encModelName = await this.encrypt(INITIAL_MODEL_NAME);

        await pref.put(PREF_KEY_API_KEY, JSON.stringify(encApiKey));
        await pref.put(PREF_KEY_MODEL_NAME, JSON.stringify(encModelName));
        await pref.flush();

        this.cachedApiKey = INITIAL_API_KEY;
        this.cachedModelName = INITIAL_MODEL_NAME;
      } else {
        AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, 'Loading keys from secure storage');
        const apiKeyJson = await pref.get(PREF_KEY_API_KEY, '') as string;
        const modelNameJson = await pref.get(PREF_KEY_MODEL_NAME, '') as string;

        if (apiKeyJson && modelNameJson) {
          const encApiKey = JSON.parse(apiKeyJson) as EncryptedData;
          const encModelName = JSON.parse(modelNameJson) as EncryptedData;

          this.cachedApiKey = await this.decrypt(encApiKey);
          this.cachedModelName = await this.decrypt(encModelName);
        }
      }
      this.isInitialized = true;
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Secure storage init failed: ${JSON.stringify(err)}`);
      // Fallback to default if catastrophic failure (optional, but keeps app running)
      this.cachedApiKey = INITIAL_API_KEY;
      this.cachedModelName = INITIAL_MODEL_NAME;
    }
  }

  // MARK: - HUKS Operations

  private async generateKeyIfNotExist() {
    const keyAlias = KEY_ALIAS;
    const options: huks.HuksOptions = {
      properties: [
        { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
        { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_256 },
        { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT },
        { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
        { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE }
      ]
    };

    try {
      const isKeyExist: boolean = await huks.hasKeyItem(keyAlias, options);
      if (!isKeyExist) {
        AppLogger.getInstance().log(LogLevel.Info, LogCategory.Database, 'Generating new HUKS key');
        await huks.generateKeyItem(keyAlias, options);
      }
    } catch (err) {
      AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `HUKS Key Gen Failed: ${JSON.stringify(err)}`);
      throw new Error(`HUKS Key Gen Failed: ${JSON.stringify(err)}`);
    }
  }

  private async encrypt(plainText: string): Promise<EncryptedData> {
    const keyAlias = KEY_ALIAS;
    
    // We need to generate a random Nonce (12 bytes usually).
    const nonce = this.generateRandomNonce();
    
    const initOptions: huks.HuksOptions = {
      properties: [
        { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
        { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT },
        { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
        { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
        { tag: huks.HuksTag.HUKS_TAG_NONCE, value: nonce }
      ]
    };

    let sessionHandle: huks.HuksSessionHandle;
    try {
      sessionHandle = await huks.initSession(keyAlias, initOptions);
    } catch (e) {
       // Try regenerating key if init fails (e.g. key corrupted)
       AppLogger.getInstance().log(LogLevel.Error, LogCategory.Database, `Init session failed, regenerating key: ${JSON.stringify(e)}`);
       await this.generateKeyIfNotExist(); // actually should delete and regen
       sessionHandle = await huks.initSession(keyAlias, initOptions);
    }
    
    const plainBytes = this.stringToUint8Array(plainText);
    // Update (optional if data is small, can just Finish)
    // Finish
    const finishOptions: huks.HuksOptions = {
      inData: plainBytes
    };
    
    const result = await huks.finishSession(sessionHandle.handle, finishOptions);
    
    return {
      iv: Array.from(nonce),
      cipherText: Array.from(result.outData!)
    };
  }

  private async decrypt(data: EncryptedData): Promise<string> {
    const keyAlias = KEY_ALIAS;
    const nonce = new Uint8Array(data.iv);
    const cipherBytes = new Uint8Array(data.cipherText);

    const initOptions: huks.HuksOptions = {
      properties: [
        { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES },
        { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT },
        { tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM },
        { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE },
        { tag: huks.HuksTag.HUKS_TAG_NONCE, value: nonce }
      ]
    };

    const sessionHandle = await huks.initSession(keyAlias, initOptions);
    
    const finishOptions: huks.HuksOptions = {
      inData: cipherBytes
    };
    
    const result = await huks.finishSession(sessionHandle.handle, finishOptions);
    return this.uint8ArrayToString(result.outData!);
  }

  // MARK: - Helpers

  private generateRandomNonce(): Uint8Array {
    const nonce = new Uint8Array(12); // 96 bits for GCM
    // Simple random for demo, ideally use crypto random
    for (let i = 0; i < 12; i++) {
      nonce[i] = Math.floor(Math.random() * 256);
    }
    return nonce;
  }

  private generateNonce(): string {
    return Math.random().toString(36).substring(2, 15);
  }

  private stringToUint8Array(str: string): Uint8Array {
    let arr = new Uint8Array(str.length);
    for (let i = 0; i < str.length; i++) {
      arr[i] = str.charCodeAt(i);
    }
    return arr;
  }

  private uint8ArrayToString(arr: Uint8Array): string {
    let str = '';
    for (let i = 0; i < arr.length; i++) {
      str += String.fromCharCode(arr[i]);
    }
    return str;
  }
}
