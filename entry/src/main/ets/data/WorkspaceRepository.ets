import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { createWorkspace, Workspace } from '../domain/Workspace';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'jiceng.db',
  securityLevel: relationalStore.SecurityLevel.S3,
  encrypt: true
};
const WORKSPACE_TABLE: string = 'app_workspace';
const WORKSPACE_KEY: number = 1;
const CREATE_TABLE: string =
  'CREATE TABLE IF NOT EXISTS app_workspace (id INTEGER PRIMARY KEY, payload TEXT NOT NULL)';
const UPSERT_WORKSPACE: string =
  'INSERT INTO app_workspace (id, payload) VALUES (?, ?) ON CONFLICT(id) DO UPDATE SET payload = excluded.payload';

export class WorkspaceRepository {
  private readonly context: common.UIAbilityContext;
  private opening: Promise<relationalStore.RdbStore> | undefined = undefined;
  private pendingWrite: Promise<void> = Promise.resolve();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<Workspace> {
    await this.pendingWrite;
    const store: relationalStore.RdbStore = await this.getStore();
    const query: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(WORKSPACE_TABLE);
    query.equalTo('id', WORKSPACE_KEY);
    const result: relationalStore.ResultSet = await store.query(query, ['payload']);
    try {
      if (!result.goToFirstRow()) {
        return createWorkspace();
      }
      const payload: string = result.getString(result.getColumnIndex('payload'));
      return JSON.parse(payload) as Workspace;
    } finally {
      result.close();
    }
  }

  async save(workspace: Workspace): Promise<void> {
    const payload: string = JSON.stringify(workspace);
    const write: Promise<void> = this.pendingWrite.then(async () => {
      const store: relationalStore.RdbStore = await this.getStore();
      await store.executeSql(UPSERT_WORKSPACE, [WORKSPACE_KEY, payload]);
    });
    this.pendingWrite = write.catch(() => {
    });
    await write;
  }

  private async getStore(): Promise<relationalStore.RdbStore> {
    const opening: Promise<relationalStore.RdbStore> = this.opening ?? this.openStore();
    this.opening = opening;
    try {
      return await opening;
    } catch (error) {
      if (this.opening === opening) {
        this.opening = undefined;
      }
      throw error as Error;
    }
  }

  private async openStore(): Promise<relationalStore.RdbStore> {
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(this.context, STORE_CONFIG);
    await store.executeSql(CREATE_TABLE);
    return store;
  }
}
