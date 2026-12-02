import { common } from '@kit.AbilityKit';
import { webview } from '@kit.ArkWeb';
import { fileIo } from '@kit.CoreFileKit';
import { TravelPhotos } from '../data/TravelPhotos';
import { TravelEntry } from '../domain/Travel';

const PHOTO_PREFIX: string = 'https://travel.localhost/api/travel-photo/';

class GalleryBridge {
  private readonly open: (id: string) => void;

  constructor(open: (id: string) => void) {
    this.open = open;
  }

  openRecord(id: string): void {
    this.open(id);
  }
}

async function respondWithPhoto(response: WebResourceResponse, path: string): Promise<void> {
  try {
    const input = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
    try {
      const stat = await fileIo.stat(input.fd);
      const buffer = new ArrayBuffer(stat.size);
      let filled = await fileIo.read(input.fd, buffer);
      while (filled < stat.size) {
        const remaining = new ArrayBuffer(stat.size - filled);
        const bytes = await fileIo.read(input.fd, remaining);
        if (bytes === 0) {
          throw new Error('照片读取不完整');
        }
        new Uint8Array(buffer, filled, bytes).set(new Uint8Array(remaining, 0, bytes));
        filled += bytes;
      }
      response.setResponseData(buffer);
      response.setResponseMimeType('image/jpeg');
      response.setResponseHeader([{ headerKey: 'Cache-Control', headerValue: 'private, max-age=31536000, immutable' }]);
      response.setResponseCode(200);
      response.setReasonMessage('OK');
    } finally {
      await fileIo.close(input);
    }
  } catch {
    response.setResponseData('');
    response.setResponseCode(404);
    response.setReasonMessage('Not Found');
  } finally {
    response.setResponseIsReady(true);
  }
}

@ComponentV2
export struct TravelGallery {
  @Param entries: TravelEntry[] = [];
  @Param home: boolean = false;
  @Event onOpen: (id: string) => void = () => {};
  private controller: webview.WebviewController = new webview.WebviewController();
  private ready: boolean = false;
  private bridge: GalleryBridge = new GalleryBridge((id: string): void => {
    if (this.entries.some((entry: TravelEntry) => entry.id === id)) {
      this.onOpen(id);
    }
  });

  @Monitor('entries', 'home')
  private updateGallery(): void {
    if (this.ready) {
      const data = JSON.stringify(this.entries, ['id', 'title', 'location', 'date', 'endDate', 'photo']);
      this.controller.runJavaScript('window.showTravelGallery(' + data + ', ' + this.home.toString() + ')');
    }
  }

  build() {
    Web({ src: $rawfile('travel-gallery/index.html'), controller: this.controller })
      .width('100%')
      .layoutMode(WebLayoutMode.FIT_CONTENT)
      .zoomAccess(false)
      .fileAccess(false)
      .javaScriptAccess(true)
      .javaScriptProxy({ object: this.bridge, name: 'travelHost', methodList: ['openRecord'], controller: this.controller })
      .overScrollMode(OverScrollMode.NEVER)
      .nestedScroll({ scrollUp: NestedScrollMode.PARENT_FIRST, scrollDown: NestedScrollMode.PARENT_FIRST,
        scrollLeft: NestedScrollMode.SELF_ONLY, scrollRight: NestedScrollMode.SELF_ONLY })
      .onPageBegin(() => { this.ready = false; })
      .onPageEnd(() => {
        this.ready = true;
        this.updateGallery();
      })
      .onInterceptRequest((event) => {
        const url = event.request.getRequestUrl();
        if (!url.startsWith(PHOTO_PREFIX)) {
          return null;
        }
        const response = new WebResourceResponse();
        const id = url.slice(PHOTO_PREFIX.length);
        if (/^[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12}$/i.test(id) &&
          this.entries.some((entry: TravelEntry) => entry.photo === id)) {
          const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
          response.setResponseIsReady(false);
          respondWithPhoto(response, TravelPhotos.path(context, id));
        } else {
          response.setResponseData('');
          response.setResponseCode(404);
          response.setReasonMessage('Not Found');
        }
        return response;
      })
      .backgroundColor('#FFFFFF')
      .borderRadius(19)
      .border({ width: 1, color: '#DCE1EA', radius: 19 })
      .clip(true)
      .shadow({ radius: 14, offsetY: 6, color: '#10283447' })
  }
}
