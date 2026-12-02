import { HomeOption, ModuleOption } from '../viewmodel/LedgerPresentation';
import { WorkspaceViewModel } from '../viewmodel/WorkspaceViewModel';

const INK: string = '#22252B';
const ACCENT: string = '#303642';
const MUTED: string = '#565E69';
const ACTION_SURFACE: string = '#E8EBF1';

@ComponentV2
export struct ModulePicker {
  @Require @Param model: WorkspaceViewModel;
  @Event onDone: () => void = () => {};
  @Local private moduleName: string = '';

  build() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.model.error) {
          Text(this.model.error).fontColor('#9A2626').fontSize(14).width('100%')
        }
        ForEach(this.model.availableModules(), (item: ModuleOption) => {
          Row({ space: 12 }) {
            Text(item.label).fontSize(16).fontColor(INK).layoutWeight(1)
            if (this.model.active === item.id) {
              Text('当前模块').fontSize(12).fontColor(ACCENT)
            } else {
              Text('›').fontSize(20).fontColor(MUTED).accessibilityLevel('no')
            }
          }
          .width('100%')
          .padding(15)
          .borderRadius(15)
          .backgroundColor('#FFFFFF')
          .enabled(!this.model.busy)
          .onClick(async () => {
            if (await this.model.chooseModule(item.id)) {
              this.onDone();
            }
          })
        }, (item: ModuleOption) => item.id)
        Row({ space: 8 }) {
          TextInput({ placeholder: '新模块名称', text: this.moduleName })
            .layoutWeight(1)
            .maxLength(24)
            .height(46)
            .backgroundColor('#FFFFFF')
            .accessibilityText('新模块名称')
            .onChange((value: string) => { this.moduleName = value; })
          Button('新建').height(46).backgroundColor(ACCENT).enabled(!this.model.busy)
            .onClick(async () => {
              if (await this.model.addModule(this.moduleName)) {
                this.onDone();
              }
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
    }
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
  }
}

@ComponentV2
export struct HomeCardSettings {
  @Require @Param model: WorkspaceViewModel;

  build() {
    List({ space: 9 }) {
      if (this.model.error) {
        ListItem() {
          Text(this.model.error).fontColor('#9A2626').fontSize(14).width('100%')
        }
      }
      Repeat<HomeOption>(this.model.options())
        .each((option: RepeatItem<HomeOption>) => {
          ListItem() {
            Row({ space: 10 }) {
              Column({ space: 4 }) {
                Text(option.item.label).fontSize(15).fontColor(INK)
                Text(option.item.moduleName).fontSize(12).fontColor(MUTED)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: option.item.enabled })
                .accessibilityText(option.item.moduleName + ' ' + option.item.label)
                .selectedColor(ACCENT)
                .enabled(!this.model.busy)
                .onChange((value: boolean) => {
                  if (value !== option.item.enabled) {
                    this.model.toggleCard(option.item.module, option.item.kind);
                  }
                })
            }
            .width('100%')
            .padding(13)
            .backgroundColor('#FFFFFF')
            .borderRadius(14)
          }
        })
        .key((option: HomeOption) => option.id)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 14 })
  }
}

@ComponentV2
export struct WorkspaceActions {
  @Param busy: boolean = false;
  @Event onAddRecord: () => void = () => {};
  @Event onOpenOnline: () => void = () => {};

  build() {
    Column({ space: 10 }) {
      Button('＋ 记一笔', { type: ButtonType.Normal })
        .height(46).width('100%').borderRadius(12).fontSize(15)
        .fontColor('#FFFFFF').backgroundColor(ACCENT)
        .enabled(!this.busy)
        .onClick(() => this.onAddRecord())
      Row({ space: 12 }) {
        Column({ space: 5 }) {
          Text('线上记录台').fontSize(16).fontWeight(FontWeight.Medium).fontColor(INK)
          Text('使用 ChatGPT 账号查看云端记录').fontSize(12).fontColor(MUTED)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Button('打开网页', { type: ButtonType.Normal })
          .height(42).fontSize(13).borderRadius(12).fontColor(ACCENT).backgroundColor(ACTION_SURFACE)
          .onClick(() => this.onOpenOnline())
      }
      .width('100%')
      .padding(14)
      .backgroundColor('#FFFFFF')
      .borderRadius(14)
    }
    .width('100%')
    .height('100%')
    .padding(15)
  }
}
