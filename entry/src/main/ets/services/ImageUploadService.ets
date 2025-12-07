import { Formula, FormulaState } from '../models/Formula';
import { CameraService } from './CameraService';
import { FormulaRepository } from './FormulaRepository';
import { AppLogger, LogCategory } from '../utils/AppLogger';
import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';

export class ImageUploadService {
  private static instance: ImageUploadService;
  private cameraService: CameraService;
  private formulaRepository: FormulaRepository;

  private constructor() {
    this.cameraService = CameraService.getInstance();
    this.formulaRepository = FormulaRepository.getInstance();
  }

  public static getInstance(): ImageUploadService {
    if (!ImageUploadService.instance) {
      ImageUploadService.instance = new ImageUploadService();
    }
    return ImageUploadService.instance;
  }

  /**
   * 上传图片并更新 Formula 数据
   * @param context 上下文
   * @param formula 菜谱对象
   * @param imageBuffer 图片数据
   * @returns 更新后的 Formula
   */
  async uploadImageForFormula(context: common.Context, formula: Formula, imageBuffer: ArrayBuffer): Promise<Formula> {
    AppLogger.info(`开始处理封面上传 - ID: ${formula.id}, 名称: ${formula.name}`, LogCategory.Image);
    
    try {
      // 0. 压缩图片
      let finalBuffer = imageBuffer;
      try {
        AppLogger.info(`原始图片大小: ${(imageBuffer.byteLength / 1024).toFixed(2)} KB`, LogCategory.Image);
        finalBuffer = await this.compressImage(imageBuffer);
        AppLogger.info(`压缩后图片大小: ${(finalBuffer.byteLength / 1024).toFixed(2)} KB`, LogCategory.Image);
      } catch (compressErr) {
        AppLogger.error(`图片压缩失败，将使用原图: ${JSON.stringify(compressErr)}`, LogCategory.Image);
        // 压缩失败不阻断流程，使用原图
      }

      // 1. 生成唯一的文件名
      let fileName = this.generateFileName(formula);
      AppLogger.debug(`生成文件名: ${fileName}`, LogCategory.Image);

      // 2. 保存图片到应用沙箱
      AppLogger.info('开始保存图片到本地文件系统...', LogCategory.Image);
      let imagePath = await this.cameraService.saveImageToSandbox(context, finalBuffer, fileName);
      AppLogger.info(`图片保存成功 - 路径: ${imagePath}`, LogCategory.Image);

      // 3. 更新 Formula 数据
      // 注意: 在 ArkTS 中对象传递通常是引用，但为了安全起见，我们应该确保更新的是对象副本或直接修改属性
      // 这里直接修改传入的对象属性
      formula.imgpath = imagePath;
      formula.state = FormulaState.finish;

      AppLogger.info(`状态变更 ${formula.id} - ${formula.name}: upload -> finish`, LogCategory.Image);

      // 4. 保存到数据库
      AppLogger.info('保存更新到数据库...', LogCategory.Image);
      await this.formulaRepository.update(formula);

      AppLogger.info(`封面上传完成 - ID: ${formula.id}, 名称: ${formula.name}`, LogCategory.Image);
      return formula;

    } catch (err) {
      AppLogger.error(`上传失败 - ID: ${formula.id}, 错误: ${JSON.stringify(err)}`, LogCategory.Image);
      
      // 将状态设置为错误
      formula.state = FormulaState.error;
      await this.formulaRepository.update(formula);
      
      throw new Error(`Image upload failed: ${JSON.stringify(err)}`);
    }
  }

  private async compressImage(buffer: ArrayBuffer): Promise<ArrayBuffer> {
    let imageSource: image.ImageSource | undefined = undefined;
    let imagePacker: image.ImagePacker | undefined = undefined;
    
    try {
      imageSource = image.createImageSource(buffer);
      imagePacker = image.createImagePacker();
      
      let packingOptions: image.PackingOption = { 
        format: "image/jpeg", 
        quality: 70 
      };
      
      let packedBuffer = await imagePacker.packing(imageSource, packingOptions);
      return packedBuffer;
    } finally {
      if (imageSource) {
        imageSource.release();
      }
      if (imagePacker) {
        imagePacker.release();
      }
    }
  }

  private generateFileName(formula: Formula): string {
    let timestamp = new Date().getTime();
    return `formula_${formula.id}_${timestamp}.jpg`;
  }
}
