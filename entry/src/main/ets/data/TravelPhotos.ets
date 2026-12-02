import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

const PHOTO_ID = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i;
const MAX_INPUT_BYTES: number = 24000000;
const LONG_EDGE: number = 1200;
const FILE_EXISTS: number = 13900015;

export class TravelPhotos {
  static path(context: common.UIAbilityContext, id: string): string {
    if (!PHOTO_ID.test(id)) {
      throw new Error('封面照片编号无效。');
    }
    return `${context.filesDir}/travel-photos/${id}.jpg`;
  }

  static async pick(): Promise<string | null> {
    const options = new photoAccessHelper.PhotoSelectOptions();
    options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    options.maxSelectNumber = 1;
    const picker = new photoAccessHelper.PhotoViewPicker();
    const selection = await picker.select(options);
    return selection.photoUris.length ? selection.photoUris[0] : null;
  }

  private static async orient(map: image.PixelMap, source: image.ImageSource): Promise<void> {
    let orientation = '';
    try {
      orientation = (await source.getImageProperty(image.PropertyKey.ORIENTATION)).toLowerCase();
    } catch (_) {
      return;
    }
    if (['top-right', 'left-top', 'right-bottom', '2', '5', '7'].includes(orientation)) {
      await map.flip(true, false);
    } else if (orientation === 'bottom-left' || orientation === '4') {
      await map.flip(false, true);
    }
    if (orientation === 'bottom-right' || orientation === '3') {
      await map.rotate(180);
    } else if (['right-top', 'right-bottom', '6', '7'].includes(orientation)) {
      await map.rotate(90);
    } else if (['left-top', 'left-bottom', '5', '8'].includes(orientation)) {
      await map.rotate(270);
    }
  }

  private static async encode(source: image.ImageSource): Promise<ArrayBuffer> {
    const info = await source.getImageInfo();
    const scale = Math.min(1, LONG_EDGE / Math.max(info.size.width, info.size.height));
    const map = await source.createPixelMap({
      desiredSize: {
        width: Math.max(1, Math.round(info.size.width * scale)),
        height: Math.max(1, Math.round(info.size.height * scale))
      },
      editable: true
    });
    try {
      await TravelPhotos.orient(map, source);
      const packer = image.createImagePacker();
      try {
        return await packer.packToData(map, { format: 'image/jpeg', quality: 84 });
      } finally {
        await packer.release();
      }
    } finally {
      await map.release();
    }
  }

  private static async readCover(uri: string): Promise<ArrayBuffer> {
    const input = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const stat = await fileIo.stat(input.fd);
      if (stat.size > MAX_INPUT_BYTES) {
        throw new Error('请选择小于 24 MB 的照片。');
      }
      const source = image.createImageSource(input.fd);
      try {
        return await TravelPhotos.encode(source);
      } catch (_) {
        throw new Error('无法读取照片，请重新选择图片。');
      } finally {
        await source.release();
      }
    } finally {
      await fileIo.close(input);
    }
  }

  static async save(context: common.UIAbilityContext, uri: string): Promise<string> {
    const bytes = await TravelPhotos.readCover(uri);
    const id = util.generateRandomUUID();
    try {
      await fileIo.mkdir(`${context.filesDir}/travel-photos`, true);
    } catch (error) {
      if ((error as BusinessError).code !== FILE_EXISTS) {
        throw error as Error;
      }
    }
    const output = await fileIo.open(TravelPhotos.path(context, id),
      fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
    try {
      try {
        let written = 0;
        while (written < bytes.byteLength) {
          const count = await fileIo.write(output.fd, written === 0 ? bytes : bytes.slice(written));
          if (count <= 0) {
            throw new Error('照片未完整写入。');
          }
          written += count;
        }
        await fileIo.fsync(output.fd);
      } finally {
        await fileIo.close(output);
      }
      return id;
    } catch (_) {
      await TravelPhotos.remove(context, id);
      throw new Error('无法保存封面照片，请重试。');
    }
  }

  static async remove(context: common.UIAbilityContext, id: string): Promise<void> {
    if (PHOTO_ID.test(id)) {
      try {
        await fileIo.unlink(TravelPhotos.path(context, id));
      } catch (_) {
        console.warn('未能清理游记封面文件。');
      }
    }
  }
}
