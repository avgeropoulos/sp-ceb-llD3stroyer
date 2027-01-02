/**
 * Two small decisions of the motion control's upkeep. PURE: no DOM, no imports.
 *
 *  - probeVerdict: what the title's isSupported() probe may conclude (ui/menus.js probeMotion);
 *  - MotionWatchdog: a gyroscope that is reported but delivers nothing (main.js pumpMotion).
 */

/**
 * What the title's motion probe concludes from isSupported()'s answer.
 * On Android the native bridge has asked the sensor manager, so its answer is final either way.
 * On the web a "no" from a browser that hands out motion access only after a tap
 * (DeviceMotionEvent.requestPermission: iOS Safari, and current Chromium defines it too) proves
 * nothing until the player has tapped Motion, so it stays unknown.
 * @param {boolean} ok isSupported()'s answer
 * @param {string} platformKind ctx.platform.kind: 'android' | 'web'
 * @param {boolean} hasRequestPermission typeof DeviceMotionEvent.requestPermission === 'function'
 * @returns {boolean|null} true: supported; false: not (fall back to touch); null: not known yet
 */
export function probeVerdict(ok, platformKind, hasRequestPermission) {
  if (ok) return true;
  if (platformKind === 'android') return false;
  return hasRequestPermission ? null : false;
}

/** Seconds of a fight without one sensor sample before the motion control is given up. */
export const STARVE_S = 3;

/**
 * Watches the sensor stream while a fight runs in the motion control. A gyroscope streams
 * continuously (a phone at rest sends zeros), so `limit` seconds with no sample at all mean the
 * sensor is dead or was never registered, and the view would never turn.
 * step() returns true once, when the limit is crossed; reset() re-arms it (a mode change, a
 * pause, a demo feeding the recognizer).
 */
export class MotionWatchdog {
  constructor(limit = STARVE_S) {
    this.limit = limit;
    this.starved = 0;
    this.tripped = false;
  }

  reset() {
    this.starved = 0;
    this.tripped = false;
  }

  /**
   * @param {number} dt seconds since the last frame
   * @param {number} samples sensor samples delivered this frame
   * @returns {boolean} true on the frame the stream has been silent for `limit` seconds
   */
  step(dt, samples) {
    if (samples > 0) {
      this.starved = 0;
      this.tripped = false;
      return false;
    }
    if (this.tripped) return false;
    this.starved += dt > 0 ? dt : 0;
    if (this.starved < this.limit) return false;
    this.tripped = true;
    return true;
  }
}
