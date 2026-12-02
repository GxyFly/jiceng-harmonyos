export interface SalaryRecord {
  id: string;
  kind: string;
  year: number;
  month: number;
  gross: number;
  net: number;
  tax: number;
  social: number;
  base: number;
  overtime: number;
  performance: number;
}

export interface LedgerModule {
  id: string;
  name: string;
}

export interface LedgerEntry {
  id: string;
  module: string;
  title: string;
  date: string;
  note: string;
}

export interface HomeCard {
  module: string;
  card: string;
}

export interface Workspace {
  active: string;
  modules: LedgerModule[];
  salary: SalaryRecord[];
  entries: LedgerEntry[];
  home: HomeCard[];
}

export function createWorkspace(): Workspace {
  const monthly: HomeCard = { module: 'salary', card: 'monthly' };
  const annual: HomeCard = { module: 'salary', card: 'annual' };
  return {
    active: 'salary',
    modules: [],
    salary: [],
    entries: [],
    home: [monthly, annual]
  };
}
