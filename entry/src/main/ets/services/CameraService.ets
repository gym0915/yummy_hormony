import { abilityAccessCtrl, common, Permissions, bundleManager } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { AppLogger, LogCategory } from '../utils/AppLogger';
import { BusinessError } from '@kit.BasicServicesKit';

export class CameraService {
  private static instance: CameraService;

  private constructor() {}

  public static getInstance(): CameraService {
    if (!CameraService.instance) {
      CameraService.instance = new CameraService();
    }
    return CameraService.instance;
  }

  /**
   * 检查相机权限
   */
  async checkCameraPermission(): Promise<boolean> {
    let atManager = abilityAccessCtrl.createAtManager();
    let tokenID: number = 0;

    try {
      let bundleInfo: bundleManager.BundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
      let appInfo: bundleManager.ApplicationInfo = bundleInfo.appInfo;
      tokenID = appInfo.accessTokenId;
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`getBundleInfoForSelf failed, code is ${error.code}, message is ${error.message}`, LogCategory.Camera);
      return false;
    }

    try {
      let grantStatus = await atManager.checkAccessToken(tokenID, 'ohos.permission.CAMERA');
      return grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`checkAccessToken failed, code is ${error.code}, message is ${error.message}`, LogCategory.Camera);
      return false;
    }
  }

  /**
   * 请求相机权限
   */
  async requestCameraPermission(context: common.UIAbilityContext): Promise<boolean> {
    let atManager = abilityAccessCtrl.createAtManager();
    try {
      let data = await atManager.requestPermissionsFromUser(context, ['ohos.permission.CAMERA']);
      let grantStatus: Array<number> = data.authResults;
      let length: number = grantStatus.length;
      for (let i = 0; i < length; i++) {
        if (grantStatus[i] === 0) {
          // 用户授权，可以继续访问目标操作
          AppLogger.info('Camera permission granted', LogCategory.Camera);
          return true;
        }
      }
      AppLogger.warn('Camera permission denied', LogCategory.Camera);
      return false;
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`requestPermissionsFromUser failed, code is ${error.code}, message is ${error.message}`, LogCategory.Camera);
      return false;
    }
  }

  /**
   * 保存图片到应用沙箱
   * @param context 上下文
   * @param imageBuffer 图片数据
   * @param fileName 文件名
   * @returns 相对路径 (例如: images/xxx.jpg)
   */
  async saveImageToSandbox(context: common.Context, imageBuffer: ArrayBuffer, fileName: string): Promise<string> {
    try {
      let filesDir = context.filesDir;
      let imagesDir = `${filesDir}/images`;

      // 检查目录是否存在，不存在则创建
      if (!fs.accessSync(imagesDir)) {
        fs.mkdirSync(imagesDir);
      }

      let filePath = `${imagesDir}/${fileName}`;
      let file = fs.openSync(filePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      
      fs.writeSync(file.fd, imageBuffer);
      fs.closeSync(file);
      
      AppLogger.info(`Image saved to: ${filePath}`, LogCategory.Camera);
      
      return `images/${fileName}`;
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`saveImageToSandbox failed, code is ${error.code}, message is ${error.message}`, LogCategory.Camera);
      throw new Error(`saveImageToSandbox failed: ${error.message}, code: ${error.code}`);
    }
  }
}
