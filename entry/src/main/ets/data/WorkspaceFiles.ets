import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo, picker } from '@kit.CoreFileKit';
import { TravelEntry } from '../domain/Travel';

const MAX_CSV_BYTES: number = 512000;
const READ_CHUNK_BYTES: number = 65536;

function csvField(value: string): string {
  const safe = /^[=+\-@\t\r]/.test(value) ? "'" + value : value;
  return '"' + safe.replace(/"/g, '""') + '"';
}

export class WorkspaceFiles {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async pickSalaryCsv(): Promise<string | null> {
    const browser: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);
    const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['工资 CSV|.csv'];
    const uris: string[] = await browser.select(options);
    if (uris.length === 0) {
      return null;
    }
    const input: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    try {
      const stat: fileIo.Stat = await fileIo.stat(input.fd);
      if (!stat.isFile() || stat.size > MAX_CSV_BYTES) {
        throw new Error('请选择不超过 512000 字节的工资 CSV 文件');
      }
      const bytes: Uint8Array = new Uint8Array(stat.size);
      let position: number = 0;
      while (position < bytes.length) {
        const chunk: ArrayBuffer = new ArrayBuffer(Math.min(READ_CHUNK_BYTES, bytes.length - position));
        const count: number = await fileIo.read(input.fd, chunk);
        if (count === 0) {
          throw new Error('文件读取未完成，请重新选择工资 CSV');
        }
        bytes.set(new Uint8Array(chunk, 0, count), position);
        position += count;
      }
      const decoder: util.TextDecoder = util.TextDecoder.create('utf-8', { fatal: true });
      return decoder.decodeToString(bytes);
    } finally {
      await fileIo.close(input);
    }
  }

  async saveSalaryCsv(text: string): Promise<boolean> {
    return this.saveCsv(text, 'Salary.csv');
  }

  async saveTravelCsv(trips: TravelEntry[]): Promise<boolean> {
    const lines: string[] = ['开始日期,结束日期,名称,地点,备注'];
    for (const trip of trips) {
      lines.push([trip.date, trip.endDate, trip.title, trip.location, trip.note].map(csvField).join(','));
    }
    return this.saveCsv('\uFEFF' + lines.join('\r\n'), '游记.csv');
  }

  private async saveCsv(text: string, fileName: string): Promise<boolean> {
    const browser: picker.DocumentViewPicker = new picker.DocumentViewPicker(this.context);
    const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
    options.newFileNames = [fileName];
    const uris: string[] = await browser.save(options);
    if (uris.length === 0) {
      return false;
    }
    const output: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      const bytes: Uint8Array = util.TextEncoder.create('utf-8').encodeInto(text);
      const buffer: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
      let written: number = 0;
      while (written < buffer.byteLength) {
        const count: number = await fileIo.write(output.fd, buffer.slice(written));
        if (count <= 0) {
          throw new Error('CSV 未完整写入');
        }
        written += count;
      }
      return true;
    } finally {
      await fileIo.close(output);
    }
  }
}
