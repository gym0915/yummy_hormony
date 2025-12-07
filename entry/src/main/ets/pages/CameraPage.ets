import { camera } from '@kit.CameraKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { AppLogger, LogCategory } from '../utils/AppLogger';
import { Formula } from '../models/Formula';
import { ImageUploadService } from '../services/ImageUploadService';
import { CameraService } from '../services/CameraService';

@Entry
@Component
struct CameraPage {
  @State formula: Formula | undefined = undefined;
  
  private surfaceId: string = '';
  private mXComponentController: XComponentController = new XComponentController();
  private cameraManager: camera.CameraManager | undefined = undefined;
  private cameraInput: camera.CameraInput | undefined = undefined;
  private previewOutput: camera.PreviewOutput | undefined = undefined;
  private photoOutput: camera.PhotoOutput | undefined = undefined;
  private captureSession: camera.PhotoSession | undefined = undefined;

  aboutToAppear() {
    let params = router.getParams() as Record<string, Object>;
    if (params && params['formula']) {
      this.formula = params['formula'] as Formula;
      AppLogger.info(`Camera opened for formula: ${this.formula.id}`, LogCategory.Camera);
    } else {
      AppLogger.error('No formula passed to CameraPage', LogCategory.Camera);
    }
  }

  onPageShow() {
    // Camera initialization is triggered by XComponent.onLoad
  }

  onPageHide() {
    this.releaseCamera();
  }

  async initCamera() {
    if (!this.surfaceId) {
      AppLogger.warn('SurfaceID is empty', LogCategory.Camera);
      return;
    }
    
    let context = getContext(this) as common.UIAbilityContext;

    // Check permission
    let granted = await CameraService.getInstance().checkCameraPermission();
    if (!granted) {
      granted = await CameraService.getInstance().requestCameraPermission(context);
    }
    
    if (!granted) {
      AppLogger.error('Camera permission denied', LogCategory.Camera);
      // TODO: Show permission denied dialog
      return;
    }

    try {
      this.cameraManager = camera.getCameraManager(context);
      let cameras = this.cameraManager.getSupportedCameras();
      if (cameras.length === 0) {
        AppLogger.error('No cameras found', LogCategory.Camera);
        return;
      }

      // Use the back camera (usually index 0)
      let cameraDevice = cameras[0]; 
      
      // Create Input
      this.cameraInput = this.cameraManager.createCameraInput(cameraDevice);
      await this.cameraInput.open();

      // Create Preview Output
      let profiles = this.cameraManager.getSupportedOutputCapability(cameraDevice, camera.SceneMode.NORMAL_PHOTO).previewProfiles;
      let previewProfile = this.selectBestProfile(profiles);
      this.previewOutput = this.cameraManager.createPreviewOutput(previewProfile, this.surfaceId);

      // Create Photo Output
      let photoProfiles = this.cameraManager.getSupportedOutputCapability(cameraDevice, camera.SceneMode.NORMAL_PHOTO).photoProfiles;
      let photoProfile = this.selectBestProfile(photoProfiles);
      this.photoOutput = this.cameraManager.createPhotoOutput(photoProfile);

      // Register photo available callback
      this.photoOutput.on('photoAvailable', (err: BusinessError, photo: camera.Photo) => {
        if (err) {
          AppLogger.error(`Photo available error: ${err.code}`, LogCategory.Camera);
          return;
        }
        this.handlePhotoCapture(photo);
      });

      // Create Session
      this.captureSession = this.cameraManager.createSession(camera.SceneMode.NORMAL_PHOTO) as camera.PhotoSession;
      
      this.captureSession.beginConfig();
      this.captureSession.addInput(this.cameraInput);
      this.captureSession.addOutput(this.previewOutput);
      this.captureSession.addOutput(this.photoOutput);
      await this.captureSession.commitConfig();
      await this.captureSession.start();

      AppLogger.info('Camera started successfully', LogCategory.Camera);

    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`Camera init failed: ${error.code} ${error.message}`, LogCategory.Camera);
    }
  }

  async handlePhotoCapture(photo: camera.Photo) {
    if (!this.formula) {
      photo.release();
      return;
    }

    try {
      let imageObj = photo.main;
      let component = await imageObj.getComponent(image.ComponentType.JPEG);
      let buffer = component.byteBuffer;

      AppLogger.info('Photo captured, saving...', LogCategory.Camera);
      
      await ImageUploadService.getInstance().uploadImageForFormula(getContext(this), this.formula, buffer);
      
      AppLogger.info('Image uploaded successfully', LogCategory.Camera);
      
      // Release resources
      imageObj.release();
      photo.release();

      // Return to previous page
      router.back();

    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`Save photo failed: ${error.code} ${error.message}`, LogCategory.Camera);
      photo.release();
    }
  }

  async takePhoto() {
    if (!this.photoOutput || !this.captureSession) return;

    try {
      let photoCaptureSetting: camera.PhotoCaptureSetting = {
        quality: camera.QualityLevel.QUALITY_LEVEL_HIGH,
        rotation: camera.ImageRotation.ROTATION_0
      };

      await this.photoOutput.capture(photoCaptureSetting);

    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`Capture failed: ${error.code} ${error.message}`, LogCategory.Camera);
    }
  }

  async releaseCamera() {
    try {
      if (this.captureSession) {
        await this.captureSession.stop();
        await this.captureSession.release();
        this.captureSession = undefined;
      }
      if (this.cameraInput) {
        await this.cameraInput.close();
        this.cameraInput = undefined;
      }
      if (this.previewOutput) {
        await this.previewOutput.release();
        this.previewOutput = undefined;
      }
      if (this.photoOutput) {
        await this.photoOutput.release();
        this.photoOutput = undefined;
      }
    } catch (err) {
      AppLogger.error(`Release camera failed`, LogCategory.Camera);
    }
  }

  private selectBestProfile(profiles: camera.Profile[]): camera.Profile {
    let targetRatio = 4.0 / 3.0; // Standard photo aspect ratio
    
    // Filter profiles that match the target ratio (with small tolerance)
    let ratioMatchedProfiles = profiles.filter(p => {
      let ratio = p.size.width / p.size.height;
      return Math.abs(ratio - targetRatio) < 0.05;
    });

    if (ratioMatchedProfiles.length > 0) {
      // Sort by resolution (descending) and pick the highest resolution
      ratioMatchedProfiles.sort((a, b) => (b.size.width * b.size.height) - (a.size.width * a.size.height));
      return ratioMatchedProfiles[0];
    }

    // Fallback: if no 4:3 profile found, return the first one (usually highest resolution)
    return profiles[0];
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      XComponent({
        id: 'cameraPreview',
        type: XComponentType.SURFACE,
        controller: this.mXComponentController
      })
      .onLoad(() => {
        this.surfaceId = this.mXComponentController.getXComponentSurfaceId();
        this.initCamera();
      })
      .width('100%')
      .height('100%')

      // Controls
      Row() {
        // Cancel
        Button('取消')
          .onClick(() => {
            router.back();
          })
          .backgroundColor(Color.Transparent)
          .fontColor(Color.White)
          .fontSize(18)
        
        // Shutter
        Button()
          .width(80)
          .height(80)
          .borderRadius(40)
          .backgroundColor(Color.White)
          .onClick(() => {
            this.takePhoto();
          })
          .margin({ left: 40, right: 40 })
          .border({ width: 4, color: Color.Gray })

        // Placeholder for symmetry
        Button('     ')
          .backgroundColor(Color.Transparent)
          .visibility(Visibility.Hidden)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ bottom: 50 })
      .backgroundColor('#40000000') // Semi-transparent background for controls
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
  }
}
