/**
 * Third person (Iliad Heroes, ?view=third): the hero is seen from over his right shoulder, a
 * whole animated body (gfx/characters.js) where the first-person game shows only his arms.
 *
 * The game underneath is the same: the player is a point with a yaw and pitch (game/player.js),
 * his blows land by that yaw, the foes come at that point. This module only
 *  - keeps a visual of the chapter's hero (Odysseus or Achilles) at the player's feet, facing his
 *    yaw, with the weapon in his hand (spear, sword, nothing: fists, the footrace),
 *  - drives its animator from what the player does (walking pace, the shield, each swing timed to
 *    land when the player's own strike lands, a flinch when hurt, the fall),
 *  - and moves the camera behind and above him, pulled in when a wall or a hut is in the way.
 */
import * as THREE from 'three';
import { heroOf, prebuildHeroes, progressChapter } from '../game/chapters.js';
import { CLIPS } from './characters.js';

/** The view the page was opened in: 'third' (Iliad Heroes) or 'first' (Iliad). */
export const VIEW = (() => {
  try {
    return new URLSearchParams(location.search).get('view') === 'third' ? 'third' : 'first';
  } catch {
    return 'first';
  }
})();

/** Camera rig (metres, radians). */
export const RIG = Object.freeze({
  dist: 3.3, // behind the head
  shoulder: 0.55, // to the right
  height: 1.62, // the point it looks over: just under the eyes
  lift: 0.18, // the camera a little above that line
  pitchScale: 0.75, // the hero's look pitch, eased for the camera
  pitchMin: -0.55,
  pitchMax: 0.5,
  minDist: 0.9, // never closer than this (pulled in by a collider)
  ground: 0.35, // above the ground
  follow: 14, // 1/s: how fast the camera catches up
  fov: 58, // vertical degrees in landscape (the first-person view is far wider)
});

/** The swing kinds and weapons → the body's clip. */
function clipFor(kind, weapon) {
  if (weapon === 'fists') return 'punch';
  if (kind === 'bash') return 'bash';
  if (kind === 'throw') return 'throw';
  if (weapon === 'spear') return 'thrust';
  if (kind === 'thrust') return 'thrust';
  return 'slash';
}

/** @param {object} ctx shared context (main.js) */
export function createThirdPerson(ctx) {
  const on = VIEW === 'third';
  let visual = null;
  let key = '';
  const last = new THREE.Vector3();
  let speed = 0;
  let wasAlive = true;
  let wasKneeling = false;
  const camPos = new THREE.Vector3();
  let camReady = false;
  const tmp = new THREE.Vector3();
  const look = new THREE.Vector3();
  const right = new THREE.Vector3();
  const target = new THREE.Vector3();

  // The golden cloud Athena sets about his head at the trench, blazing like fire (Il. 18.205-214).
  let aura = null;
  let auraOn = 0;
  function makeAura() {
    const cv = document.createElement('canvas');
    cv.width = cv.height = 128;
    const g = cv.getContext('2d');
    const grad = g.createRadialGradient(64, 64, 0, 64, 64, 64);
    grad.addColorStop(0, 'rgba(255,240,190,0.95)');
    grad.addColorStop(0.35, 'rgba(255,196,90,0.55)');
    grad.addColorStop(1, 'rgba(255,150,40,0)');
    g.fillStyle = grad;
    g.fillRect(0, 0, 128, 128);
    const tex = new THREE.CanvasTexture(cv);
    tex.colorSpace = THREE.SRGBColorSpace;
    const spr = new THREE.Sprite(new THREE.SpriteMaterial({ map: tex, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }));
    spr.scale.set(1.6, 1.6, 1);
    // A sprite only: a light added now would change the scene's light count (world.js keeps it
    // fixed) and recompile every material mid-battle.
    const grp = new THREE.Group();
    grp.add(spr);
    grp.userData = { spr };
    grp.visible = false;
    return grp;
  }

  const groundY = (x, z) => (ctx.world && ctx.world.groundHeight ? ctx.world.groundHeight(x, z) : 0);

  /** The hero and what he holds, as a visual key. */
  function wantKey() {
    const ch = ctx.story && ctx.story.chapter;
    const hero = ctx.mode === 'training' || !ch ? 'achilles' : heroOf(ch);
    const p = ctx.player;
    const w = p ? p.weapon : 'sword';
    let variant = '';
    let weapon = 'dory';
    if (ch && ch.id === 'games') variant = 'runner';
    else if (hero === 'priam') variant = 'unarmed'; // the old king comes to Achilles unarmed (Il. 24.477-506)
    else if (ctx.story && ctx.story.bareHead) variant = 'bareHead'; // Hector with his son, his helmet on the ground (Il. 6.472-474)
    else if (w === 'fists' || w === 'discus') variant = 'unarmed';
    else if (w === 'sword') weapon = 'xiphos';
    return { hero, variant, weapon, key: `${hero}:${variant}:${weapon}` };
  }

  function ensure() {
    const want = wantKey();
    if (visual && want.key === key) return;
    const old = visual;
    try {
      visual = ctx.characters.create(want.hero, { weapon: want.weapon, variant: want.variant || undefined, seed: 11 });
      visual.mesh.frustumCulled = false;
      ctx.scene.add(visual.root);
      key = want.key;
      if (old) {
        // carry the pose over: same place, same facing
        visual.root.position.copy(old.root.position);
        visual.root.rotation.y = old.root.rotation.y;
      }
    } catch (err) {
      visual = old;
      return;
    } finally {
      if (old && old !== visual) old.dispose();
    }
  }

  function drop() {
    if (aura) aura.visible = false;
    if (visual) visual.dispose();
    visual = null;
    key = '';
    wasKneeling = false;
    camReady = false;
  }

  function active() {
    return on && (ctx.mode === 'battle' || ctx.mode === 'training' || ctx.mode === 'paused' || ctx.mode === 'gameover');
  }

  // ---- what the player does → the body ----
  if (on) {
    ctx.events.on('swing', (e) => {
      if (!visual || !e || (ctx.story && ctx.story.holding)) return;
      const clip = clipFor(e.kind, e.weapon);
      const def = CLIPS[clip];
      // time the body's strike to the player's own (strikeIn s from now)
      const strikeIn = Number(e.strikeIn) > 0 ? Number(e.strikeIn) : 0.3;
      const duration = def && def.strikeAt > 0 ? Math.max(0.35, Math.min(def.duration, strikeIn / def.strikeAt)) : undefined;
      visual.anim.play(clip, duration ? { duration } : {});
    });
    ctx.events.on('bowDraw', (e) => {
      if (visual && e && e.phase === 'start') visual.anim.play('shoot', { duration: 1.4 });
    });
    ctx.events.on('discus', (e) => {
      if (visual && e && e.phase === 'windup') visual.anim.play('throw', { duration: 1.1 });
    });
    ctx.events.on('playerHurt', (e) => {
      if (!visual) return;
      const ry = e && Number.isFinite(e.relYaw) ? e.relYaw : 0;
      visual.anim.flinch(Math.sin(ry), Math.cos(ry), Math.min(1, ((e && e.damage) || 10) / 25));
    });
    ctx.events.on('storyFx', (e) => {
      if (e && e.kind === 'aegis') auraOn = 1;
    });
    ctx.events.on('chapterStart', () => {
      auraOn = 0;
    });
    ctx.events.on('playerDeath', () => {
      if (visual) visual.anim.play('knockdown', { hold: true });
    });
    ctx.events.on('modeChanged', ({ mode, prev }) => {
      if (mode === 'title' || mode === 'voyage' || mode === 'boot') drop();
      if ((mode === 'battle' || mode === 'training') && prev !== 'paused') {
        drop();
        camReady = false;
      }
    });
  }

  /** One frame, after the player has moved (main.js frame). gdt: game time (0 when paused). */
  function update(dt, gdt) {
    if (!active()) {
      if (visual && on && ctx.mode !== 'paused' && ctx.mode !== 'gameover') drop();
      return;
    }
    const p = ctx.player;
    if (!p) return;
    if (ctx.mode !== 'paused' && ctx.mode !== 'gameover') ensure();
    if (!visual) return;
    const root = visual.root;
    const gy = groundY(p.pos.x, p.pos.z);
    if (gdt > 0) {
      const moved = Math.hypot(p.pos.x - last.x, p.pos.z - last.z);
      const v = moved / gdt;
      speed += ((v > 12 ? 0 : v) - speed) * (1 - Math.exp(-10 * gdt));
    }
    last.set(p.pos.x, gy, p.pos.z);
    root.position.set(p.pos.x, gy, p.pos.z);
    // The body faces where the hero looks (the yaw his blows land along).
    root.rotation.y = p.yaw + Math.PI;
    const alive = p.alive !== false;
    if (alive && !wasAlive) visual.anim.play('getup');
    wasAlive = alive;
    const kneeling = alive && !!p.kneeling;
    if (kneeling !== wasKneeling) {
      wasKneeling = kneeling;
      visual.anim.play(kneeling ? 'kneel' : 'getup');
    }
    if (alive) {
      visual.anim.setLocomotion(speed < 0.15 ? 0 : Math.round(speed * 20) * 0.05);
      // arms up before him to carry his son, as to hold up a shield
      visual.anim.setGuard((Number(p.shieldRaise) || 0) > 0.5 || !!(ctx.story && ctx.story.holding));
    } else visual.anim.setLocomotion(0);
    visual.anim.update(gdt);
    root.visible = true;
    // the aura, above his head, flickering like a flame
    if (auraOn > 0) {
      if (!aura) {
        aura = makeAura();
        ctx.scene.add(aura);
      }
      const t = ctx.time.now;
      const k = 0.8 + 0.2 * Math.sin(t * 9) * Math.sin(t * 5.3);
      aura.position.set(p.pos.x, gy + 1.95, p.pos.z);
      aura.userData.spr.material.opacity = 0.85 * k;
      aura.userData.spr.scale.setScalar(1.4 + 0.45 * k);
      aura.visible = true;
    } else if (aura) aura.visible = false;
  }

  /**
   * Places the camera behind the hero (after player.applyCamera, which put it at his eye).
   * Leaves it alone while a cinematic owns it (fx.cameraOverridden: the spear's flight).
   */
  function applyCamera(camera, dt) {
    if (!active() || !ctx.player) return;
    if (ctx.fx && ctx.fx.cameraOverridden) return;
    const p = ctx.player;
    const gy = groundY(p.pos.x, p.pos.z);
    const yaw = p.yaw;
    let pitch = (Number(p.pitch) || 0) * RIG.pitchScale - 0.1;
    if (p.alive === false) pitch = -0.45;
    pitch = Math.max(RIG.pitchMin, Math.min(RIG.pitchMax, pitch));
    const cp = Math.cos(pitch);
    look.set(-Math.sin(yaw) * cp, Math.sin(pitch), -Math.cos(yaw) * cp);
    right.set(Math.cos(yaw), 0, -Math.sin(yaw));
    target.set(p.pos.x, gy + RIG.height, p.pos.z).addScaledVector(right, RIG.shoulder);
    // Pull in while the line from the shoulder to the camera crosses a collider or leaves the scene.
    let d = RIG.dist;
    const cols = (ctx.world && ctx.world.colliders) || [];
    const b = (ctx.world && ctx.world.bounds) || null;
    for (let s = RIG.minDist; s <= RIG.dist; s += 0.2) {
      tmp.copy(target).addScaledVector(look, -s);
      tmp.y += RIG.lift;
      if (blocked(tmp, cols, b)) {
        d = Math.max(RIG.minDist, s - 0.3);
        break;
      }
    }
    tmp.copy(target).addScaledVector(look, -d);
    tmp.y += RIG.lift * (d / RIG.dist);
    const floor = groundY(tmp.x, tmp.z) + RIG.ground;
    if (tmp.y < floor) tmp.y = floor;
    const k = camReady && dt > 0 ? 1 - Math.exp(-RIG.follow * dt) : 1;
    if (!camReady || camPos.distanceToSquared(tmp) > 64) camPos.copy(tmp);
    else camPos.lerp(tmp, k);
    camReady = true;
    camera.position.copy(camPos);
    camera.rotation.set(pitch, yaw, 0, 'YXZ');
  }

  /** Is the point inside a box collider, or out past the cliff or the scene's edges? */
  function blocked(pt, cols, b) {
    if (b && (pt.x < b.minX - 1.6 || pt.x > b.maxX + 6 || pt.z < b.minZ - 6 || pt.z > b.maxZ + 6)) return true;
    if (pt.x < -8.7) return true; // the cliff face
    for (let i = 0; i < cols.length; i++) {
      const c = cols[i];
      if (c.type !== 'box') continue;
      if (pt.x > c.min[0] - 0.2 && pt.x < c.max[0] + 0.2 && pt.y > c.min[1] - 0.2 && pt.y < c.max[1] + 0.2 && pt.z > c.min[2] - 0.2 && pt.z < c.max[2] + 0.2) return true;
    }
    return false;
  }

  /** Vertical field of view for the third-person camera. */
  function fov(aspect, firstPersonFov) {
    if (!on) return firstPersonFov;
    return aspect >= 1 ? Math.min(firstPersonFov, RIG.fov) : Math.min(firstPersonFov, RIG.fov + 16);
  }

  return {
    on,
    update,
    applyCamera,
    fov,
    get visual() {
      return visual;
    },
    /**
     * Builds each variant of the heroes the player can meet next once (boot): those of the
     * chapters reached and the next one (chapters.js prebuildHeroes), so a weapon swap never stalls
     * a frame. A hero further on is built when his chapter starts.
     */
    prebuild() {
      if (!on) return [];
      if (!aura) {
        // the aura too, shown to the boot's warm-up render (drop() hides it on the next mode), so its
        // first blaze at the trench compiles nothing new
        aura = makeAura();
        aura.position.set(0, 1.95, -7);
        aura.visible = true;
        ctx.scene.add(aura);
      }
      const made = [];
      const pf = ctx.platform;
      const reached = progressChapter(pf && pf.storage ? pf.storage.load('iliad.progress', null) : null);
      for (const hero of prebuildHeroes(reached)) {
        const looks = [{ weapon: 'dory' }, { weapon: 'xiphos' }, { variant: 'unarmed' }, { variant: 'runner' }];
        if (hero === 'hector') looks.push({ variant: 'bareHead' });
        for (const o of looks) {
          try {
            made.push(ctx.characters.create(hero, { ...o, seed: 11 }));
          } catch {
            /* a variant that fails to build is skipped */
          }
        }
      }
      return made;
    },
  };
}
