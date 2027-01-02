/**
 * Characters: skinned actor models, a procedural animator and weapon props (DESIGN.md §11).
 *
 * Each Visual is ONE THREE.SkinnedMesh with rigid skinning (every vertex on one bone) and at
 * most two material groups (0 non-metal, 1 metal), sharing geometry per kind variant and
 * materials across all kinds, with its own bones and Skeleton. See characters/*.js for the
 * geometry toolkit, atlases, rig, kit, poses and animator.
 */
import * as THREE from 'three';
import { buildMaterials, atlasRects, BLOOD_SEED_TEXEL } from './characters/atlas.js';
import { B, BONES, createBones } from './characters/rig.js';
import { buildModel, spearParts, sagarisParts } from './characters/models.js';
import { baseKind, KINDS, variantFor, childParts, helmetParts } from './characters/kinds.js';
import { Animator, CLOTH_BONES } from './characters/anim.js';
import { CLIPS } from './characters/poses.js';
import { PartBuilder, sweep, slab, mat } from './characters/geo.js';
import { METAL_TILES } from './characters/atlas.js';
import { createScyllaFactory } from './characters/scylla.js';

export { CLIPS, KINDS };

const METAL = new Set(METAL_TILES);
const SOCKETS = { head: B.head, chest: B.chest, rightHand: B.handR, leftHand: B.handL, back: B.back };
const RIGHT = { dory: 'spear', persianSpear: 'spear', sagaris: 'axe', bow: 'arrow', bundle: 'bundle', xiphos: 'sword', club: 'axe' };
const LEFT = { aspis: 'aspis', gerron: 'grip', spara: 'grip', wicker: null };
/** Reach of the carried weapon in front of / behind the fist (unit body metres), for laying it down. */
const WEAPON_LEN = {
  spartan: [1.45, 1.05], xiphos: [0.56, 0.12], levy: [1.34, 0.86], sparabara: [1.34, 0.86], immortal: [1.34, 0.86],
  captain: [0.56, 0.12], helot: [1.5, 0.96],
  cicone: [1.34, 0.86], chieftain: [0.56, 0.12], cyclops: [0.89, 0.16], giant: [0.79, 0.16], shade: [1.26, 0.84],
  suitor: [1.3, 0.9], lord: [0.56, 0.12],
  telemachus: [1.4, 0.95], herdsman: [1.2, 0.8], athena: [1.45, 1.05], kinsman: [1.35, 0.95], eupeithes: [1.35, 0.95],
  // the Iliad's long bronze spears (kinds.js bronzeSpear: length - grip ahead of the fist, grip behind)
  achilles: [1.85, 1.05], odysseus: [1.55, 1.05], ajax: [1.55, 1.05], menelaus: [1.55, 1.05], diomedes: [1.55, 1.05],
  antilochus: [1.55, 1.05], agamemnon: [1.55, 1.05], hector: [1.55, 1.05], paris: [1.55, 1.05], ares: [1.95, 1.05], patroclus: [1.55, 1.05],
  achaean: [1.5, 1.0], myrmidon: [1.5, 1.0], trojan: [1.45, 0.95], trojanLord: [1.45, 0.95],
};

const CONTACT_DIRS = [
  [1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1],
  [1, 1, 1], [1, 1, -1], [1, -1, 1], [1, -1, -1], [-1, 1, 1], [-1, 1, -1], [-1, -1, 1], [-1, -1, -1],
];
const HEM_DIRS = [[0, -1, 0], [1, -1, 0], [-1, -1, 0], [0, -1, 1], [0, -1, -1]];
const noop = () => {};

/** Per-instance blood-stain seed in [0, 1), deterministic per visual seed. */
function bloodSeed(seed) {
  let h = Math.imul(seed ^ 0x2545f491, 0x9e3779b1);
  h ^= h >>> 15;
  h = Math.imul(h, 0x85ebca6b);
  return ((h ^ (h >>> 13)) >>> 0) / 4294967296;
}

/**
 * Ground contacts measured from a variant's geometry: for every rigid bone, its extreme
 * vertices in 14 directions (bone space); for every cloth bone, its lowest hem vertices.
 * Returns { contacts, cloth } as flat [bone, x, y, z] arrays (mesh metres).
 */
function measureContacts(geometry, rest) {
  const pos = geometry.attributes.position, si = geometry.attributes.skinIndex;
  const skip = new Set([B.weaponR, B.nock]);
  const cloth = new Set(CLOTH_BONES);
  const out = [], hem = [];
  for (let b = 0; b < BONES.length; b++) {
    const isCloth = cloth.has(b);
    if (skip.has(b)) continue;
    const dirs = isCloth ? HEM_DIRS : CONTACT_DIRS;
    const wy = isCloth ? 4 : 1;
    const bp = rest.pos[BONES[b][0]];
    const top = dirs.map(() => ({ d: -Infinity, x: 0, y: 0, z: 0 }));
    let any = false;
    for (let i = 0; i < pos.count; i++) {
      if (si.getX(i) !== b) continue;
      any = true;
      const x = pos.getX(i) - bp[0], y = pos.getY(i) - bp[1], z = pos.getZ(i) - bp[2];
      for (let k = 0; k < dirs.length; k++) {
        const d = dirs[k];
        const v = x * d[0] + y * d[1] * wy + z * d[2];
        if (v > top[k].d) Object.assign(top[k], { d: v, x, y, z });
      }
    }
    if (!any) continue;
    const seen = new Set();
    for (const t of top) {
      const key = `${t.x.toFixed(4)},${t.y.toFixed(4)},${t.z.toFixed(4)}`;
      if (seen.has(key)) continue;
      seen.add(key);
      (isCloth ? hem : out).push(b, t.x, t.y, t.z);
    }
  }
  return { contacts: new Float32Array(out), cloth: hem.length ? new Float32Array(hem) : null };
}

/** Ground-contact sample points of the left item (item-bone space, unit body metres). */
function itemPointsFor(shield, spec) {
  if (shield === 'aspis') {
    const c = [0.30, 0, -0.05], R = 0.44;
    return [[c[0] + R, 0, c[2]], [c[0] - R, 0, c[2]], [c[0], R, c[2]], [c[0], -R, c[2]], [c[0], 0, c[2] + 0.16]];
  }
  if (shield === 'spara') return [[0.3, 0.42, 0.06], [-0.3, 0.42, 0.06], [0.3, -1.15, 0.06], [-0.3, -1.15, 0.06]];
  if (shield === 'gerron') {
    const h = spec && spec.kind === 'immortal' ? 0.41 : 0.4;
    return [[0.24, h, 0.05], [-0.24, h, 0.05], [0.24, -h, 0.05], [-0.24, -h, 0.05]];
  }
  if (shield === 'bow') return [[0, -0.04, 0.52], [0, -0.04, -0.52]];
  return [];
}

/** Game seconds: a giant's footfalls are at least this far apart (the gait's own pace is slower). */
const STOMP_GAP = 0.25;

/**
 * createCharacters(ctx) → { create(kind, opts), createProp(name), KINDS }.
 * Nothing is built until the first create/createProp (the constructor calls no module).
 */
export function createCharacters(ctx) {
  const quality = ctx.quality || 'medium';
  let mats = null;
  const entries = new Map();
  const props = new Map();
  let counter = 1;
  const stats = { variants: 0, buildMs: 0 };

  function materials() {
    if (!mats) {
      const t0 = performance.now();
      mats = buildMaterials(ctx);
      stats.atlasMs = performance.now() - t0;
    }
    return mats;
  }

  function entryFor(kind, opts, seed) {
    const { key, spec } = variantFor(kind, opts, seed);
    let e = entries.get(key);
    if (!e) {
      const t0 = performance.now();
      const rects = atlasRects(quality);
      const rectMap = { ...rects.cloth, ...rects.metal };
      const model = buildModel(spec, rectMap, quality);
      const kd = KINDS[kind];
      // a variant may override what its hands carry (spec.right / spec.left / spec.weaponLen)
      const left = spec.left !== undefined ? spec.left : kd.weapon === 'bow' ? 'bow' : LEFT[kd.shield] || null;
      e = {
        key,
        spec,
        style: spec.style || kd.style,
        geometry: model.geometry,
        rest: model.rest,
        info: model.info,
        right: spec.right !== undefined ? spec.right : kd.weapon === 'dory' && spec.weapon === 'xiphos' ? 'sword' : RIGHT[kd.weapon] || null,
        left,
        itemPoints: itemPointsFor(left === 'aspis' ? 'aspis' : kd.weapon === 'bow' ? 'bow' : spec.left !== undefined ? null : kd.shield, spec),
        bowTipY: kd.weapon === 'bow' ? -0.04 : 0,
        weaponLen: spec.weaponLen !== undefined ? spec.weaponLen : WEAPON_LEN[kd.weapon === 'dory' && spec.weapon === 'xiphos' ? 'xiphos' : kind] || WEAPON_LEN[baseKind(kind)] || null,
        ...(kind === 'dummy' ? { contacts: null, cloth: null } : measureContacts(model.geometry, model.rest)),
      };
      entries.set(key, e);
      stats.variants++;
      stats.buildMs += performance.now() - t0;
    }
    return e;
  }

  // The first visual of a kind builds every default variant of it (normally at the boot
  // pre-warm), so new variants never stall a frame in battle.
  const prebuilt = new Set();
  function prebuild(kind) {
    if (prebuilt.has(kind)) return;
    prebuilt.add(kind);
    for (let sd = 1; sd <= 96; sd++) entryFor(kind, {}, sd);
  }

  let scylla = null;
  function create(kind, opts = {}) {
    if (!KINDS[kind]) kind = 'levy';
    if (kind === 'scyllaHead') {
      if (!scylla) scylla = createScyllaFactory({ quality });
      return scylla.create(opts);
    }
    const m = materials();
    prebuild(kind);
    const seed = Number.isFinite(opts.seed) ? opts.seed | 0 : (counter++ * 7919 + 101) | 0;
    const e = entryFor(kind, opts, seed);
    const mesh = new THREE.SkinnedMesh(e.geometry, [m.cloth[0], m.metal[0]]);
    mesh.name = `actor-${kind}`;
    let overrides = null;
    if (kind === 'dummy') {
      const s = e.rest.s;
      overrides = { pelvis: [0, 0.02 * s, 0], spine: [0, 0.04 * s, 0], chest: [0, 1.3 * s, 0], neck: [0, 1.55 * s, 0], head: [0, 1.62 * s, 0] };
    }
    const { bones } = createBones(e.rest, overrides);
    mesh.add(bones[0]);
    mesh.bind(new THREE.Skeleton(bones));
    // The bone texture has spare texels past the last bone matrix (28 bones → a 12×12 texture of
    // 36 matrices); the first spare one carries this body's blood-stain seed, which the shared
    // materials read per draw (atlas.js bloodCompile). Bone updates never write past the bones.
    const skel = mesh.skeleton;
    skel.computeBoneTexture();
    if (skel.boneMatrices.length >= BLOOD_SEED_TEXEL * 4 + 4) skel.boneMatrices[BLOOD_SEED_TEXEL * 4] = bloodSeed(seed);
    mesh.frustumCulled = true;
    mesh.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 0.9, 0), 1.7);
    mesh.castShadow = true;
    mesh.receiveShadow = true;
    // ±4% height, deterministic per seed
    const h = (((Math.imul(seed ^ 0x5bd1e995, 0x27d4eb2d) >>> 0) % 10007) / 10007 - 0.5) * 0.08;
    if (kind !== 'dummy') mesh.scale.setScalar(1 + h);
    const root = new THREE.Group();
    root.name = `visual-${kind}`;
    root.add(mesh);
    const anim = new Animator({
      bones, rest: e.rest, style: e.style, mesh, root, seed, scale: mesh.scale.x,
      right: e.right, left: e.left, itemPoints: e.itemPoints, bowTipY: e.bowTipY, weaponLen: e.weaponLen,
      contacts: e.contacts, cloth: e.cloth,
    });
    anim.update(0);
    const sockets = {};
    for (const k in SOCKETS) sockets[k] = bones[SOCKETS[k]];
    let blood = 0;
    let disposed = false;
    let frozen = false;
    // The Cyclops and the Laestrygonians shake the ground: a 'stomp' { pos } (gfx/fx.js) when a
    // foot plants, i.e. the gait phase crosses a heel strike (0 for the left foot, 0.5 for the
    // right, characters/anim.js gaitLayer). Only while really walking, never more than one per
    // STOMP_GAP game seconds; the payload is reused (fx reads it at once).
    const stomper = kind === 'cyclops' || kind === 'giant';
    const stomp = stomper ? { pos: root.position, kind } : null;
    let stompClock = 0;
    let stompAt = -1;
    const updateAnim = stomper
      ? (gdt) => {
          const g0 = anim.gait;
          anim.update(gdt);
          if (!(gdt > 0)) return;
          stompClock += gdt;
          if (anim.moveW < 0.5 || Math.abs(anim.speed) < 0.3) return;
          if (Math.floor(g0 * 2) === Math.floor(anim.gait * 2) || stompClock - stompAt < STOMP_GAP) return;
          stompAt = stompClock;
          if (ctx.events) ctx.events.emit('stomp', stomp);
        }
      : (gdt) => anim.update(gdt);
    const visual = {
      root,
      mesh,
      kind,
      variant: e.key,
      height: KINDS[kind].height * (kind === 'dummy' ? 1 : 1 + h),
      sockets,
      anim: {
        setLocomotion: (speed) => anim.setLocomotion(speed),
        setGuard: (on) => anim.setGuard(on),
        play: (clip, o) => anim.play(clip, o),
        stop: () => anim.stop(),
        flinch: (dx, dz, strength) => anim.flinch(dx, dz, strength),
        get clip() {
          return anim.clip;
        },
        get playing() {
          return anim.playing;
        },
        get guard() {
          return anim.guard;
        },
        update: updateAnim,
      },
      attach(object3d, socketName) {
        const bone = sockets[socketName] || sockets.chest;
        bone.attach(object3d);
        return object3d;
      },
      setBloodied(amount) {
        // settings.blood off means no blood anywhere (DESIGN.md §11 fx), clothes included.
        const a = Number.isFinite(amount) && !(ctx.settings && ctx.settings.blood === false) ? amount : 0;
        const lvl = a <= 0.05 ? 0 : a < 0.4 ? 1 : a < 0.75 ? 2 : 3;
        if (lvl === blood) return;
        blood = lvl;
        mesh.material[0] = m.cloth[lvl];
        mesh.material[1] = m.metal[lvl];
      },
      setVisible(on) {
        root.visible = !!on;
      },
      /**
       * Freezes a body that will not move again (a settled corpse): its root, mesh and bones stop
       * recomposing their matrices every frame and the skeleton stops re-uploading its bone
       * texture. The animator must not run while frozen; unfreeze before moving the root again
       * (sinking, a shove). Objects attached to its bones keep updating as usual.
       */
      setFrozen(on) {
        const f = !!on;
        if (f === frozen || disposed) return;
        frozen = f;
        if (f) {
          root.updateMatrixWorld(true);
          skel.update();
          skel.update = noop;
        } else {
          delete skel.update;
        }
        root.matrixAutoUpdate = !f;
        root.matrixWorldAutoUpdate = !f;
        mesh.matrixAutoUpdate = !f;
        mesh.matrixWorldAutoUpdate = !f;
        for (let i = 0; i < bones.length; i++) {
          bones[i].matrixAutoUpdate = !f;
          bones[i].matrixWorldAutoUpdate = !f;
        }
      },
      get frozen() {
        return frozen;
      },
      dispose() {
        if (disposed) return;
        disposed = true;
        if (frozen) {
          frozen = false;
          delete skel.update;
        }
        root.removeFromParent();
        anim.onStrike = null;
        anim.onEnd = null;
        mesh.skeleton.dispose();
      },
      /** Triangles of this visual's geometry (both groups). */
      get triangles() {
        return e.info.triangles;
      },
      _animator: anim,
    };
    return visual;
  }

  // -------------------------------------------------------------------------------------
  // Props: plain meshes, shared geometry, tip on +Z, origin at the centre of mass.

  function propGeometry(name) {
    let g = props.get(name);
    if (g) return g;
    const rects = atlasRects(quality);
    const rectMap = { ...rects.cloth, ...rects.metal };
    const pb = new PartBuilder(rectMap, { skinned: false });
    const lo = quality === 'low';
    const add = (pt, tile, bone, m, extra) => pb.add(pt, Object.assign({ tile, bone: 0, m, group: METAL.has(tile) ? 1 : 0 }, extra));
    if (name === 'dory') {
      // ash shaft ~0.95 kg, iron head ~0.15 kg, bronze butt-spike ~0.3 kg → COM 1.13 m from the butt
      spearParts(add, 0, { length: 2.5, grip: 1.13, butt: 'spike', headTile: 'iron', buttTile: 'bronze', headLen: 0.27 }, new THREE.Matrix4(), lo);
    } else if (name === 'persianSpear') {
      spearParts(add, 0, { length: 2.0, grip: 1.03, butt: 'knob', headTile: 'iron', buttTile: 'bronzeDark', headLen: 0.22, shaftR: 0.0135 }, new THREE.Matrix4(), lo);
    } else if (name === 'sagaris') {
      sagarisParts(add, 0, { length: 0.8, grip: 0.61 }, new THREE.Matrix4(), lo);
    } else if (name === 'astyanax') {
      childParts(add, lo);
    } else if (name === 'helmet') {
      helmetParts(add, lo);
    } else {
      // arrow: reed shaft, dark head, three fletchings; single material for instancing
      const toZ = new THREE.Matrix4().makeRotationX(Math.PI / 2);
      const c = -0.47;
      add(sweep([{ y: c - 0.02, rx: 0.004, rz: 0.004 }, { y: c + 0.7, rx: 0.004, rz: 0.004 }], { segs: 3, uvFn: (u, v) => [u * 0.2, v] }), 'wood', 0, mat([0, 0, 0]).multiply(toZ));
      add(sweep([{ y: c + 0.69, rx: 0.0055, rz: 0.0055 }, { y: c + 0.715, rx: 0.0075, rz: 0.0075 }, { y: c + 0.765, rx: 0, rz: 0 }], { segs: 3, uvFn: (u, v) => [u * 0.2, v * 0.2] }), 'woodDark', 0, toZ.clone());
      const nf = lo ? 2 : 3;
      for (let i = 0; i < nf; i++) {
        const a = (i / nf) * Math.PI * 2;
        const f = slab((u, v, out) => {
          out[0] = 0;
          out[1] = 0.003 + v * 0.011;
          out[2] = c + 0.01 + u * 0.1 + v * 0.012;
        }, 1, 1, 0.0012, { noEdges: true });
        add(f, 'wool', 0, mat([0, 0, 0], [0, 0, a]));
      }
    }
    g = pb.build();
    g.computeBoundingSphere();
    props.set(name, g);
    return g;
  }

  // Props get their own copies of the clean materials: a material drawn by both SkinnedMeshes and
  // plain meshes makes three.js re-resolve its program on every switch between the two.
  let propMats = null;
  function propMaterials() {
    if (!propMats) {
      const m = materials();
      const copy = (src) => {
        const c = src.clone();
        c.name = `${src.name}-prop`;
        c.userData = src.userData;
        c.onBeforeCompile = src.onBeforeCompile;
        return c;
      };
      propMats = { cloth: copy(m.cloth[0]), metal: copy(m.metal[0]) };
    }
    return propMats;
  }

  function createProp(name) {
    const m = propMaterials();
    const geo = propGeometry(name);
    const twoGroups = geo.groups.length > 1 || (geo.groups[0] && geo.groups[0].materialIndex === 1);
    const mesh = new THREE.Mesh(geo, twoGroups ? [m.cloth, m.metal] : m.cloth);
    mesh.name = `prop-${name}`;
    mesh.castShadow = true;
    return mesh;
  }

  return {
    create,
    createProp,
    KINDS,
    CLIPS,
    /** Diagnostics: variants built, build time, atlas time. */
    get stats() {
      return stats;
    },
  };
}
