import { PeriodSelection } from '../viewmodel/LedgerPresentation';
import { LedgerMenuSelect } from './LedgerMenuSelect';
import { LedgerCardBadge } from './LedgerCardBadge';

@ComponentV2
export struct PeriodCard {
  @Param title: string = '';
  @Param period: string = '';
  @Param amount: string = '—';
  @Param secondary: string = '';
  @Param comparison: string = '';
  @Param badge: string = '';
  @Param months: PeriodSelection[] = [];
  @Event onSelectMonth: (year: number, month: number) => void = () => {};
  @Event onOpenBadge: () => void = () => {};
  @Event onStep: (delta: number) => void = () => {};

  @Local private glintX: number = 0;
  @Local private glintVisible: boolean = false;
  private glintStarted: boolean = false;
  private glintTimer: number = -1;
  private surface: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private annual(): boolean {
    return this.title === '年度汇总';
  }

  private salary(): boolean {
    return !this.amount.includes('条');
  }

  private mainAmount(): string {
    return this.amount.startsWith('¥') ? this.amount.slice(1).split('.')[0] : this.amount;
  }

  private fraction(): string {
    const decimal = this.amount.split('.')[1];
    return decimal ? '.' + decimal : '';
  }

  private amountSize(): number {
    if (this.mainAmount().length > 11) {
      return 27;
    }
    return this.mainAmount().length > 8 ? 34 : 43;
  }

  private comparisonValue(): string {
    const end = this.comparison.indexOf('%');
    return end === -1 ? '' : this.comparison.slice(0, end + 1);
  }

  private comparisonCaption(): string {
    const end = this.comparison.indexOf('%');
    return end === -1 ? this.comparison : this.comparison.slice(end + 1).trim();
  }

  aboutToDisappear(): void {
    clearTimeout(this.glintTimer);
  }

  private startGlint(width: number): void {
    if (this.glintStarted || width <= 0) {
      return;
    }
    this.glintStarted = true;
    this.glintX = -width * .40;
    this.glintVisible = true;
    this.glintTimer = setTimeout(() => {
      this.getUIContext().animateTo({
        duration: 1300, curve: Curve.EaseInOut, onFinish: () => { this.glintVisible = false; }
      }, () => {
        this.glintX = width * 1.08;
      });
    }, 48);
  }

  private paintSurface(): void {
    const canvas = this.surface;
    const width = canvas.width;
    const height = canvas.height;
    if (width === 0 || height === 0) {
      return;
    }
    canvas.clearRect(0, 0, width, height);
    canvas.save();
    canvas.strokeStyle = '#B8C3D4';
    canvas.lineWidth = .8;
    for (let x = 21; x < width; x += 32) {
      canvas.globalAlpha = Math.max(0, (x / width - .27) / .73) * .28;
      canvas.beginPath();
      canvas.moveTo(x, 0);
      canvas.lineTo(x, height);
      canvas.stroke();
    }
    canvas.globalAlpha = 1;
    const gridEdge = canvas.createLinearGradient(0, 0, width, 0);
    gridEdge.addColorStop(.27, 'rgba(184, 195, 212, 0)');
    gridEdge.addColorStop(1, 'rgba(184, 195, 212, 0.28)');
    canvas.strokeStyle = gridEdge;
    canvas.beginPath();
    for (let y = 21; y < height; y += 32) {
      canvas.moveTo(width * .27, y);
      canvas.lineTo(width, y);
    }
    canvas.stroke();
    canvas.restore();

    const x = width - 104;
    const y = this.annual() ? 44 : 43;
    this.paintLayer(x + 1, y + 36, .23);
    this.paintLayer(x, y + 18, .37);
    this.paintLayer(x - 1, y, .57);
    this.startGlint(width);
  }

  private layerPath(x: number, y: number): void {
    const canvas = this.surface;
    canvas.beginPath();
    canvas.moveTo(x + 4, y + 24);
    canvas.lineTo(x + 58, y + 5);
    canvas.quadraticCurveTo(x + 65, y + 2, x + 71, y + 8);
    canvas.lineTo(x + 100, y + 33);
    canvas.quadraticCurveTo(x + 106, y + 39, x + 98, y + 44);
    canvas.lineTo(x + 48, y + 63);
    canvas.quadraticCurveTo(x + 41, y + 66, x + 33, y + 60);
    canvas.lineTo(x + 4, y + 35);
    canvas.quadraticCurveTo(x - 3, y + 29, x + 4, y + 24);
    canvas.closePath();
  }

  private paintLayer(x: number, y: number, opacity: number): void {
    const canvas = this.surface;
    canvas.save();
    canvas.shadowColor = 'rgba(76, 92, 113, 0.19)';
    canvas.shadowBlur = 7;
    canvas.shadowOffsetY = 5;

    const fill = canvas.createLinearGradient(x + 25, y + 4, x + 84, y + 60);
    fill.addColorStop(0, '#FFFFFF');
    fill.addColorStop(.52, '#F1F5FA');
    fill.addColorStop(1, '#FDFEFF');
    canvas.globalAlpha = .28 + opacity * .66;
    canvas.fillStyle = fill;
    this.layerPath(x, y);
    canvas.fill();
    canvas.shadowBlur = 0;
    canvas.shadowOffsetY = 0;
    canvas.globalAlpha = .31 + opacity * .43;
    canvas.strokeStyle = '#FFFFFF';
    canvas.lineWidth = .9;
    canvas.stroke();

    canvas.translate(x + 5, y + 4);
    canvas.scale(.9, .88);
    this.layerPath(0, 0);
    canvas.globalAlpha = opacity > .5 ? .45 : 0;
    canvas.strokeStyle = '#FFFFFF';
    canvas.lineWidth = .6;
    canvas.stroke();
    canvas.restore();
  }

  @Builder
  private stepButton(symbol: string, delta: number, description: string) {
    Stack() {
      Text(symbol)
        .fontSize(23)
        .fontWeight(FontWeight.Regular)
        .fontColor('#414B5B')
        .width(31)
        .height(31)
        .textAlign(TextAlign.Center)
        .backgroundColor('#BBFFFFFF')
        .borderRadius(11)
        .shadow({ radius: 3, color: '#161C2635', offsetY: 2 })
    }
    .width(44)
    .height(44)
    .accessibilityText(description)
    .onClick(() => this.onStep(delta))
  }

  private monthLabel(option: PeriodSelection): string {
    return `${option.year} 年 ${option.month} 月`;
  }

  private selectMonths(): string[] {
    return this.months.map((option: PeriodSelection) => this.monthLabel(option));
  }

  @Builder
  private monthPicker() {
    LedgerMenuSelect({
      label: '选择月份', value: this.period, options: this.selectMonths(),
      controlWidth: 120, controlHeight: 35, radius: 18, textSize: 12, surface: '#AEFFFFFF', ink: '#444D5A',
      onSelect: (index: number) => {
        const selected = this.months[index];
        if (selected) {
          this.onSelectMonth(selected.year, selected.month);
        }
      }
    })
  }

  @Builder
  private datePill() {
    Text(this.period)
      .fontSize(12)
      .fontWeight(FontWeight.Bold)
      .maxLines(1)
      .fontColor('#414B5B')
      .padding({ left: 10, right: 10 })
      .height(29)
      .border({ width: 1, color: '#D9DDE5', radius: 15 })
      .borderRadius(15)
      .backgroundColor('#BFFFFFFF')
  }

  @Builder
  private amountLine() {
    Text() {
      if (this.amount.startsWith('¥')) {
        Span('¥ ').fontSize(21).fontWeight(FontWeight.Bold).fontColor('#566170')
      }
      Span(this.mainAmount()).fontSize(this.amountSize()).fontWeight(FontWeight.Bold).fontColor('#22252B')
      if (this.amount.startsWith('¥')) {
        Span(this.fraction()).fontSize(Math.round(this.amountSize() * .59))
          .fontWeight(FontWeight.Bold).fontColor('#566170')
      }
    }
    .maxLines(1)
    .constraintSize({ maxWidth: '100%' })
    .accessibilityText(this.amount === '—' ? '暂无记录' : this.amount)
  }

  @Builder
  private summaryRow() {
    Row({ space: 6 }) {
      if (this.comparisonValue()) {
        Text(this.comparisonValue()).fontSize(12).fontWeight(FontWeight.Bold).fontColor('#3B4A5F')
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .backgroundColor('#E3E7ED').borderRadius(8)
      }
      Text(this.comparisonCaption()).fontSize(12).fontColor('#555F6D').layoutWeight(1)
      if (this.badge) {
        LedgerCardBadge({ label: this.badge, onOpen: () => this.onOpenBadge() })
          .margin({ right: 6 })
      }
    }
    .width('100%')
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Canvas(this.surface)
        .width('100%').height('100%')
        .accessibilityLevel('no')
        .hitTestBehavior(HitTestMode.None)
        .onReady(() => this.paintSurface())
        .onAreaChange(() => this.paintSurface())

      Row()
        .width('36%')
        .height('100%')
        .linearGradient({
          angle: 105,
          colors: [[Color.Transparent, .05], ['#50AFBDD4', .36], ['#D9FFFFFF', .53], ['#42AFBDD4', .70],
            [Color.Transparent, .95]]
        })
        .translate({ x: this.glintX })
        .opacity(this.glintVisible ? .49 : 0)
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no')

      Column({ space: 4 }) {
        Row({ space: 8 }) {
          if (this.annual()) {
            Text('年度汇总').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#22252B').maxLines(1)
            this.datePill()
          } else {
            this.monthPicker()
          }
          Blank()
          Row({ space: 3 }) {
            this.stepButton('‹', -1, this.annual() ? '上一年' : '上个月')
            this.stepButton('›', 1, this.annual() ? '下一年' : '下个月')
          }
        }
        .width('100%')
        .height(44)

        Row({ space: 7 }) {
          Text(this.annual() ? (this.salary() ? '年度税后收入' : '年度记录数') :
            (this.salary() ? '本月实发' : '本月记录'))
            .fontSize(14).fontColor('#566170')
          if (this.annual() && this.salary()) {
            Text('含年终奖').fontSize(11).fontColor('#566170')
          }
        }
        .width('100%')

        this.amountLine()

        if (this.annual() && this.secondary) {
          Text() {
            Span('税前收入  ').fontSize(13).fontColor('#566170')
            Span(this.secondary.replace('税前收入 ', '').replace(' · 含年终奖', '')).fontSize(16)
              .fontWeight(FontWeight.Bold).fontColor('#22252B')
          }
          .maxLines(1)
          .margin({ top: 1 })
        }
        Blank()
        this.summaryRow()
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 7, top: 8, bottom: 11 })
    }
    .width('100%')
    .height(this.annual() && this.salary() ? 209 : 179)
    .linearGradient({ angle: 124, colors: [['#FFFFFF', 0], ['#F6F7FA', .49], ['#DCE2EC', 1]] })
    .borderRadius(19)
    .border({ width: 1, color: '#FFFFFF', radius: 19 })
    .shadow({ radius: 13, color: '#1F66758B', offsetY: 5 })
    .clip(true)
    .gesture(
      PanGesture({ direction: PanDirection.Horizontal, distance: 28 })
        .onActionEnd((event: GestureEvent) => {
          if (Math.abs(event.offsetX) >= 36) {
            this.onStep(event.offsetX < 0 ? 1 : -1);
          }
        })
    )
  }
}
