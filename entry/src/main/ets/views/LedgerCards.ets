import { CardDisplay, CompositionItem, MetricItem, RecordItem } from '../viewmodel/LedgerPresentation';
import { WorkspaceViewModel } from '../viewmodel/WorkspaceViewModel';
import { PeriodCard } from './PeriodCard';
import { LedgerCardBadge } from './LedgerCardBadge';
import { TrendCard } from './TrendCard';
import { TravelGallery } from './TravelGallery';

const INK: string = '#22252B';
const MUTED: string = '#565E69';
const ACCENT: string = '#444D5A';
const BORDER: string = '#DCE1EA';

@ComponentV2
export struct LedgerRecordRow {
  @Param item: RecordItem = new RecordItem('', '', '');
  @Event onOpen: (id: string) => void = () => {};

  build() {
    Row({ space: 10 }) {
      Text(this.item.id.endsWith('-bonus') ? '✦' : this.item.amount ? '¥' : '▤')
        .fontColor('#4F5C70')
        .fontSize(15)
        .width(33)
        .height(33)
        .textAlign(TextAlign.Center)
        .borderRadius(10)
        .backgroundColor('#EAEDF3')
        .accessibilityLevel('no')
      Column({ space: 3 }) {
        Text(this.item.title).fontSize(13).fontWeight(FontWeight.Bold).fontColor(INK).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.item.subtitle).fontSize(11).fontColor(MUTED).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      if (this.item.amount) {
        Text(this.item.amount).fontSize(13).fontWeight(FontWeight.Bold).fontColor(INK)
      }
      Text('›').fontSize(15).fontColor(ACCENT).accessibilityLevel('no')
    }
    .width('100%')
    .constraintSize({ minHeight: 55 })
    .padding({ top: 6, bottom: 6 })
    .accessibilityText(this.item.title + '，' + this.item.subtitle + '，' + this.item.amount + '。编辑记录')
    .onClick(() => this.onOpen(this.item.id))
  }
}

@ComponentV2
struct LedgerCardTile {
  @Require @Param model: WorkspaceViewModel;
  @Param card: CardDisplay = new CardDisplay('', '', '', '');
  @Event onOpenRecord: (module: string, id: string) => void = () => {};
  @Event onOpenModule: (module: string) => void = () => {};
  @Event onShowRecords: (module: string) => void = () => {};
  @Event onAddBonus: () => void = () => {};

  private segmentColor(key: string): string {
    if (key === 'net') {
      return '#515D70';
    } else if (key === 'social') {
      return '#959FB0';
    } else if (key === 'tax') {
      return '#B7BDC8';
    }
    return '#D0D4DD';
  }

  @Builder
  private header() {
    Row({ space: 8 }) {
      Text(this.card.title).fontSize(17).fontWeight(FontWeight.Bold).fontColor(INK).layoutWeight(1)
      if (this.card.kind === 'recent') {
        Text('全部明细 →').fontSize(12).fontWeight(FontWeight.Bold).fontColor(ACCENT).height(44)
          .onClick(() => this.onShowRecords(this.card.module))
      } else if (this.card.kind === 'bonus') {
        Text('＋ 记年终奖').fontSize(12).fontWeight(FontWeight.Bold).fontColor(ACCENT).height(44)
          .onClick(() => this.onAddBonus())
      } else if (this.card.kind === 'composition') {
        Text('人民币 CNY').fontSize(11).fontWeight(FontWeight.Medium).fontColor('#495361')
          .padding({ left: 9, right: 9, top: 6, bottom: 6 }).backgroundColor('#EDF0F4').borderRadius(14)
      }
    }
    .width('100%')
    .margin({ bottom: this.card.kind === 'bonus' ? 8 : 0 })
  }

  @Builder
  private composition() {
    Row({ space: 8 }) {
      Text(this.model.salaryComposition(this.card.module).gross).fontSize(21).fontWeight(FontWeight.Bold).fontColor(INK)
      Text('税前收入').fontSize(12).fontColor(MUTED)
    }
    .width('100%')
    .alignItems(VerticalAlign.Bottom)

    Row({ space: 2 }) {
      Repeat<CompositionItem>(this.model.salaryComposition(this.card.module).segments)
        .each((segment: RepeatItem<CompositionItem>) => {
          if (segment.item.weight > 0) {
            Row()
              .height('100%')
              .layoutWeight(segment.item.weight)
              .backgroundColor(this.segmentColor(segment.item.key))
          }
        })
        .key((segment: CompositionItem) => segment.key)
    }
    .height(8)
    .width('100%')
    .backgroundColor('#EBEDF2')
    .borderRadius(4)
    .clip(true)
    .margin({ top: 10, bottom: 3 })
    .accessibilityLevel('no')

    Repeat<CompositionItem>(this.model.salaryComposition(this.card.module).segments)
      .each((segment: RepeatItem<CompositionItem>) => {
        Row({ space: 8 }) {
          Row().width(7).height(7).borderRadius(3).backgroundColor(this.segmentColor(segment.item.key))
            .accessibilityLevel('no')
          Text(segment.item.label).fontSize(12).fontColor(INK).layoutWeight(1)
          Text(segment.item.value).fontSize(13).fontWeight(FontWeight.Bold).fontColor(INK)
        }
        .width('100%')
        .constraintSize({ minHeight: 27 })
        .padding({ right: this.card.badge && segment.index ===
          this.model.salaryComposition(this.card.module).segments.length - 1 ? 70 : 0 })
      })
      .key((segment: CompositionItem) => segment.key)
  }

  @Builder
  private emptyRow() {
    Text('暂无记录')
      .fontSize(13)
      .fontColor(MUTED)
      .height(61)
      .width('100%')
  }

  @Builder
  private recent() {
    if (this.model.records(this.card.module, 'all', 3).length === 0) {
      this.emptyRow()
    } else {
      Repeat<RecordItem>(this.model.records(this.card.module, 'all', 3))
        .each((record: RepeatItem<RecordItem>) => {
          Column() {
            LedgerRecordRow({ item: record.item, onOpen: (id: string) => this.onOpenRecord(this.card.module, id) })
            if (record.index !== this.model.records(this.card.module, 'all', 3).length - 1) {
              Divider().color('#E3E6EB').strokeWidth(1)
            }
          }
          .width('100%')
          .padding({ right: this.card.badge && record.index ===
            this.model.records(this.card.module, 'all', 3).length - 1 ? 76 : 0 })
        })
        .key((record: RecordItem) => record.id)
    }
  }

  @Builder
  private metrics() {
    Repeat<MetricItem>(this.model.metrics(this.card.module))
      .each((metric: RepeatItem<MetricItem>) => {
        Column() {
          Row({ space: 10 }) {
            Text(metric.item.label).fontSize(14).fontColor(INK).layoutWeight(1)
            Text(metric.item.value).fontSize(14).fontWeight(FontWeight.Bold).fontColor(INK)
          }
          .width('100%')
          .height(48)
          Divider().color('#E3E6EB').strokeWidth(1)
        }
        .width('100%')
        .padding({ right: this.card.badge && metric.index ===
          this.model.metrics(this.card.module).length - 1 ? 70 : 0 })
      })
      .key((metric: MetricItem) => metric.label)
    this.bonusRecord(this.model.bonusRecord(this.card.module))
  }

  @Builder
  private bonusRecord(record: RecordItem | undefined) {
    if (record) {
      LedgerRecordRow({ item: record, onOpen: (id: string) => this.onOpenRecord(this.card.module, id) })
    } else {
      this.emptyRow()
    }
  }

  build() {
    if (this.card.kind === 'gallery') {
      Stack({ alignContent: Alignment.BottomEnd }) {
        TravelGallery({
          entries: this.model.travelEntries(), home: this.card.badge.length > 0,
          rememberedId: this.model.gallerySelection(this.card.badge.length > 0),
          onSettled: (id: string) => this.model.rememberGallerySelection(this.card.badge.length > 0, id),
          onOpen: (id: string) => this.onOpenRecord(this.card.module, id)
        })
        if (this.card.badge) {
          LedgerCardBadge({ label: this.card.badge, onOpen: () => this.onOpenModule(this.card.module) })
            .margin({ right: 14, bottom: 12 })
        }
      }
      .width('100%')
    } else if (this.card.kind === 'monthly' || this.card.kind === 'annual') {
      PeriodCard({
        title: this.card.title, period: this.card.period, amount: this.card.amount, secondary: this.card.secondary,
        comparison: this.card.comparison, badge: this.card.badge,
        months: this.card.kind === 'monthly' ? this.model.monthOptions(this.card.module) : [],
        onSelectMonth: (year: number, month: number) => this.model.chooseMonth(this.card.module, year, month),
        onStep: (delta: number) => this.model.stepPeriod(this.card.module, this.card.kind === 'annual', delta),
        onOpenBadge: () => this.onOpenModule(this.card.module)
      })
    } else if (this.card.kind === 'line' || this.card.kind === 'bars') {
      TrendCard({
        title: this.card.title + ' · ' + this.card.period, points: this.model.chart(this.card.module),
        bars: this.card.kind === 'bars',
        unit: this.card.module === 'salary' ? '元' : '条', month: this.model.getPeriod(this.card.module).month,
        badge: this.card.badge, onOpenBadge: () => this.onOpenModule(this.card.module)
      })
    } else {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          this.header()
          if (this.card.kind === 'composition') {
            this.composition()
          } else if (this.card.kind === 'recent') {
            this.recent()
          } else {
            this.metrics()
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .constraintSize({ minHeight: this.card.kind === 'composition' ? 196 : this.card.kind === 'bonus' ? 289 : 138 })
        .padding({ top: 15, bottom: 15, left: 16, right: 16 })
        if (this.card.badge) {
          LedgerCardBadge({ label: this.card.badge, onOpen: () => this.onOpenModule(this.card.module) })
            .margin({ right: 14, bottom: 12 })
        }
      }
      .width('100%')
      .linearGradient({ angle: 144, colors: [['#FFFFFF', 0], ['#FEFEFF', 0.56], ['#F6F7FA', 1]] })
      .borderRadius(19)
      .border({ width: 1, color: BORDER, radius: 19 })
      .shadow({ radius: 14, offsetY: 6, color: '#10283447' })
    }
  }
}

@ComponentV2
export struct LedgerCards {
  @Require @Param model: WorkspaceViewModel;
  @Param cards: CardDisplay[] = [];
  @Param presentationRevision: number = 0;
  @BuilderParam header: () => void = this.emptyHeader;
  @Event onOpenRecord: (module: string, id: string) => void = () => {};
  @Event onOpenModule: (module: string) => void = () => {};
  @Event onShowRecords: (module: string) => void = () => {};
  @Event onAddBonus: () => void = () => {};
  @Event onAddCard: () => void = () => {};

  @Builder
  private emptyHeader() {}

  build() {
    Scroll() {
      Column({ space: 10 }) {
        this.header()
        if (!this.cards.length) {
          Column({ space: 12 }) {
            Text('首页还没有卡片').fontSize(18).fontWeight(FontWeight.Bold).fontColor(INK)
            Button('添加卡片').height(44).borderRadius(12).backgroundColor('#323844').onClick(() => this.onAddCard())
          }
          .width('100%')
          .padding(34)
          .backgroundColor('#FFFFFF')
          .borderRadius(19)
        }
        ForEach(this.cards, (card: CardDisplay) => {
          LedgerCardTile({
            model: this.model, card: card,
            onOpenRecord: (module: string, id: string) => this.onOpenRecord(module, id),
            onOpenModule: (module: string) => this.onOpenModule(module),
            onShowRecords: (module: string) => this.onShowRecords(module),
            onAddBonus: () => this.onAddBonus()
          })
        }, (card: CardDisplay) => card.kind === 'gallery' ? card.id : card.id + ':' + this.presentationRevision)
      }
      .width('100%')
      .padding({ left: 15, right: 15, top: 19, bottom: 22 })
    }
    .align(Alignment.Top)
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }
}
