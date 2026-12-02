import { WorkspaceViewModel } from '../viewmodel/WorkspaceViewModel';
import { HomeOption, ModuleOption } from '../viewmodel/LedgerPresentation';
import { RecordDraft } from '../viewmodel/RecordDraft';
import { LedgerCards } from './LedgerCards';
import { LedgerDetails } from './LedgerDetails';
import { LedgerTabBar } from './LedgerTabBar';
import { LedgerMenuSelect } from './LedgerMenuSelect';
import { RecordEditor } from './RecordEditor';

const INK: string = '#22252B';
const ACCENT: string = '#303642';
const SURFACE: string = '#F6F7F9';
const MUTED: string = '#565E69';
const BORDER: string = '#D9DDE5';
const SELECTED_TAB: string = '#E8EBF1';

@ComponentV2
export struct LedgerShell {
  @Require @Param model: WorkspaceViewModel;
  @Event onOpenOnline: () => void = () => {};
  @Local private tab: number = 0;
  @Local private moduleName: string = '';
  @Local private editorVisible: boolean = false;
  private path: NavPathStack = new NavPathStack();
  private tabsController: TabsController = new TabsController();

  private open(name: string): void {
    this.model.clearMessages();
    this.path.pushPathByName(name, null);
  }

  private async openRecord(module: string, id: string): Promise<void> {
    if (await this.model.chooseModule(module)) {
      this.model.beginRecord('monthly', id);
      this.editorVisible = true;
    }
  }

  private async showModule(module: string, tab: number = 1): Promise<void> {
    if (await this.model.chooseModule(module)) {
      this.tabsController.changeIndex(tab);
    }
  }

  private addRecord(): void {
    this.model.beginRecord();
    this.editorVisible = true;
  }

  private async addBonus(): Promise<void> {
    if (await this.model.chooseModule('salary')) {
      this.model.beginRecord('bonus');
      this.editorVisible = true;
    }
  }

  private statsYears(): string[] {
    return this.model.availableYears(this.model.active).map((year: number) => year + ' 年');
  }

  private async submit(draft: RecordDraft): Promise<void> {
    if (await this.model.submit(draft)) {
      this.editorVisible = false;
    }
  }

  private async deleteRecord(): Promise<void> {
    const id = this.model.draft.id;
    if (!id || this.model.busy) {
      return;
    }
    try {
      const result = await this.getUIContext().getPromptAction().showDialog({
        title: '删除记录',
        message: '确认删除这条记录？',
        buttons: [{ text: '取消', color: MUTED }, { text: '删除', color: '#A63535' }]
      });
      if (result.index === 1 && await this.model.removeRecord(id)) {
        this.editorVisible = false;
      }
    } catch (_) {
      return;
    }
  }

  @Builder
  private brand() {
    Row({ space: 10 }) {
      Stack() {
        Row().width(14).height(14).borderRadius(4).backgroundColor('#33B9C2D0')
          .border({ width: 1, color: '#F2F5FB', radius: 4 })
          .rotate({ angle: 45 }).translate({ y: 3 })
        Row().width(14).height(14).borderRadius(4).backgroundColor('#44D4DCE8')
          .border({ width: 1, color: '#F2F5FB', radius: 4 })
          .rotate({ angle: 45 }).translate({ y: -3 })
      }
      .width(32).height(32).borderRadius(11).backgroundColor('#343B46')
      .shadow({ radius: 5, color: '#29343B46', offsetY: 3 })
      .accessibilityLevel('no')
      Column({ space: 2 }) {
        Text('集层').fontSize(16).fontWeight(FontWeight.Bold).fontColor(INK)
        Text('记录台').fontSize(9).fontColor(MUTED)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .height(44)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private titleBar() {
    Row({ space: 4 }) {
      if (this.tab === 0) {
        this.brand()
      } else {
        Button('☷  ' + this.model.activeName + '  ⌄', { type: ButtonType.Normal })
          .height(42)
          .constraintSize({ maxWidth: 146 })
          .labelStyle({ maxLines: 1, overflow: TextOverflow.Ellipsis })
          .padding({ left: 12, right: 12 })
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(INK)
          .border({ width: 1, color: BORDER, radius: 12 })
          .borderRadius(12)
          .backgroundColor('#FFFFFF')
          .accessibilityDescription('切换记录模块')
          .enabled(!this.model.busy)
          .onClick(() => { this.moduleName = ''; this.open('modules'); })
      }
      Blank()
      if (this.tab === 0) {
        Button('＋ 管理卡片', { type: ButtonType.Normal })
          .width(94)
          .height(44)
          .padding(4)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(INK)
          .border({ width: 1, color: BORDER, radius: 12 })
          .borderRadius(12)
          .backgroundColor('#FFFFFF')
          .enabled(!this.model.busy)
          .onClick(() => this.open('cards'))
      } else {
        Button('＋ 记一笔', { type: ButtonType.Normal })
          .width(87)
          .height(44)
          .padding({ left: 12, right: 12 })
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .borderRadius(12)
          .backgroundColor('#323844')
          .enabled(!this.model.busy)
          .onClick(() => this.addRecord())
      }
      Button('◎', { type: ButtonType.Normal })
        .width(40)
        .height(44)
        .padding(0)
        .fontSize(18)
        .fontColor(MUTED)
        .border({ width: 1, color: BORDER, radius: 12 })
        .borderRadius(12)
        .backgroundColor('#FFFFFF')
        .accessibilityText('记录台选项')
        .onClick(() => this.open('options'))
    }
    .height(58)
    .padding({ left: 15, right: 15 })
    .width('100%')
    .backgroundColor('#FCFDFF')
    .border({ width: { bottom: 1 }, color: BORDER })
  }

  @Builder
  private statsHeader() {
    Row({ space: 12 }) {
      Text('统计').fontSize(25).fontWeight(FontWeight.Bold).fontColor(INK).layoutWeight(1)
      ForEach([this.model.presentationRevision], () => {
        LedgerMenuSelect({
          label: '统计年份',
          value: this.model.getPeriod(this.model.active).year + ' 年',
          options: this.statsYears(),
          controlWidth: 91,
          onSelect: (index: number) => {
            this.model.selectYear(this.model.active, this.model.availableYears(this.model.active)[index]);
          }
        })
      }, (revision: number) => revision.toString())
    }
    .width('100%')
    .height(44)
    .margin({ bottom: 2 })
  }

  @Builder
  private tabs() {
    Column() {
      this.titleBar()
      Tabs({ barPosition: BarPosition.End, index: this.tab, controller: this.tabsController }) {
        TabContent() {
          LedgerCards({
            model: this.model, presentationRevision: this.model.presentationRevision, cards: this.model.homeCards(),
            onOpenRecord: (module: string, id: string) => { this.openRecord(module, id); },
            onOpenModule: (module: string) => { this.showModule(module); },
            onShowRecords: (module: string) => { this.showModule(module, 2); },
            onAddCard: () => this.open('cards'),
            onAddBonus: () => { this.addBonus(); }
          })
        }
        TabContent() {
          LedgerCards({
            model: this.model, presentationRevision: this.model.presentationRevision, cards: this.model.overviewCards(),
            onOpenRecord: (module: string, id: string) => { this.openRecord(module, id); },
            onShowRecords: (module: string) => { this.showModule(module, 2); }
          })
        }
        TabContent() {
          LedgerDetails({ model: this.model, onEdit: (id: string) => { this.openRecord(this.model.active, id); } })
        }
        TabContent() {
          LedgerCards({
            model: this.model, presentationRevision: this.model.presentationRevision, cards: this.model.statsCards(),
            header: () => { this.statsHeader() },
            onAddBonus: () => { this.addBonus(); },
            onOpenRecord: (module: string, id: string) => { this.openRecord(module, id); }
          })
        }
      }
      .layoutWeight(1)
      .width('100%')
      .scrollable(false)
      .barHeight(0, true)
      .animationDuration(0)
      .onChange((index: number) => {
        this.tab = index;
        this.model.clearMessages();
      })
      LedgerTabBar({ selected: this.tab, onSelect: (index: number) => this.tabsController.changeIndex(index) })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
    .radialGradient({ center: ['80%', '3%'], radius: 255, colors: [['#E5E9F1', 0], [SURFACE, 1]] })
  }

  @Builder
  private messages() {
    if (this.model.error) {
      Text(this.model.error).fontColor('#9A2626').fontSize(14).width('100%')
    }
  }

  @Builder
  private modulePicker() {
    Scroll() {
      Column({ space: 12 }) {
        this.messages()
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
              this.path.pop();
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
                this.path.pop();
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

  @Builder
  private cardPicker() {
    List({ space: 9 }) {
      if (this.model.error) {
        ListItem() {
          this.messages()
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

  @Builder
  private quickActions() {
    Column({ space: 10 }) {
      Button('＋ 记一笔', { type: ButtonType.Normal })
        .height(46).width('100%').borderRadius(12).fontSize(15)
        .fontColor('#FFFFFF').backgroundColor(ACCENT)
        .enabled(!this.model.busy)
        .onClick(() => this.addRecord())
      Row({ space: 12 }) {
        Column({ space: 5 }) {
          Text('线上记录台').fontSize(16).fontWeight(FontWeight.Medium).fontColor(INK)
          Text('使用 ChatGPT 账号查看云端记录').fontSize(12).fontColor(MUTED)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Button('打开网页', { type: ButtonType.Normal })
          .height(42).fontSize(13).borderRadius(12).fontColor(ACCENT).backgroundColor(SELECTED_TAB)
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

  @Builder
  private recordSheet() {
    RecordEditor({
      draft: this.model.draft, moduleName: this.model.activeName,
      saving: this.model.busy, error: this.model.error,
      onSubmit: (draft: RecordDraft) => { this.submit(draft); },
      onClose: () => { this.editorVisible = false; },
      onDelete: () => { this.deleteRecord(); }
    })
  }

  @Builder
  private destination(name: string) {
    NavDestination() {
      if (name === 'modules') {
        this.modulePicker()
      } else if (name === 'options') {
        this.quickActions()
      } else {
        this.cardPicker()
      }
    }
    .title(name === 'modules' ? '切换模块' : name === 'options' ? '记录台选项' : '管理首页卡片')
    .backgroundColor(SURFACE)
  }

  build() {
    Navigation(this.path) {
      if (this.model.loading) {
        Column({ space: 12 }) {
          LoadingProgress().width(42).height(42).color(ACCENT)
          Text('正在读取账本').fontSize(14).fontColor(MUTED)
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else if (this.model.loadError) {
        Column({ space: 12 }) {
          Text(this.model.loadError).fontSize(15).fontColor(INK)
          Button('重试').backgroundColor(ACCENT).onClick(() => { this.model.load(); })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        this.tabs()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(SURFACE)
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.destination)
    .bindSheet($$this.editorVisible, this.recordSheet(), {
      height: this.model.draft.kind === 'travel' ? '80%' : this.model.draft.kind === 'custom' ? '48%' : '68%',
      preferType: SheetType.BOTTOM,
      showClose: false,
      dragBar: false,
      backgroundColor: '#FAFBFD',
      maskColor: '#78252B3A',
      keyboardAvoidMode: SheetKeyboardAvoidMode.TRANSLATE_AND_RESIZE,
      onWillDismiss: (action: DismissSheetAction) => {
        if (!this.model.busy) {
          action.dismiss();
        }
      }
    })
  }
}
