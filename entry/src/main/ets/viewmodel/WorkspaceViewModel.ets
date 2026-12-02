import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { createWorkspace, HomeCard, LedgerEntry, LedgerModule, SalaryRecord, Workspace } from '../domain/Workspace';
import { makeTravelEntry, TravelEntry } from '../domain/Travel';
import { TravelPhotos } from '../data/TravelPhotos';
import { FIRST_YEAR, LAST_YEAR, parseCents, requireSalaryAmounts, requireSalaryPeriod,
  salaryPeriodId } from '../domain/SalaryRules';
import { SalaryCsv } from '../data/SalaryCsv';
import { WorkspaceFiles } from '../data/WorkspaceFiles';
import { WorkspaceRepository } from '../data/WorkspaceRepository';
import { RecordDraft } from './RecordDraft';
import { TrendPoint } from './TrendPoint';
import { CardDisplay, CompositionDisplay, formatDate, HomeOption, MetricItem, ModuleOption, PeriodSelection,
  RecordItem } from './LedgerPresentation';
import { availableYears, bonusMetrics, bonusRecord, cardTitle, chartPoints, makeCard, monthOptions, records,
  salaryComposition, travelEntries } from './LedgerDashboard';

const BASIC: string[] = ['monthly', 'annual', 'recent', 'line', 'bars'];
const SALARY: string[] = ['monthly', 'annual', 'composition', 'recent', 'line', 'bars', 'bonus'];

interface WorkspaceUpdate {
  active?: string;
  modules?: LedgerModule[];
  salary?: SalaryRecord[];
  entries?: LedgerEntry[];
  home?: HomeCard[];
}

@ObservedV2
export class WorkspaceViewModel {
  @Trace private data: Workspace = createWorkspace();
  private periods: Map<string, PeriodSelection> = new Map();
  private gallerySelections: Map<boolean, string> = new Map();
  @Trace presentationRevision: number = 0;
  @Trace loading: boolean = true;
  @Trace busy: boolean = false;
  @Trace loadError: string = '';
  @Trace error: string = '';
  @Trace notice: string = '';
  @Trace draft: RecordDraft = new RecordDraft();
  private repository: WorkspaceRepository;
  private files: WorkspaceFiles;
  private readonly photoContext?: common.UIAbilityContext;

  constructor(repository: WorkspaceRepository, files: WorkspaceFiles, photoContext?: common.UIAbilityContext) {
    this.repository = repository;
    this.files = files;
    this.photoContext = photoContext;
  }

  static create(context: common.UIAbilityContext): WorkspaceViewModel {
    return new WorkspaceViewModel(new WorkspaceRepository(context), new WorkspaceFiles(context), context);
  }

  async load(): Promise<void> {
    this.loading = true;
    this.loadError = '';
    try {
      this.data = await this.repository.load();
      this.presentationRevision++;
    } catch (_) {
      this.loadError = '读取账本失败，请重试。';
    } finally {
      this.loading = false;
    }
  }

  private async persist(next: Workspace, prepare?: () => Promise<void>): Promise<boolean> {
    if (this.busy) {
      return false;
    }
    this.clearMessages();
    this.busy = true;
    try {
      if (prepare) {
        try {
          await prepare();
        } catch (error) {
          this.error = (error as Error).message || '无法保存封面照片，请重试。';
          return false;
        }
      }
      await this.repository.save(next);
      this.data = next;
      this.presentationRevision++;
      return true;
    } catch (_) {
      this.error = '保存失败，请重试。';
      return false;
    } finally {
      this.busy = false;
    }
  }

  private withUpdate(change: WorkspaceUpdate): Workspace {
    return {
      active: change.active ?? this.data.active,
      modules: change.modules ?? this.data.modules,
      salary: change.salary ?? this.data.salary,
      entries: change.entries ?? this.data.entries,
      home: change.home ?? this.data.home
    };
  }

  clearMessages(): void {
    this.error = '';
    this.notice = '';
  }

  get active(): string {
    return this.data.active;
  }

  get activeName(): string {
    return this.moduleName(this.active);
  }

  get isSalary(): boolean {
    return this.active === 'salary';
  }

  availableModules(): ModuleOption[] {
    return [new ModuleOption('salary', '工资'), new ModuleOption('travel', '游记'), ...this.data.modules.map((module: LedgerModule) =>
      new ModuleOption(module.id, module.name))];
  }

  moduleName(id: string): string {
    if (id === 'salary') {
      return '工资';
    }
    if (id === 'travel') {
      return '游记';
    }
    return this.data.modules.find((module: LedgerModule) => module.id === id)?.name ?? '';
  }

  async chooseModule(id: string): Promise<boolean> {
    return id === this.active || await this.persist(this.withUpdate({ active: id }));
  }

  async addModule(input: string): Promise<boolean> {
    this.clearMessages();
    const name = input.trim();
    if (!name || name.length > 24) {
      this.error = '请输入 1–24 个字符的模块名称。';
      return false;
    }
    if (this.availableModules().some((module: ModuleOption) => module.label.toLowerCase() === name.toLowerCase())) {
      this.error = '该模块已存在。';
      return false;
    }
    const module: LedgerModule = { id: util.generateRandomUUID(), name: name };
    return this.persist(this.withUpdate({ active: module.id, modules: [...this.data.modules, module] }));
  }

  options(): HomeOption[] {
    const options: HomeOption[] = [];
    for (const module of this.availableModules()) {
      const kinds = module.id === 'salary' ? SALARY : module.id === 'travel' ? ['gallery', ...BASIC] : BASIC;
      for (const kind of kinds) {
        options.push(new HomeOption(`${module.id}:${kind}`, module.id, kind, cardTitle(module.id, kind), module.label,
          this.data.home.some((card: HomeCard) => card.module === module.id && card.card === kind)));
      }
    }
    return options;
  }

  async toggleCard(module: string, kind: string): Promise<void> {
    const home = this.data.home.filter((card: HomeCard) => card.module !== module || card.card !== kind);
    if (home.length === this.data.home.length) {
      home.push({ module: module, card: kind });
    }
    await this.persist(this.withUpdate({ home: home }));
  }

  getPeriod(module: string): PeriodSelection {
    const now = new Date();
    return this.periods.get(module) ?? new PeriodSelection(now.getFullYear(), now.getMonth() + 1);
  }

  monthOptions(module: string): PeriodSelection[] {
    return monthOptions(this.data, module, this.getPeriod(module));
  }

  chooseMonth(module: string, year: number, month: number): void {
    const current = this.getPeriod(module);
    if (Number.isInteger(year) && year >= FIRST_YEAR && year <= LAST_YEAR &&
      Number.isInteger(month) && month >= 1 && month <= 12 && (current.year !== year || current.month !== month)) {
      this.setPeriod(module, year, month);
    }
  }

  availableYears(module: string): number[] {
    return availableYears(this.data, module, this.getPeriod(module).year);
  }

  selectYear(module: string, year: number): void {
    this.chooseMonth(module, year, this.getPeriod(module).month);
  }

  stepPeriod(module: string, yearly: boolean, delta: number): void {
    const period = this.getPeriod(module);
    const next = new Date(period.year + (yearly ? delta : 0), period.month - 1 + (yearly ? 0 : delta), 1);
    if (next.getFullYear() >= FIRST_YEAR && next.getFullYear() <= LAST_YEAR) {
      this.setPeriod(module, next.getFullYear(), next.getMonth() + 1);
    }
  }

  private setPeriod(module: string, year: number, month: number): void {
    this.periods.set(module, new PeriodSelection(year, month));
    this.presentationRevision++;
  }

  homeCards(): CardDisplay[] {
    return this.data.home.map((card: HomeCard) => this.makeCard(card.module, card.card, this.moduleName(card.module)));
  }

  overviewCards(): CardDisplay[] {
    const kinds = this.isSalary ? ['monthly', 'composition', 'recent', 'line'] :
      this.active === 'travel' ? ['gallery', 'recent'] : ['monthly', 'recent', 'line'];
    return kinds.map((kind: string) => this.makeCard(this.active, kind, ''));
  }

  statsCards(): CardDisplay[] {
    const kinds = this.isSalary ? ['annual', 'bonus', 'line', 'bars'] : ['annual', 'line', 'bars'];
    return kinds.map((kind: string) => this.makeCard(this.active, kind, ''));
  }

  private makeCard(module: string, kind: string, badge: string): CardDisplay {
    return makeCard(this.data, module, kind, badge, this.getPeriod(module));
  }

  salaryComposition(module: string): CompositionDisplay {
    return salaryComposition(this.data, this.getPeriod(module));
  }

  metrics(module: string): MetricItem[] {
    return bonusMetrics(this.data, this.getPeriod(module).year);
  }

  bonusRecord(module: string): RecordItem | undefined {
    return bonusRecord(this.data, this.getPeriod(module).year);
  }

  chart(module: string): TrendPoint[] {
    return chartPoints(this.data, module, this.getPeriod(module).year);
  }

  travelEntries(): TravelEntry[] {
    return travelEntries(this.data);
  }

  gallerySelection(home: boolean): string {
    return this.gallerySelections.get(home) ?? '';
  }

  rememberGallerySelection(home: boolean, id: string): void {
    this.gallerySelections.set(home, id);
  }

  records(module: string, filter: string, limit: number = 0): RecordItem[] {
    return records(this.data, module, filter, limit);
  }

  beginRecord(kind: string = 'monthly', id: string = ''): void {
    this.clearMessages();
    const draft = new RecordDraft();
    draft.kind = this.active === 'travel' ? 'travel' : this.isSalary ? kind : 'custom';
    draft.id = id;
    const period = this.getPeriod(this.active);
    draft.year = String(period.year);
    draft.month = String(period.month);
    draft.date = formatDate(new Date());
    if (this.isSalary && id) {
      const row = this.data.salary.find((record: SalaryRecord) => record.id === id);
      if (row) {
        draft.kind = row.kind;
        draft.year = String(row.year);
        draft.month = String(row.month);
        draft.gross = (row.gross / 100).toFixed(2);
        draft.net = (row.net / 100).toFixed(2);
        draft.tax = (row.tax / 100).toFixed(2);
        draft.social = (row.social / 100).toFixed(2);
        draft.base = (row.base / 100).toFixed(2);
        draft.overtime = (row.overtime / 100).toFixed(2);
        draft.performance = (row.performance / 100).toFixed(2);
      }
    } else if (!this.isSalary && id) {
      const row = this.data.entries.find((record: LedgerEntry) => record.id === id && record.module === this.active);
      if (row) {
        draft.title = row.title;
        draft.date = row.date;
        draft.note = row.note;
        if (row.module === 'travel') {
          const trip = row as TravelEntry;
          draft.location = trip.location;
          draft.endDate = trip.endDate;
          draft.photo = trip.photo;
        }
      }
    }
    this.draft = draft;
  }

  async submit(draft: RecordDraft): Promise<boolean> {
    if (this.busy) {
      return false;
    }
    this.clearMessages();
    try {
      if (draft.kind === 'travel') {
        return await this.submitTravel(draft);
      }
      return draft.kind === 'custom' ? await this.submitCustom(draft) : await this.submitSalary(draft);
    } catch (error) {
      this.error = (error as Error).message;
      return false;
    }
  }

  private async submitSalary(draft: RecordDraft): Promise<boolean> {
    const bonus = draft.kind === 'bonus';
    const year = Number(draft.year);
    const month = bonus ? 0 : Number(draft.month);
    requireSalaryPeriod(year, month, bonus);
    const id = salaryPeriodId(year, month);
    if (this.data.salary.some((row: SalaryRecord) => row.id === id && row.id !== draft.id)) {
      throw new Error('该期间已有记录，请从明细中编辑。');
    }
    const gross = parseCents(draft.gross, bonus ? '税前奖金' : '税前收入', true);
    const tax = parseCents(draft.tax, '个人所得税');
    const social = bonus ? 0 : parseCents(draft.social, '社保');
    const net = bonus || !draft.net.trim() ? gross - tax - social : parseCents(draft.net, '实发收入');
    const row: SalaryRecord = {
      id: id, kind: bonus ? 'bonus' : 'monthly', year: year, month: month, gross: gross, net: net, tax: tax, social: social,
      base: bonus ? 0 : parseCents(draft.base, '基本工资'), overtime: bonus ? 0 : parseCents(draft.overtime, '加班工资'),
      performance: bonus ? 0 : parseCents(draft.performance, '绩效奖金')
    };
    requireSalaryAmounts(row);
    const saved = await this.persist(this.withUpdate({ salary: [...this.data.salary.filter((item: SalaryRecord) =>
      item.id !== draft.id), row] }));
    if (saved) {
      this.setPeriod('salary', year, month || this.getPeriod('salary').month);
    }
    return saved;
  }

  private async submitCustom(draft: RecordDraft): Promise<boolean> {
    const title = draft.title.trim();
    const date = draft.date.trim();
    const timestamp = new Date(date);
    if (!title || title.length > 100 || draft.note.length > 1000) {
      throw new Error('请输入 1–100 个字符的标题，备注最多 1000 个字符。');
    }
    if (!/^(20\d\d|2100)-\d\d-\d\d$/.test(date) || Number.isNaN(timestamp.getTime())
      || timestamp.toISOString().slice(0, 10) !== date) {
      throw new Error('请输入有效日期，格式为 YYYY-MM-DD。');
    }
    const row: LedgerEntry = {
      id: draft.id || util.generateRandomUUID(), module: this.active, title: title, date: date, note: draft.note.trim()
    };
    const saved = await this.persist(this.withUpdate({ entries: [...this.data.entries.filter((item: LedgerEntry) => item.id !== row.id), row] }));
    if (saved) {
      this.setPeriod(this.active, Number(date.slice(0, 4)), Number(date.slice(5, 7)));
    }
    return saved;
  }

  private async submitTravel(draft: RecordDraft): Promise<boolean> {
    const trip = makeTravelEntry({
      id: draft.id || util.generateRandomUUID(), title: draft.title, location: draft.location,
      date: draft.date, endDate: draft.endDate, note: draft.note, photo: draft.photo
    });
    const original = this.data.entries.find((row: LedgerEntry) =>
      row.module === 'travel' && row.id === trip.id) as TravelEntry | undefined;
    const oldPhoto = original?.photo ?? '';
    const next = this.withUpdate({ entries: [...this.data.entries.filter((row: LedgerEntry) => row.id !== trip.id), trip] });
    const context = this.photoContext;
    const prepareCover = async (): Promise<void> => {
      if (!context) {
        throw new Error('无法访问封面照片。');
      }
      trip.photo = await TravelPhotos.save(context, draft.pickedPhoto);
    };
    const saved = await this.persist(next, draft.pickedPhoto ? prepareCover : undefined);
    if (context && trip.photo !== oldPhoto) {
      await TravelPhotos.remove(context, saved ? oldPhoto : trip.photo);
    }
    if (saved) {
      this.setPeriod('travel', Number(trip.date.slice(0, 4)), Number(trip.date.slice(5, 7)));
    }
    return saved;
  }

  async removeRecord(id: string): Promise<boolean> {
    if (this.isSalary) {
      return this.persist(this.withUpdate({ salary: this.data.salary.filter((row: SalaryRecord) => row.id !== id) }));
    }
    const row = this.data.entries.find((record: LedgerEntry) => record.module === this.active && record.id === id);
    if (!row) {
      return false;
    }
    const saved = await this.persist(this.withUpdate({ entries: this.data.entries.filter((record: LedgerEntry) => record.id !== id) }));
    if (saved && row.module === 'travel' && this.photoContext) {
      await TravelPhotos.remove(this.photoContext, (row as TravelEntry).photo);
    }
    return saved;
  }

  async importSalary(): Promise<void> {
    this.clearMessages();
    if (this.busy) {
      return;
    }
    try {
      const text = await this.files.pickSalaryCsv();
      if (text === null) {
        return;
      }
      const incoming = SalaryCsv.parse(text);
      const ids = new Set(this.data.salary.map((row: SalaryRecord) => row.id));
      const added = incoming.filter((row: SalaryRecord) => !ids.has(row.id));
      if (!added.length || await this.persist(this.withUpdate({ salary: [...this.data.salary, ...added] }))) {
        this.notice = `已导入 ${added.length} 条，保留已有期间 ${incoming.length - added.length} 条。`;
        const latest = [...added].filter((row: SalaryRecord) => row.month > 0)
          .sort((a: SalaryRecord, b: SalaryRecord) => b.year - a.year || b.month - a.month)[0];
        if (latest) {
          this.setPeriod('salary', latest.year, latest.month);
        }
      }
    } catch (error) {
      this.error = (error as Error).message || '无法导入工资表。';
    }
  }

  async exportSalary(): Promise<void> {
    this.clearMessages();
    try {
      if (await this.files.saveSalaryCsv(SalaryCsv.serialize(this.data.salary))) {
        this.notice = '已导出工资 CSV。';
      }
    } catch (_) {
      this.error = '无法导出工资 CSV。';
    }
  }

  async exportTravel(filter: string): Promise<void> {
    this.clearMessages();
    try {
      const trips = this.travelEntries().filter((trip) => filter === 'all' || trip.date.startsWith(filter + '-'));
      if (trips.length > 0 && await this.files.saveTravelCsv(trips)) {
        this.notice = '已导出游记 CSV。';
      }
    } catch (_) {
      this.error = '无法导出游记 CSV。';
    }
  }
}
