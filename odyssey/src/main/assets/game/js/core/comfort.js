/**
 * PURE comfort helpers: Settings › Game › Camera motion ('full' | 'reduced' | 'off').
 * Walk bob, breathing, sway, hurt flinches, camera shake and the sprint field-of-view push all read
 * one scale from here, so a player who gets queasy turns every self-made camera motion down at once.
 * Gameplay motion (the look, the lock's turn, a guard break's push) is never scaled: it is the
 * player's own view, not decoration.
 */

/** Scale for each Camera motion setting. 'reduced' keeps a hint of every motion (40%). */
export const MOTION_SCALE = Object.freeze({ full: 1, reduced: 0.4, off: 0 });

/** 0..1: how much decorative camera motion to apply for these settings (unknown values → full). */
export function motionScale(settings) {
  const v = settings && settings.cameraMotion;
  const s = MOTION_SCALE[v];
  return s === undefined ? 1 : s;
}

/**
 * A hard jolt the player must notice (hurt, guard break) keeps at least `floor` of its strength
 * even with Camera motion off: it tells them they were hit.
 */
export function floored(scale, floor) {
  return scale > floor ? scale : floor;
}

/** The viewmodel's hands keep half their bob and sway at 0: they read as held, not floating. */
export function handScale(scale) {
  return 1 - 0.5 * (1 - scale);
}
