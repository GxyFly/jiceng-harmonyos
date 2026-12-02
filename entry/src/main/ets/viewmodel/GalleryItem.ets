import { common } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { TravelPhotos } from '../data/TravelPhotos';
import { TravelEntry } from '../domain/Travel';
import { travelSubtitle } from './LedgerPresentation';

const COVERS: Resource[] = [
  $r('app.media.travel_lake'), $r('app.media.travel_kyoto'),
  $r('app.media.travel_coast'), $r('app.media.travel_river')
];
const CAPTION_INKS: string[] = ['111E1B', '20110E', '0C1B2B', '0E1D20'];

export class GalleryItem {
  readonly id: string;
  readonly title: string;
  readonly subtitle: string;
  readonly accessibilityLabel: string;
  readonly photoUri: string;
  readonly fallbackCover: Resource;
  readonly fallbackInk: string;
  readonly demo: boolean;

  constructor(id: string = '', title: string = '', subtitle: string = '', coverIndex: number = 0,
    photoUri: string = '', demo: boolean = false) {
    this.id = id;
    this.title = title;
    this.subtitle = subtitle;
    this.accessibilityLabel = title + '，' + subtitle;
    this.photoUri = photoUri;
    this.fallbackCover = COVERS[coverIndex];
    this.fallbackInk = CAPTION_INKS[coverIndex];
    this.demo = demo;
  }
}

const SAMPLES: GalleryItem[] = [
  new GalleryItem('demo-0', '湖畔晨光', '瑞士阿尔卑斯 · 2026.06.12', 0, '', true),
  new GalleryItem('demo-1', '暮色京都', '日本京都 · 2026.04.08', 1, '', true),
  new GalleryItem('demo-2', '地中海岸', '意大利南部 · 2026.08.16', 2, '', true),
  new GalleryItem('demo-3', '山水之间', '广西桂林 · 2026.10.02', 3, '', true)
];

function coverUri(id: string, context?: common.UIAbilityContext): string {
  if (!id || !context) {
    return '';
  }
  try {
    return fileUri.getUriFromPath(TravelPhotos.path(context, id));
  } catch (_) {
    return '';
  }
}

export function galleryItems(entries: TravelEntry[], context?: common.UIAbilityContext): GalleryItem[] {
  if (entries.length === 0) {
    return SAMPLES;
  }
  return entries.map((entry: TravelEntry, index: number) =>
    new GalleryItem(entry.id, entry.title, travelSubtitle(entry), index % COVERS.length, coverUri(entry.photo, context)));
}
