import { describe, expect, it } from '@ohos/hypium';
import { GalleryMotion, galleryLayout, galleryMix, galleryPose, galleryRow, gallerySlots } from '../main/ets/viewmodel/GalleryMotion';

function finish(motion: GalleryMotion): void {
  for (let i = 0; i < 240 && motion.moving; i++) {
    motion.tick(1000 / 60);
  }
}

export default function galleryMotionTests(): void {
  describe('GalleryMotion', () => {
    it('loopsFiveSlotsForShortAndLongAlbumsAcrossBothEnds', 0, () => {
      for (const count of [1, 2, 3, 4, 5, 7]) {
        for (const center of [-count, -1, 0, count]) {
          const slots = gallerySlots(center);
          expect(slots.length).assertEqual(5);
          for (let i = 1; i < slots.length; i++) {
            expect(galleryRow(slots[i], count)).assertEqual((galleryRow(slots[i - 1], count) + 1) % count);
          }
        }
      }
      expect(galleryRow(-1, 7)).assertEqual(6);
      expect(galleryRow(7, 7)).assertEqual(0);
    });

    it('usesTheMobileDimensionsAndFadesBothOutgoingEdgesToZero', 0, () => {
      const layout = galleryLayout(358);
      expect(Math.abs(layout.stageHeight - 280.8) < 0.01).assertTrue();
      expect(Math.abs(layout.cardWidth - 193.32) < 0.01).assertTrue();
      const left = galleryPose(-1, 0, layout.spacing);
      const right = galleryPose(1, 0, layout.spacing);
      expect(left.x).assertEqual(-right.x);
      expect(left.angle).assertEqual(-right.angle);
      expect(left.alpha).assertEqual(right.alpha);
      expect(galleryPose(-2, 0.5, layout.spacing).alpha).assertEqual(0);
      expect(galleryPose(3, 0.5, layout.spacing).alpha).assertEqual(0);
    });

    it('reversesTheOverlapContinuouslyAndSettlesAfterAPause', 0, () => {
      const motion = new GalleryMotion();
      motion.beginDrag();
      motion.drag(-75, 100, 1000);
      expect(galleryMix(motion.position)).assertEqual(0.84375);
      motion.drag(-50, 100, 1010);
      expect(galleryMix(motion.position)).assertEqual(0.5);
      motion.drag(-25, 100, 1020);
      expect(galleryMix(motion.position)).assertEqual(0.15625);
      motion.release(2400, 100, 1300);
      expect(motion.target).assertEqual(0);
      finish(motion);
      expect(motion.position).assertEqual(0);
    });

    it('projectsAFlingAndCanInterruptItWithoutJumping', 0, () => {
      const motion = new GalleryMotion();
      motion.beginDrag();
      motion.drag(-80, 100, 1000);
      motion.release(-2000, 100, 1010);
      expect(motion.target).assertEqual(3);
      motion.tick(16);
      const before = motion.position;
      motion.beginDrag();
      motion.drag(0, 100, 1030);
      expect(motion.position).assertEqual(before);
      motion.drag(130, 100, 1050);
      motion.release(2100, 100, 1060);
      const target = motion.target;
      expect(target < 0).assertTrue();
      finish(motion);
      expect(motion.position).assertEqual(target);
      expect(motion.moving).assertFalse();
    });
  });
}
