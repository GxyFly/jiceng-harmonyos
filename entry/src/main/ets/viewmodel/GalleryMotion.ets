function clamp(value: number, low: number, high: number): number {
  return Math.max(low, Math.min(value, high));
}

function smoothstep(value: number): number {
  return value * value * (3 - 2 * value);
}

// Slots run in both directions; only the lookup into the actual trips wraps.
export function galleryRow(slot: number, total: number): number {
  return total > 0 ? ((slot % total) + total) % total : -1;
}

export function gallerySlots(progress: number): number[] {
  const nearest = Math.round(progress);
  return [nearest - 2, nearest - 1, nearest, nearest + 1, nearest + 2];
}

export function galleryMix(progress: number): number {
  return smoothstep(progress - Math.floor(progress));
}

export function galleryPaintOrder(slot: number, progress: number, evenOnTop: boolean): number {
  const parity = evenOnTop ? 0 : 1;
  const front = 2 * Math.round((progress - parity) / 2) + parity;
  // The front card changes only at an integer where this whole layer is transparent.
  // Half-slot distance bands keep the other cards in depth order using integer z-indices.
  return slot === front ? 1 : -Math.ceil(2 * Math.abs(slot - progress));
}

export interface GalleryLayout {
  stageHeight: number;
  cardWidth: number;
  cardHeight: number;
  spacing: number;
}

export function galleryLayout(stageWidth: number): GalleryLayout {
  // The embedded stage excludes the page gutters and the 1vp card border on each side.
  const viewportWidth = stageWidth + 32;
  const width = Math.min(stageWidth, 790);
  const stageHeight = viewportWidth <= 740 ? clamp(viewportWidth * 0.72, 265, 340) :
    clamp(viewportWidth * 0.45, 275, 430);
  const cardWidth = stageWidth <= 740 ? clamp(width * 0.54, 162, 225) : clamp(width * 0.46, 208, 360);
  return {
    stageHeight: stageHeight, cardWidth: cardWidth, cardHeight: Math.min(stageHeight - 34, 392),
    spacing: Math.max(1, Math.round(cardWidth) * (width < 520 ? 0.45 : 0.54))
  };
}

export interface GalleryPose {
  x: number;
  z: number;
  angle: number;
  scale: number;
  alpha: number;
  captionAlpha: number;
}

export function galleryPose(slot: number, progress: number, spacing: number): GalleryPose {
  const distance = slot - progress;
  const magnitude = Math.abs(distance);
  const depth = Math.hypot(magnitude, 0.24) - 0.24;
  const spread = 0.66 * magnitude + 0.34 * (1 - Math.exp(-magnitude * 1.65)) / (1 - Math.exp(-1.65));
  const edge = clamp((2.5 - magnitude) / 0.5, 0, 1);
  return {
    x: Math.sign(distance) * spread * spacing,
    z: -depth * 104,
    angle: -Math.tanh(distance * 0.82) * 45,
    scale: 1 - clamp(depth, 0, 2.5) * 0.055,
    alpha: clamp(1 - 0.16 * depth * depth, 0, 1) * smoothstep(edge),
    captionAlpha: clamp(1 - magnitude * 0.62, 0, 1)
  };
}

const VELOCITY_WINDOW_MS: number = 105;

interface PointerSample {
  x: number;
  timeMs: number;
}

export class GalleryPointerVelocity {
  private samples: PointerSample[] = [];
  private lastObservedMs: number = 0;

  start(x: number, timeMs: number): void {
    this.samples = [{ x: x, timeMs: timeMs }];
    this.lastObservedMs = timeMs;
  }

  move(x: number, timeMs: number): void {
    const last = this.samples[this.samples.length - 1];
    if (!last || timeMs < this.lastObservedMs) {
      return;
    }
    this.lastObservedMs = timeMs;
    // Stationary touch packets measure the pause without diluting the final swipe.
    if (x === last.x) {
      return;
    }
    // Keep the actual touch-down as the origin until the horizontal pan is recognised.
    if (this.samples.length === 1 && Math.abs(x - last.x) < 8) {
      return;
    }
    if (this.samples.length > 1 && timeMs === last.timeMs) {
      last.x = x;
      return;
    }
    this.samples.push({ x: x, timeMs: timeMs });
    while (this.samples.length > 2 && timeMs - this.samples[0].timeMs > VELOCITY_WINDOW_MS) {
      this.samples.shift();
    }
  }

  velocityAt(timeMs: number): number {
    if (this.samples.length < 2) {
      return 0;
    }
    const first = this.samples[0];
    const last = this.samples[this.samples.length - 1];
    // An up packet can be timestamped earlier than the last coalesced move.
    const age = Math.max(timeMs, this.lastObservedMs) - last.timeMs;
    if (age >= VELOCITY_WINDOW_MS) {
      return 0;
    }
    // Input timestamps are milliseconds; GalleryMotion expects vp per second.
    return (last.x - first.x) * 1000 / Math.max(16, last.timeMs - first.timeMs);
  }
}

export class GalleryMotion {
  position: number;
  target: number;
  dragging: boolean = false;
  moving: boolean = false;
  private dragOrigin: number = 0;
  private velocity: number = 0;

  constructor(start: number = 0) {
    this.position = start;
    this.target = start;
  }

  reset(slot: number): void {
    this.target = slot;
    this.settle();
  }

  settle(): void {
    this.position = this.target;
    this.velocity = 0;
    this.dragging = false;
    this.moving = false;
  }

  beginDrag(): void {
    this.dragOrigin = this.position;
    this.velocity = 0;
    this.moving = false;
    this.dragging = true;
  }

  drag(offsetX: number, spacing: number): void {
    if (!this.dragging) {
      return;
    }
    this.position = this.dragOrigin + clamp(-offsetX / Math.max(1, spacing), -3, 3);
  }

  release(velocityX: number, spacing: number): void {
    if (!this.dragging) {
      return;
    }
    this.velocity = Math.abs(velocityX) > 520 ? clamp(-velocityX / Math.max(1, spacing), -13, 13) : 0;
    this.select(Math.round(this.position + this.velocity * 0.18));
  }

  select(slot: number): void {
    this.dragging = false;
    this.target = slot;
    this.moving = this.position !== this.target || this.velocity !== 0;
  }

  step(delta: number): void {
    this.select((this.dragging ? Math.round(this.position) : this.target) + delta);
  }

  // Advance one display frame in bounded substeps so a delayed frame stays stable.
  tick(elapsedMs: number): boolean {
    if (!this.moving) {
      return false;
    }
    const elapsed = clamp(elapsedMs / 1000, 0, 0.045);
    const slices = Math.max(1, Math.ceil(elapsed * 120));
    const dt = elapsed / slices;
    for (let index = 0; index < slices; index++) {
      this.velocity += ((this.target - this.position) * 132 - this.velocity * 24) * dt;
      this.position += this.velocity * dt;
    }
    if (Math.abs(this.target - this.position) < 0.002 && Math.abs(this.velocity) < 0.025) {
      this.settle();
    }
    return this.moving;
  }
}
