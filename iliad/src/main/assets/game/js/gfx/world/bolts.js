/**
 * Lightning bolts (Thrinacia's storm, Od. 12.415): a jagged channel from the cloud base down to a
 * point, with a branch or two, flickering for a third of a second as a stroke re-strikes down the
 * same channel. Each strike builds its own small tube geometries (a few hundred vertices) and
 * disposes them when it fades; one core and one glow material are shared. Unlit and unfogged: a
 * bolt outshines the murk. The world's flash (world.lightning) lights the scene to go with it.
 */

/** How long a bolt shows (s), and its flicker: the light is on within these windows. */
export const BOLT_LIFE = 0.36;
const PULSES = [[0, 0.07, 1], [0.1, 0.16, 0.6], [0.21, 0.36, 0.9]];

/** Brightness 0…1 of a bolt `age` seconds old (between pulses it goes dark). */
export function boltGlow(age) {
  for (const [a, b, k] of PULSES) if (age >= a && age < b) return k * (1 - 0.6 * ((age - a) / (b - a)));
  return 0;
}

/**
 * A jagged channel from a to b by midpoint displacement: each pass splits every segment and moves
 * the midpoint sideways by up to `rough` of the segment's length.
 */
export function boltChannel(a, b, rough, passes, rnd) {
  let pts = [a, b];
  for (let d = 0; d < passes; d++) {
    const out = [pts[0]];
    for (let i = 1; i < pts.length; i++) {
      const p = pts[i - 1];
      const q = pts[i];
      const len = Math.hypot(q[0] - p[0], q[1] - p[1], q[2] - p[2]);
      out.push([(p[0] + q[0]) / 2 + (rnd() - 0.5) * len * rough, (p[1] + q[1]) / 2 + (rnd() - 0.5) * len * rough * 0.3, (p[2] + q[2]) / 2 + (rnd() - 0.5) * len * rough], q);
    }
    pts = out;
  }
  return pts;
}

export function createBolts(THREE, parent) {
  const core = new THREE.MeshBasicMaterial({ color: 0xf4f6ff, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false });
  const glow = new THREE.MeshBasicMaterial({ color: 0x7f97ff, transparent: true, opacity: 0.3, blending: THREE.AdditiveBlending, depthWrite: false, fog: false });
  core.name = 'boltCore';
  glow.name = 'boltGlow';
  const live = [];
  let seed = 7919;
  const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

  function tube(pts, r) {
    const path = new THREE.CurvePath();
    for (let i = 1; i < pts.length; i++) path.add(new THREE.LineCurve3(new THREE.Vector3(...pts[i - 1]), new THREE.Vector3(...pts[i])));
    return new THREE.TubeGeometry(path, Math.max(1, pts.length - 1), r, 4, false);
  }

  /**
   * A bolt to `to` ([x, y, z]) from high over it. opts: { height = 70, spread = 14, branches = 2 }.
   * Returns nothing: it fades and frees itself.
   */
  function strike(to, opts = {}) {
    const h = opts.height ?? 70;
    const sp = opts.spread ?? 14;
    const from = [to[0] + (rnd() - 0.5) * sp, to[1] + h, to[2] + (rnd() - 0.5) * sp];
    const main = boltChannel(from, to, 0.5, 6, rnd);
    const group = new THREE.Group();
    group.name = 'bolt';
    const geoms = [];
    const add = (pts, r, withGlow) => {
      const g = tube(pts, r);
      geoms.push(g);
      group.add(new THREE.Mesh(g, core));
      if (withGlow) {
        const gg = tube(pts, r * 5);
        geoms.push(gg);
        group.add(new THREE.Mesh(gg, glow));
      }
    };
    add(main, 0.09, true);
    const nb = opts.branches ?? 2;
    for (let k = 0; k < nb; k++) {
      // A fork from somewhere in the upper two thirds, running down and out for a stretch.
      const i = 4 + Math.floor(rnd() * (main.length * 0.6));
      const a = main[Math.min(main.length - 2, i)];
      const len = h * (0.15 + rnd() * 0.2);
      const ang = rnd() * Math.PI * 2;
      const b = [a[0] + Math.cos(ang) * len * 0.6, a[1] - len, a[2] + Math.sin(ang) * len * 0.6];
      add(boltChannel(a, b, 0.6, 4, rnd), 0.04, false);
    }
    for (const m of group.children) m.frustumCulled = false;
    parent.add(group);
    live.push({ group, geoms, age: 0 });
  }

  function update(dt) {
    let any = 0;
    for (let i = live.length - 1; i >= 0; i--) {
      const b = live[i];
      b.age += dt;
      const k = boltGlow(b.age);
      b.group.visible = k > 0;
      any = Math.max(any, k);
      if (b.age >= BOLT_LIFE) {
        parent.remove(b.group);
        for (const g of b.geoms) g.dispose();
        live.splice(i, 1);
      }
    }
    // Shared materials: the brightest live bolt sets them (strikes rarely overlap).
    core.opacity = 0.6 + 0.4 * any;
    glow.opacity = 0.3 * any;
  }

  function clear() {
    for (const b of live) {
      parent.remove(b.group);
      for (const g of b.geoms) g.dispose();
    }
    live.length = 0;
  }

  return {
    strike,
    update,
    clear,
    get count() {
      return live.length;
    },
  };
}
