import { common } from '@kit.AbilityKit';
import { accessibility } from '@kit.AccessibilityKit';
import { FrameCallback } from '@kit.ArkUI';
import { KeyCode } from '@kit.InputKit';
import { TravelEntry } from '../domain/Travel';
import { GalleryItem, galleryItems } from '../viewmodel/GalleryItem';
import { GalleryMotion, galleryLayout, galleryRow } from '../viewmodel/GalleryMotion';
import { TravelGalleryStage } from './TravelGalleryStage';

class GalleryFrame extends FrameCallback {
  private readonly advance: (timeNs: number) => void;

  constructor(advance: (timeNs: number) => void) {
    super();
    this.advance = advance;
  }
  onFrame(timeNs: number): void {
    this.advance(timeNs);
  }
}

@ComponentV2
export struct TravelGallery {
  @Param entries: TravelEntry[] = [];
  @Param home: boolean = false;
  @Param rememberedId: string = '';
  @Event onOpen: (id: string) => void = () => {};
  @Event onSettled: (id: string) => void = () => {};
  @Local private items: GalleryItem[] = [];
  @Local private progress: number = 0;
  @Local private selected: number = 0;
  @Local private stageWidth: number = 336;
  private motion: GalleryMotion = new GalleryMotion();
  private frame: GalleryFrame = new GalleryFrame((timeNs: number) => this.advance(timeNs));
  private framePending: boolean = false;
  private lastFrameNs: number = 0;
  private active: boolean = false;
  private reducedMotion: boolean = false;
  private ignoreTapsUntil: number = 0;
  private onReducedMotion = (enabled: boolean): void => {
    this.reducedMotion = enabled;
    if (enabled && this.motion.moving) {
      this.motion.settle();
      this.updateFrame();
    }
  };

  aboutToAppear(): void {
    this.active = true;
    this.loadItems();
    accessibility.onAnimationReduceStateChange(this.onReducedMotion);
    accessibility.isAnimationReduceEnabled().then((enabled: boolean) => {
      if (this.active) {
        this.onReducedMotion(enabled);
      }
    }).catch(() => {});
  }

  aboutToDisappear(): void {
    this.active = false;
    accessibility.offAnimationReduceStateChange(this.onReducedMotion);
  }

  @Monitor('entries')
  private loadItems(): void {
    const previous = this.items[this.selected]?.id ?? this.rememberedId;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.items = galleryItems(this.entries, context);
    const index = this.items.findIndex((item: GalleryItem) => item.id === previous);
    this.motion.reset(index >= 0 ? index : this.entries.length === 0 ? 1 : 0);
    this.updateFrame();
  }

  private updateFrame(): void {
    this.progress = this.motion.position;
    if (!this.motion.dragging && !this.motion.moving) {
      this.selected = galleryRow(this.motion.target, this.items.length);
      const item = this.items[this.selected];
      if (item) {
        this.onSettled(item.id);
      }
    }
  }

  private advance(timeNs: number): void {
    this.framePending = false;
    if (!this.active) {
      return;
    }
    if (this.motion.dragging) {
      this.updateFrame();
      return;
    }
    if (!this.motion.moving) {
      return;
    }
    const elapsedMs = this.lastFrameNs ? (timeNs - this.lastFrameNs) / 1000000 : 0;
    this.lastFrameNs = timeNs;
    this.motion.tick(elapsedMs);
    this.updateFrame();
    this.scheduleFrame();
  }

  private scheduleFrame(): void {
    if ((this.motion.moving || this.motion.dragging) && !this.framePending) {
      this.framePending = true;
      this.getUIContext().postFrameCallback(this.frame);
    }
  }

  private animate(): void {
    if (this.reducedMotion) {
      this.motion.settle();
    }
    this.lastFrameNs = 0;
    this.updateFrame();
    this.scheduleFrame();
  }

  private step(delta: number): void {
    this.motion.step(delta);
    this.animate();
  }

  private tapCard(slot: number): void {
    if (this.motion.dragging || Date.now() < this.ignoreTapsUntil) {
      return;
    }
    if (this.motion.moving || slot !== this.motion.target) {
      this.motion.select(slot);
      this.animate();
      return;
    }
    const item = this.items[this.selected];
    if (item && !item.demo) {
      this.onOpen(item.id);
    }
  }

  private drag(offsetX: number): void {
    this.motion.drag(offsetX, galleryLayout(this.stageWidth).spacing);
    if (!this.reducedMotion) {
      this.scheduleFrame();
    }
  }

  private release(velocityX: number): void {
    if (!this.motion.dragging) {
      return;
    }
    this.ignoreTapsUntil = Date.now() + 260;
    this.motion.release(this.reducedMotion ? 0 : velocityX, galleryLayout(this.stageWidth).spacing);
    this.animate();
  }

  @Builder
  private arrow(delta: number) {
    Button(delta < 0 ? '‹' : '›', { type: ButtonType.Normal, stateEffect: false })
      .width(42).height(42).padding(0).backgroundColor(Color.Transparent)
      .fontColor('#22252B').fontSize(24).fontWeight(FontWeight.Bold)
      .accessibilityText(delta < 0 ? '上一张' : '下一张')
      .onClick(() => this.step(delta))
  }

  build() {
    Column() {
      Row() {
        Text('旅行画廊').fontSize(17).fontColor('#22252B').fontWeight(FontWeight.Bold)
        Blank()
        if (this.entries.length === 0) {
          Text('示例').fontSize(11).fontColor('#495361').fontWeight(FontWeight.Medium)
            .padding({ left: 9, right: 9, top: 6, bottom: 6 })
            .borderRadius(20).backgroundColor('#EDF0F4')
        }
      }
      .width('100%').padding({ left: 16, right: 16 }).margin({ bottom: 5 })
      Stack() {
        if (this.items.length > 0) {
          TravelGalleryStage({
            items: this.items, progress: this.progress, stageWidth: this.stageWidth,
            onSelect: (slot: number) => this.tapCard(slot),
            onPanBegin: () => this.motion.beginDrag(),
            onDrag: (offsetX: number) => this.drag(offsetX),
            onRelease: (velocityX: number) => this.release(velocityX)
          })
        }
      }
      .width('100%').constraintSize({ maxWidth: 790 }).height(galleryLayout(this.stageWidth).stageHeight)
      .onSizeChange((_old: SizeOptions, size: SizeOptions) => {
        const width = Number(size.width);
        if (width > 0) {
          this.stageWidth = width;
        }
      })
      if (this.items.length > 1) {
        Row({ space: 13 }) {
          this.arrow(-1)
          Text((this.selected + 1) + ' / ' + this.items.length)
            .constraintSize({ minWidth: 48 }).textAlign(TextAlign.Center).fontSize(12).fontColor('#565E69')
          this.arrow(1)
        }
        .margin({ top: 1 }).width('100%').justifyContent(FlexAlign.Center)
        .padding({ left: this.home ? 36 : 0, right: this.home ? 36 : 0 })
      }
    }
    .width('100%').padding({ top: 15, bottom: 12 })
    .backgroundColor('#FFFFFF').borderRadius(19).border({ width: 1, color: '#DCE1EA', radius: 19 })
    .clip(true).shadow({ radius: 14, offsetY: 6, color: '#10283447' })
    .onKeyEvent((event: KeyEvent): boolean => {
      if (event.type === KeyType.Down &&
        (event.keyCode === KeyCode.KEYCODE_DPAD_LEFT || event.keyCode === KeyCode.KEYCODE_DPAD_RIGHT)) {
        this.step(event.keyCode === KeyCode.KEYCODE_DPAD_LEFT ? -1 : 1);
        return true;
      }
      return false;
    })
  }
}
