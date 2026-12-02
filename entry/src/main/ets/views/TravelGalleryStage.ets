import { matrix4 } from '@kit.ArkUI';
import { GalleryItem } from '../viewmodel/GalleryItem';
import { GalleryLayout, GalleryPointerVelocity, GalleryPose, galleryLayout, galleryMix, galleryPose, galleryRow, gallerySlots } from '../viewmodel/GalleryMotion';

const CAMERA_DISTANCE: number = 950;

@ComponentV2
struct TravelGalleryFace {
  @Require @Param item: GalleryItem;
  @Require @Param pose: GalleryPose;
  @Require @Param geometry: GalleryLayout;
  @Param stageWidth: number = 358;
  @Param paintFace: boolean = true;
  @Param interactive: boolean = false;
  @Param order: number = 0;
  @Event onSelect: () => void = () => {};

  @Computed
  get projection(): matrix4.Matrix4Transit {
    // Project the entire tilted face from one camera at the center of the stage.
    // Matrix translations and the perspective coefficient use physical pixels.
    const theta = this.pose.angle * Math.PI / 180;
    const distance = CAMERA_DISTANCE - this.pose.z;
    const projectedScale = this.pose.scale * CAMERA_DISTANCE / distance;
    const w = Math.sin(theta) * this.pose.scale / this.getUIContext().vp2px(distance);
    const offset = this.getUIContext().vp2px(this.pose.x * CAMERA_DISTANCE / distance);
    return matrix4.init([
      Math.cos(theta) * projectedScale, 0, 0, w,
      0, projectedScale, 0, 0,
      0, 0, 1, 0,
      offset, 0, 0, 1
    ]);
  }

  @Computed
  get ink(): string {
    return this.item.photoUri ? '12171E' : this.item.fallbackInk;
  }

  @Computed
  get titleSize(): number {
    return Math.min(35, Math.max(22, (this.stageWidth + 32) * 0.033));
  }

  @Computed
  get subtitleSize(): number {
    return Math.min(12, Math.max(10, (this.stageWidth + 32) * 0.012));
  }

  @Computed
  get compact(): boolean {
    return this.stageWidth <= 740;
  }

  @Builder
  private caption() {
    Column({ space: this.compact ? 5 : 6 }) {
      Text(this.item.title)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center).fontFamily('serif').fontWeight(FontWeight.Bold)
        .fontColor('#FFF5E0').fontSize(this.titleSize).letterSpacing(this.titleSize * 0.085)
        .lineHeight(this.titleSize * 1.14)
        .textShadow([{ radius: 4, offsetY: 2, color: '#99000000' }, { radius: 18, offsetY: 4, color: '#77000000' }])
      Row()
        .width(24).height(1)
        .linearGradient({ direction: GradientDirection.Right, colors: [[Color.Transparent, 0], ['#D4F8DFA9', 0.5], [Color.Transparent, 1]] })
      Text(this.item.subtitle)
        .width('100%').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center).fontWeight(FontWeight.Medium).fontColor('#F3E8D7')
        .fontSize(this.subtitleSize).letterSpacing(this.subtitleSize * 0.065)
        .textShadow({ radius: 4, offsetY: 2, color: '#99000000' })
    }
    .width('100%')
    .padding(this.compact ? { left: 10, right: 10, bottom: 15 } : { left: 16, right: 16, bottom: 21 })
    .opacity(this.pose.captionAlpha)
  }

  build() {
    Stack() {
      if (this.paintFace) {
        Stack({ alignContent: Alignment.Bottom }) {
          Image(this.item.photoUri || this.item.fallbackCover)
            .alt(this.item.fallbackCover)
            .width('100%').height('100%')
            .objectFit(this.item.photoUri ? ImageFit.Cover : ImageFit.Fill)
          Row().width('100%').height('100%')
            .linearGradient({
              direction: GradientDirection.Bottom,
              colors: [['#00' + this.ink, 0.43], ['#26' + this.ink, 0.64], ['#91' + this.ink, 0.86], ['#DB' + this.ink, 1]]
            })
          this.caption()
        }
        .width('100%').height('100%')
        .backgroundColor('#263E49')
        .borderRadius(this.compact ? 17 : 22).clip(true)
        .border({ width: 1, color: '#AEFFFFFF', radius: this.compact ? 17 : 22 })
        .shadow({ radius: this.getUIContext().vp2px(34), offsetY: this.getUIContext().vp2px(13), color: '#40152432' })
        .opacity(this.pose.alpha)
      } else {
        Row().width('100%').height('100%').backgroundColor(Color.Transparent)
      }
    }
    .width(this.geometry.cardWidth).height(this.geometry.cardHeight)
    .transform3D(this.projection)
    .zIndex(this.order)
    .accessibilityGroup(this.interactive)
    .accessibilityLevel(this.interactive ? 'yes' : 'no-hide-descendants')
    .accessibilityText(this.item.accessibilityLabel)
    .accessibilityRole(AccessibilityRoleType.BUTTON)
    .hitTestBehavior(this.interactive ? HitTestMode.Block : HitTestMode.None)
    .onClick(() => { if (this.interactive) { this.onSelect(); } })
  }
}

@ComponentV2
struct GalleryPair {
  @Require @Param items: GalleryItem[];
  @Require @Param geometry: GalleryLayout;
  @Param progress: number = 0;
  @Param stageWidth: number = 358;
  @Param evenOnTop: boolean = true;

  private slot(even: boolean): number {
    const lower = Math.floor(this.progress);
    return (lower % 2 === 0) === even ? lower : lower + 1;
  }

  build() {
    Stack() {
      TravelGalleryFace({
        item: this.items[galleryRow(this.slot(!this.evenOnTop), this.items.length)],
        pose: galleryPose(this.slot(!this.evenOnTop), this.progress, this.geometry.spacing),
        geometry: this.geometry, stageWidth: this.stageWidth
      })
      TravelGalleryFace({
        item: this.items[galleryRow(this.slot(this.evenOnTop), this.items.length)],
        pose: galleryPose(this.slot(this.evenOnTop), this.progress, this.geometry.spacing),
        geometry: this.geometry, stageWidth: this.stageWidth
      })
    }
    .width('100%').height('100%')
    .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}

@ComponentV2
export struct TravelGalleryStage {
  @Param items: GalleryItem[] = [];
  @Param progress: number = 0;
  @Param stageWidth: number = 358;
  @Event onSelect: (slot: number) => void = () => {};
  @Event onPanBegin: () => void = () => {};
  @Event onDrag: (offsetX: number) => void = () => {};
  @Event onRelease: (velocityX: number) => void = () => {};
  private pointerVelocity: GalleryPointerVelocity = new GalleryPointerVelocity();
  private pointerId: number = -1;

  private sampleTouch(event: TouchEvent): void {
    const timeMs = event.timestamp / 1000000;
    if (event.type === TouchType.Down && this.pointerId < 0) {
      const down = event.changedTouches[0];
      if (down) {
        this.pointerId = down.id;
        this.pointerVelocity.start(down.windowX, timeMs);
      }
      return;
    }
    if (event.type === TouchType.Cancel) {
      this.pointerId = -1;
      return;
    }
    const point = event.changedTouches.find((touch: TouchObject) => touch.id === this.pointerId);
    if (!point) {
      return;
    }
    if (event.type === TouchType.Move) {
      // A fast flick can fit entirely between two rendered frames.
      for (const sample of event.getHistoricalPoints()) {
        if (sample.touchObject.id === this.pointerId) {
          this.pointerVelocity.move(sample.touchObject.windowX, sample.timestamp / 1000000);
        }
      }
      this.pointerVelocity.move(point.windowX, timeMs);
    } else if (event.type === TouchType.Up) {
      this.pointerId = -1;
    }
  }

  @Computed
  get geometry(): GalleryLayout {
    return galleryLayout(this.stageWidth);
  }

  @Computed
  get evenWeight(): number {
    const incoming = galleryMix(this.progress);
    return Math.floor(this.progress) % 2 === 0 ? 1 - incoming : incoming;
  }

  @Computed
  get edge(): number {
    return this.stageWidth <= 740 ? 0.045 : 0.08;
  }

  private selectAt(x: number, y: number): void {
    const dx = x - this.stageWidth / 2;
    const dy = y - this.geometry.stageHeight / 2;
    const slots = gallerySlots(this.progress).sort((a: number, b: number) =>
      Math.abs(a - this.progress) - Math.abs(b - this.progress));
    for (const slot of slots) {
      const pose = galleryPose(slot, this.progress, this.geometry.spacing);
      const angle = pose.angle * Math.PI / 180;
      const distance = CAMERA_DISTANCE - pose.z;
      const scale = pose.scale * CAMERA_DISTANCE / distance;
      const tilt = Math.sin(angle) * pose.scale / distance;
      // Reverse the projected card plane in vp. Test the frontmost card first
      // so a tap in the overlap selects the face the user actually sees.
      const localX = (dx - pose.x * CAMERA_DISTANCE / distance) / (scale * Math.cos(angle) - dx * tilt);
      const localY = dy * (1 + localX * tilt) / scale;
      if (pose.alpha > 0 && Math.abs(localX) <= this.geometry.cardWidth / 2 &&
        Math.abs(localY) <= this.geometry.cardHeight / 2) {
        this.onSelect(slot);
        return;
      }
    }
  }

  @Builder
  private artwork() {
    Stack() {
      if (this.items.length > 0) {
        ForEach(gallerySlots(this.progress), (slot: number) => {
          TravelGalleryFace({
            item: this.items[galleryRow(slot, this.items.length)],
            pose: galleryPose(slot, this.progress, this.geometry.spacing),
            geometry: this.geometry, stageWidth: this.stageWidth,
            paintFace: slot !== Math.floor(this.progress) && slot !== Math.floor(this.progress) + 1,
            order: 10000 - Math.round(Math.abs(slot - this.progress) * 1000),
            interactive: true, onSelect: () => this.onSelect(slot)
          })
        }, (slot: number) => slot.toString())

        // Both groups have identical geometry but opposite front faces. Blending their
        // premultiplied pixels changes the overlap continuously, including on reversal.
        Stack() {
          GalleryPair({ items: this.items, geometry: this.geometry, progress: this.progress,
            stageWidth: this.stageWidth, evenOnTop: true })
            .opacity(this.evenWeight)
            .blendMode(BlendMode.PLUS, BlendApplyType.OFFSCREEN)
          GalleryPair({ items: this.items, geometry: this.geometry, progress: this.progress,
            stageWidth: this.stageWidth, evenOnTop: false })
            .opacity(1 - this.evenWeight)
            .blendMode(BlendMode.PLUS, BlendApplyType.OFFSCREEN)
        }
        .width('100%').height('100%').zIndex(20000)
        .blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
        .accessibilityLevel('no-hide-descendants').hitTestBehavior(HitTestMode.None)

        Row().width('100%').height('100%').zIndex(20001)
          .linearGradient({ direction: GradientDirection.Right,
            colors: [[Color.Transparent, 0], [Color.Black, this.edge], [Color.Black, 1 - this.edge], [Color.Transparent, 1]] })
          .blendMode(BlendMode.DST_IN, BlendApplyType.OFFSCREEN)
          .accessibilityLevel('no').hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%').height('100%')
    .clip(true).blendMode(BlendMode.SRC_OVER, BlendApplyType.OFFSCREEN)
  }

  build() {
    Stack() {
      this.artwork()
      // Pointer hits use a stable, untransformed surface outside the offscreen
      // compositor. The individually labelled cards handle accessibility clicks.
      Row().width('100%').height('100%').backgroundColor(Color.Transparent)
        .accessibilityLevel('no').focusable(false)
        .onTouch((event: TouchEvent) => this.sampleTouch(event))
        .gesture(GestureGroup(GestureMode.Exclusive,
          PanGesture({ direction: PanDirection.Horizontal, distance: 8 })
            .onActionStart((event: GestureEvent) => {
              this.onPanBegin();
              this.onDrag(event.offsetX);
            })
            .onActionUpdate((event: GestureEvent) => this.onDrag(event.offsetX))
            .onActionEnd((event: GestureEvent) => {
              this.onDrag(event.offsetX);
              const velocity = event.source === SourceType.TouchScreen ?
                this.pointerVelocity.velocityAt(event.timestamp / 1000000) : event.velocityX;
              this.onRelease(velocity);
            })
            .onActionCancel(() => this.onRelease(0)),
          TapGesture().onAction((event: GestureEvent) => {
            const finger = event.fingerList[0];
            if (finger) {
              this.selectAt(finger.localX, finger.localY);
            }
          })
        ))
    }
    .width('100%').constraintSize({ maxWidth: 790 }).height(this.geometry.stageHeight)
  }
}
