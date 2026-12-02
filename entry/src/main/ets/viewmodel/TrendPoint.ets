export class TrendPoint {
  readonly month: number
  readonly value: number | null
  readonly label: string

  constructor(month: number, value: number | null, label: string) {
    this.month = month
    this.value = value
    this.label = label
  }
}
