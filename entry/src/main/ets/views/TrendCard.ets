import { LedgerCardBadge } from './LedgerCardBadge'
import { TrendPoint } from '../viewmodel/TrendPoint'

const CHART_WIDTH: number = 660
const CHART_TOP: number = 24
const GRAPH_HEIGHT: number = 172
const SCALE_TICKS: number[] = [4, 3, 2, 1, 0]

@ComponentV2
export struct TrendCard {
  @Param title: string = ''
  @Param points: TrendPoint[] = []
  @Param bars: boolean = false
  @Param badge: string = ''
  @Param unit: string = '元'
  @Param month: number = 1
  @Event onOpenBadge: () => void = () => {}
  @Local private selectedMonth: number = 0
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true))

  @Monitor('points', 'bars', 'unit')
  private refresh(): void {
    this.draw()
  }

  @Monitor('title', 'month')
  private resetSelection(): void {
    this.selectedMonth = 0
  }

  private activeMonth(): number {
    return this.selectedMonth || this.month
  }

  private period(): string {
    return this.title.split(' · ')[1] ?? ''
  }

  private divisor(): number {
    return this.unit === '元' ? 100 : 1
  }

  private formatValue(value: number): string {
    const formatted = (value / this.divisor()).toFixed(this.unit === '元' ? 2 : 0)
    const trimmed = this.unit === '元' ? formatted.replace(/(\.\d*?[1-9])0+$|\.0+$/, '$1') : formatted
    const decimalIndex = trimmed.indexOf('.')
    const whole = decimalIndex < 0 ? trimmed : trimmed.slice(0, decimalIndex)
    const fraction = decimalIndex < 0 ? '' : trimmed.slice(decimalIndex)
    return (whole || '0').replace(/\B(?=(\d{3})+(?!\d))/g, ',') + fraction
  }

  private description(point: TrendPoint): string {
    const period = this.period()
    const label = (period ? period + ' ' : '') + point.month + ' 月'
    return label + ' · ' + (point.value === null ? '无记录' : this.formatValue(point.value) + ' ' + this.unit)
  }

  private selectedDescription(): string {
    const point = this.points.find((item: TrendPoint) => item.month === this.activeMonth())
    return point ? this.description(point) : '暂无记录'
  }

  private scaleStep(): number {
    const hasValues = this.points.some((point: TrendPoint) => point.value !== null)
    const max = hasValues ? this.points.reduce((value: number, point: TrendPoint) =>
      Math.max(value, point.value ?? 0), 1) : 4000 * this.divisor()
    const rough = max / 4
    const power = Math.pow(10, Math.floor(Math.log10(rough)))
    return Math.max(1, Math.ceil(rough / power) * power)
  }

  private draw(): void {
    const context = this.context
    const width = context.width
    const height = context.height
    if (width <= 0 || height <= 0 || this.points.length === 0) {
      return
    }

    context.clearRect(0, 0, width, height)
    const baseline = height - 1
    const plotHeight = baseline - CHART_TOP
    const spacing = width / this.points.length
    const maxValue = this.scaleStep() * 4

    context.strokeStyle = '#DFE4EC'
    context.lineWidth = 1
    for (let interval = 0; interval <= 4; interval++) {
      const y = CHART_TOP + plotHeight * interval / 4
      context.beginPath()
      context.moveTo(0, y)
      context.lineTo(width, y)
      context.stroke()
    }

    if (this.bars) {
      this.drawBars(spacing, baseline, plotHeight, maxValue)
    } else {
      this.drawLine(spacing, baseline, plotHeight, maxValue)
    }
  }

  private drawBars(spacing: number, baseline: number, plotHeight: number, maxValue: number): void {
    const context = this.context
    const barWidth = Math.min(spacing * 0.49, 34)
    const labelWidth = Math.max(1, spacing - 4)
    const gradient = context.createLinearGradient(0, CHART_TOP, 0, baseline)
    gradient.addColorStop(0, '#8F9CB2')
    gradient.addColorStop(1, '#53647F')
    context.textAlign = 'center'
    context.textBaseline = 'bottom'
    this.points.forEach((point: TrendPoint, index: number) => {
      const center = spacing * (index + 0.5)
      if (point.value === null) {
        context.font = '11px sans-serif'
        context.fillStyle = '#6B7483'
        context.fillText('—', center, baseline - 4, labelWidth)
        return
      }

      const height = Math.max(2, plotHeight * point.value / maxValue)
      const top = baseline - height
      context.fillStyle = gradient
      this.drawColumn(center - barWidth / 2, top, barWidth, baseline)
      context.font = 'bold 11px sans-serif'
      context.fillStyle = '#354158'
      context.fillText(this.barLabel(point.value, labelWidth), center, top - 4, labelWidth)
    })
  }

  private drawColumn(left: number, top: number, width: number, baseline: number): void {
    const context = this.context
    const right = left + width
    const radius = Math.min(5, baseline - top, width / 2)
    context.beginPath()
    context.moveTo(left, baseline)
    context.lineTo(left, top + radius)
    context.quadraticCurveTo(left, top, left + radius, top)
    context.lineTo(right - radius, top)
    context.quadraticCurveTo(right, top, right, top + radius)
    context.lineTo(right, baseline)
    context.closePath()
    context.fill()
  }

  private barLabel(value: number, width: number): string {
    const exact = this.formatValue(value)
    if (this.context.measureText(exact).width <= width) {
      return exact
    }
    const displayed = value / this.divisor()
    if (displayed >= 100000000) {
      return this.compactLabel(displayed / 100000000, '亿')
    }
    if (displayed >= 10000) {
      return this.compactLabel(displayed / 10000, '万')
    }
    if (displayed >= 1000) {
      return this.compactLabel(displayed / 1000, '千')
    }
    return exact
  }

  private compactLabel(value: number, unit: string): string {
    return value.toFixed(1).replace(/\.0$/, '') + unit
  }

  private drawLine(spacing: number, baseline: number, plotHeight: number, maxValue: number): void {
    const context = this.context
    context.strokeStyle = '#5A6B85'
    context.lineWidth = 2.3
    context.lineJoin = 'round'
    context.lineCap = 'round'
    context.beginPath()
    let connected = false
    this.points.forEach((point: TrendPoint, index: number) => {
      if (point.value === null) {
        connected = false
      } else {
        const x = spacing * (index + 0.5)
        const y = baseline - plotHeight * point.value / maxValue
        if (connected) {
          context.lineTo(x, y)
        } else {
          context.moveTo(x, y)
        }
        connected = true
      }
    })
    context.stroke()

    context.fillStyle = '#556780'
    context.strokeStyle = '#FFFFFF'
    context.lineWidth = 2
    this.points.forEach((point: TrendPoint, index: number) => {
      if (point.value !== null) {
        const x = spacing * (index + 0.5)
        const y = baseline - plotHeight * point.value / maxValue
        context.beginPath()
        context.arc(x, y, 4, 0, Math.PI * 2)
        context.fill()
        context.stroke()
      }
    })
  }

  @Builder
  private AxisScale() {
    Column() {
      ForEach(SCALE_TICKS, (tick: number) => {
        Text(this.formatValue(this.scaleStep() * tick))
          .fontSize(10)
          .textAlign(TextAlign.End)
          .fontColor('#566170')
      }, (tick: number) => String(tick))
    }
    .constraintSize({ minWidth: 38 })
    .height(GRAPH_HEIGHT)
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(HorizontalAlign.End)
    .margin({ top: CHART_TOP })
    .accessibilityLevel('no-hide-descendants')
  }

  @Builder
  private AnnualPlot() {
    Scroll() {
      Column() {
        Stack({ alignContent: Alignment.TopStart }) {
          Row() {
            ForEach(this.points, (point: TrendPoint) => {
              Button('', { type: ButtonType.Normal, stateEffect: false })
                .width(CHART_WIDTH / this.points.length)
                .height(GRAPH_HEIGHT)
                .padding(0)
                .borderRadius(4)
                .backgroundColor(this.activeMonth() === point.month ? '#77E4E8F2' : Color.Transparent)
                .accessibilityText(this.description(point))
                .accessibilitySelected(this.activeMonth() === point.month)
                .onClick(() => { this.selectedMonth = point.month })
            }, (point: TrendPoint) => this.description(point))
          }
          .position({ x: 0, y: CHART_TOP })

          Canvas(this.context)
            .width(CHART_WIDTH)
            .height(CHART_TOP + GRAPH_HEIGHT)
            .accessibilityLevel('no')
            .hitTestBehavior(HitTestMode.None)
            .onReady(() => this.draw())
            .onAreaChange(() => this.draw())
        }
        .width(CHART_WIDTH)
        .height(CHART_TOP + GRAPH_HEIGHT)

        Row() {
          ForEach(this.points, (point: TrendPoint) => {
            Text(point.month + ' 月')
              .fontSize(10)
              .fontColor('#566170')
              .textAlign(TextAlign.Center)
              .height(24)
              .width(CHART_WIDTH / this.points.length)
              .accessibilityLevel('no')
              .onClick(() => { this.selectedMonth = point.month })
          }, (point: TrendPoint) => String(point.month))
        }
        .width(CHART_WIDTH)
      }
      .width(CHART_WIDTH)
      .padding({ bottom: 3 })
    }
    .layoutWeight(1)
    .scrollable(ScrollDirection.Horizontal)
    .align(Alignment.TopStart)
    .scrollBar(BarState.Auto)
    .scrollBarWidth(3)
    .scrollBarColor('#C4CBD6')
    .edgeEffect(EdgeEffect.None)
  }

  build() {
    Column({ space: 9 }) {
      Row({ space: 8 }) {
        Text(this.title.split(' · ')[0]).fontSize(17).fontWeight(FontWeight.Bold).fontColor('#22252B').layoutWeight(1)
        if (this.period()) {
          Text(this.period() + ' · ' + this.unit).fontSize(11).fontWeight(FontWeight.Medium).fontColor('#495361')
            .padding({ left: 9, right: 9, top: 5, bottom: 5 }).backgroundColor('#EDF0F4').borderRadius(12)
        }
      }
      .width('100%')

      Text('横滑查看全年').fontSize(11).fontColor('#566170')

      Row({ space: 5 }) {
        this.AxisScale()
        this.AnnualPlot()
      }
      .alignItems(VerticalAlign.Top)
      .width('100%')

      Row({ space: 8 }) {
        Text(this.selectedDescription()).fontSize(12).fontColor('#566170').layoutWeight(1)
        if (this.badge) {
          LedgerCardBadge({ label: this.badge, onOpen: () => this.onOpenBadge() })
        }
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(16)
    .linearGradient({ angle: 145, colors: [['#FFFFFF', 0], ['#F7F8FC', 1]] })
    .border({ width: 1, color: '#FFFFFF', radius: 19 })
    .borderRadius(19)
    .shadow({ radius: 8, color: '#1666758B', offsetY: 4 })
  }
}