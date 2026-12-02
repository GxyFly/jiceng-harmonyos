import { common } from '@kit.AbilityKit';
import { WorkspaceViewModel } from '../viewmodel/WorkspaceViewModel';
import { LedgerShell } from '../views/LedgerShell';

const ONLINE_URL: string = 'https://jiceng-record-studio-ux.naturalsparrow16.chatgpt.site/';

@Entry
@ComponentV2
struct Index {
  @Local private model: WorkspaceViewModel | undefined = undefined;
  private context: common.UIAbilityContext | undefined = undefined;

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.model = WorkspaceViewModel.create(this.context);
    this.model.load();
  }

  private async openOnline(): Promise<void> {
    try {
      await this.context?.startAbility({
        action: 'ohos.want.action.viewData',
        uri: ONLINE_URL,
        entities: ['entity.system.browsable']
      });
    } catch (_) {
      this.getUIContext().getPromptAction().showToast({ message: '无法打开系统浏览器。' });
    }
  }

  build() {
    if (this.model) {
      LedgerShell({ model: this.model, onOpenOnline: () => { this.openOnline(); } })
    } else {
      Column().width('100%').height('100%').backgroundColor('#F3F6FA')
    }
  }
}
