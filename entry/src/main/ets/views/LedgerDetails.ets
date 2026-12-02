import { RecordItem } from '../viewmodel/LedgerPresentation';
import { WorkspaceViewModel } from '../viewmodel/WorkspaceViewModel';
import { LedgerRecordRow } from './LedgerCards';
import { LedgerMenuSelect } from './LedgerMenuSelect';

const INK: string = '#22252B';
const MUTED: string = '#565E69';
const ACTION_LINE: string = '#D9DDE5';
const FILTER_VALUES: string[] = ['all', 'monthly', 'bonus'];
const FILTER_LABELS: string[] = ['全部类型', '月度工资', '年终奖'];

@ComponentV2
export struct LedgerDetails {
  @Require @Param model: WorkspaceViewModel;
  @Event onEdit: (id: string) => void = () => {};
  @Local private selected: number = 0;
  @Local private travelYear: string = 'all';

  private travelYearLabels(): string[] {
    return ['全部年份', ...this.model.availableYears('travel').map((year: number) => year + ' 年')];
  }

  private filter(): string {
    if (this.model.active === 'travel' && this.model.availableYears('travel').includes(Number(this.travelYear))) {
      return this.travelYear;
    }
    return this.model.isSalary ? FILTER_VALUES[this.selected] : 'all';
  }

  private panelHeight(): number {
    const count = this.model.records(this.model.active, this.filter()).length;
    const messageSpace = this.model.error || this.model.notice ? 28 : 0;
    const hasActions = this.model.isSalary || this.model.active === 'travel';
    return (hasActions ? 112 : 60) + Math.max(61, count * 56) + messageSpace;
  }

  @Builder
  private csvAction(label: string, enabled: boolean, onClick: () => void) {
    Button(label)
      .fontSize(13)
      .fontWeight(FontWeight.Bold)
      .fontColor(INK)
      .width(78)
      .flexShrink(1)
      .height(44)
      .padding({ left: 4, right: 4 })
      .backgroundColor('#FFFFFF')
      .border({ width: 1, color: ACTION_LINE })
      .borderRadius(12)
      .enabled(enabled)
      .onClick(onClick)
  }

  @Builder
  private header() {
    Column({ space: 8 }) {
      Text('明细')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(INK)
        .height(20)
      if (this.model.isSalary) {
        Row({ space: 9 }) {
          LedgerMenuSelect({
            label: '筛选明细', value: FILTER_LABELS[this.selected], options: FILTER_LABELS,
            onSelect: (index: number) => { this.selected = index; }
          })
          this.csvAction('导入 CSV', !this.model.busy, () => { this.model.importSalary(); })
          this.csvAction('导出 CSV',
            !this.model.busy && this.model.records('salary', 'all', 1).length > 0,
            () => { this.model.exportSalary(); })
        }
        .width('100%')
      } else if (this.model.active === 'travel') {
        Row({ space: 9 }) {
          LedgerMenuSelect({
            label: '筛选明细', value: this.filter() === 'all' ? '全部年份' : this.filter() + ' 年',
            options: this.travelYearLabels(),
            onSelect: (index: number) => {
              this.travelYear = index === 0 ? 'all' : String(this.model.availableYears('travel')[index - 1]);
            }
          })
          this.csvAction('导出 CSV', !this.model.busy && this.model.records('travel', this.filter(), 1).length > 0,
            () => { this.model.exportTravel(this.filter()); })
        }
        .width('100%')
      }
      if (this.model.error || this.model.notice) {
        Text(this.model.error || this.model.notice)
          .fontSize(13)
          .fontColor(this.model.error ? '#9A2626' : '#35516C')
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ bottom: 8 })
  }

  build() {
    Column() {
      List() {
        ListItem() {
          this.header()
        }
        if (this.model.records(this.model.active, this.filter(), 1).length === 0) {
          ListItem() {
            Text('暂无记录').fontSize(13).fontColor(MUTED).height(61).width('100%')
          }
        } else {
          Repeat<RecordItem>(this.model.records(this.model.active, this.filter()))
            .each((record: RepeatItem<RecordItem>) => {
              ListItem() {
                LedgerRecordRow({ item: record.item, onOpen: (id: string) => this.onEdit(id) })
              }
            })
            .key((record: RecordItem) => record.id)
            .virtualScroll()
        }
      }
      .width('100%')
      .height(this.panelHeight())
      .constraintSize({ maxHeight: '100%' })
      .padding({ left: 16, right: 16, top: 15, bottom: 15 })
      .borderRadius(19)
      .linearGradient({ angle: 144, colors: [['#FFFFFF', 0], ['#FEFEFF', 0.56], ['#F6F7FA', 1]] })
      .border({ width: 1, color: '#DCE1EA', radius: 19 })
      .shadow({ radius: 14, offsetY: 6, color: '#10283447' })
      .divider({ strokeWidth: 1, color: this.model.records(this.model.active, this.filter(), 1).length > 0 ?
        '#E3E6EB' : Color.Transparent })
      .scrollBar(BarState.Off)
      .cachedCount(4)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 15, right: 15, top: 19, bottom: 22 })
  }
}
