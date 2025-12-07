import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { DatabaseService } from '../services/DatabaseService';
import { BigModelRepository } from '../services/BigModelRepository';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');

    // Initialize Database
    DatabaseService.getInstance().init(this.context);
    // Initialize BigModelRepository context for secure storage
    BigModelRepository.getInstance().setContext(this.context);
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 1. 获取主窗口
    let windowClass: window.Window = windowStage.getMainWindowSync();
    
    // 2. 设置全屏布局 (沉浸式)
    windowClass.setWindowLayoutFullScreen(true).then(() => {
       hilog.info(DOMAIN, 'testTag', 'Succeeded in setting the window layout to full-screen mode.');
    }).catch((err: Error) => {
       hilog.error(DOMAIN, 'testTag', 'Failed to set the window layout to full-screen mode. Cause:' + JSON.stringify(err));
    });

    // 3. 获取状态栏高度并存储 (可选，供 UI 组件动态适配)
    let statusBarHeight = windowClass.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height;
    AppStorage.setOrCreate('statusBarHeight', statusBarHeight);
    hilog.info(DOMAIN, 'testTag', `Status bar height: ${statusBarHeight}`);

    // 4. 监听窗口尺寸变化 (可选)
    windowClass.on('avoidAreaChange', (data) => {
      if (data.type === window.AvoidAreaType.TYPE_SYSTEM) {
        let newStatusBarHeight = data.area.topRect.height;
        AppStorage.setOrCreate('statusBarHeight', newStatusBarHeight);
        hilog.info(DOMAIN, 'testTag', `Status bar height changed: ${newStatusBarHeight}`);
      }
    });

    windowStage.loadContent('pages/MainTabPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}