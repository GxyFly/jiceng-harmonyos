import { describe, expect, it } from '@ohos/hypium';
import { GalleryMotion, GalleryPointerVelocity, galleryLayout, galleryMix, galleryPose, galleryRow, gallerySlots } from '../main/ets/viewmodel/GalleryMotion';

function finish(motion: GalleryMotion): void {
  for (let i = 0; i < 240 && motion.moving; i++) {
    motion.tick(1000 / 60);
  }
}

function releaseTrace(offsets: number[], times: number[], releaseMs: number): GalleryMotion {
  const pointer = new GalleryPointerVelocity();
  const motion = new GalleryMotion();
  pointer.start(offsets[0], times[0]);
  motion.beginDrag();
  for (let i = 1; i < offsets.length; i++) {
    pointer.move(offsets[i], times[i]);
    motion.drag(offsets[i], 80);
  }
  motion.release(pointer.velocityAt(releaseMs), 80);
  return motion;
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
      motion.drag(-75, 100);
      expect(galleryMix(motion.position)).assertEqual(0.84375);
      motion.drag(-50, 100);
      expect(galleryMix(motion.position)).assertEqual(0.5);
      motion.drag(-25, 100);
      expect(galleryMix(motion.position)).assertEqual(0.15625);
      motion.release(0, 100);
      expect(motion.target).assertEqual(0);
      finish(motion);
      expect(motion.position).assertEqual(0);
    });

    it('projectsAFlingAndCanInterruptItWithoutJumping', 0, () => {
      const motion = new GalleryMotion();
      motion.beginDrag();
      motion.drag(-80, 100);
      motion.release(-2000, 100);
      expect(motion.target).assertEqual(3);
      motion.tick(16);
      const before = motion.position;
      motion.beginDrag();
      motion.drag(0, 100);
      expect(motion.position).assertEqual(before);
      motion.drag(130, 100);
      motion.release(2100, 100);
      const target = motion.target;
      expect(target < 0).assertTrue();
      finish(motion);
      expect(motion.position).assertEqual(target);
      expect(motion.moving).assertFalse();
    });

    it('matchesTheWebTravelAfterAShortFlickOrASlowDragOfEqualLength', 0, () => {
      const offsets = [0, -10, -22, -36, -46];
      const fast = releaseTrace(offsets, [0, 13, 26, 39, 50], 54);
      const slow = releaseTrace(offsets, [0, 50, 100, 150, 200], 205);
      expect(fast.target).assertEqual(3);
      expect(slow.target).assertEqual(1);
      // Web gallery positions at 50, 100, 200 and 400 ms, in thousandths of a card.
      const frames = [3, 6, 12, 24];
      const fastPositions = [1170, 1687, 2366, 2863];
      const slowPositions = [633, 720, 858, 969];
      for (let frame = 1; frame <= 24; frame++) {
        fast.tick(1000 / 60);
        slow.tick(1000 / 60);
        const index = frames.indexOf(frame);
        if (index >= 0) {
          expect(Math.round(fast.position * 1000)).assertEqual(fastPositions[index]);
          expect(Math.round(slow.position * 1000)).assertEqual(slowPositions[index]);
        }
      }
    });

    it('usesOnlyRecentMotionForAHeldOrReversedFlick', 0, () => {
      const held = releaseTrace([0, -10, -22, -36, -46], [0, 13, 26, 39, 50], 155);
      expect(held.target).assertEqual(1);
      const reversed = releaseTrace([0, -28, -60, -82, -70, -34, -10, 16, 32],
        [0, 40, 70, 100, 120, 145, 165, 190, 205], 209);
      expect(reversed.target).assertEqual(-3);
      reversed.tick(1000 / 60);
      expect(reversed.position < -0.4).assertTrue();
    });

    it('keepsTheFirstCrossingAndUsesEventTimeAcrossBatchedMoves', 0, () => {
      const pointer = new GalleryPointerVelocity();
      pointer.start(80, 100);
      pointer.move(87, 110);
      expect(pointer.velocityAt(111)).assertEqual(0);
      pointer.move(88, 112);
      expect(pointer.velocityAt(113)).assertEqual(500);
      pointer.move(96, 112);
      pointer.move(160, 109);
      expect(pointer.velocityAt(113)).assertEqual(1000);
      expect(pointer.velocityAt(111)).assertEqual(1000);
      expect(pointer.velocityAt(216)).assertEqual(1000);
      expect(pointer.velocityAt(217)).assertEqual(0);
      pointer.start(50, 300);
      expect(pointer.velocityAt(305)).assertEqual(0);
      pointer.move(30, 319);
      pointer.move(9, 405);
      expect(Math.round(pointer.velocityAt(406))).assertEqual(-390);
      pointer.move(-10, 406);
      expect(Math.round(pointer.velocityAt(407))).assertEqual(-460);
    });

    it('preservesTheFlickAcrossStationaryPacketsAndAnEarlierUpTimestamp', 0, () => {
      const pointer = new GalleryPointerVelocity();
      pointer.start(246, 694);
      pointer.move(236, 707);
      pointer.move(224, 720);
      pointer.move(210, 733);
      pointer.move(200, 744);
      pointer.move(200, 752);
      pointer.move(200, 770);
      pointer.move(200, 787);
      pointer.move(240, 765); // A late history packet must not reverse the swipe.
      expect(pointer.velocityAt(747)).assertEqual(-920);
      pointer.move(200, 848);
      expect(pointer.velocityAt(834)).assertEqual(-920);
      pointer.move(200, 849);
      expect(pointer.velocityAt(840)).assertEqual(0);
    });

    it('usesTheWebFlingThresholdInBothDirections', 0, () => {
      const motion = new GalleryMotion();
      for (const direction of [-1, 1]) {
        motion.reset(0);
        motion.beginDrag();
        motion.drag(direction * 16, 80);
        motion.release(direction * 520, 80);
        expect(motion.target).assertEqual(0);
        motion.reset(0);
        motion.beginDrag();
        motion.drag(direction * 16, 80);
        motion.release(direction * 521, 80);
        expect(motion.target).assertEqual(-direction);
      }
    });
  });
}
