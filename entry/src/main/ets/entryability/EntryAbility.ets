import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { window, KeyboardAvoidMode } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
  }

  onDestroy(): void {
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    try {
      const mainWindow = windowStage.getMainWindowSync();
      if (mainWindow) {
        // Immersive fullscreen: extend window under status bar & navigation bar
        mainWindow.setWindowLayoutFullScreen(true);

        // Set status bar content to dark (for light backgrounds in our app)
        mainWindow.setWindowSystemBarProperties({
          statusBarContentColor: '#000000'
        });

        const uiContext = mainWindow.getUIContext();
        uiContext.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET_WITH_CARET);
      }
    } catch (e) {
      console.error(`Window setup failed: ${e instanceof Error ? e.message : String(e)}`);
    }

    windowStage.loadContent('pages/Index', (err) => {
      if (err) {
        console.error(`Failed to load content: ${JSON.stringify(err)}`);
        return;
      }
    });
  }

  onWindowStageDestroy(): void {
  }

  onForeground(): void {
  }

  onBackground(): void {
  }
}
