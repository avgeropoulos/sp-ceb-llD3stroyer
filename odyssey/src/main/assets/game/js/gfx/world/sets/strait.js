/**
 * Set 'strait' (STORY.md ch. 9; Od. 12.73–110, 12.234–259): Scylla and Charybdis. To port (−X)
 * a sheer cliff "smooth, as if polished", rising into a dark cloud that never leaves it, with a
 * misty cave mid-height turned toward the west and the gloom (12.80–81), its mouth about 14 m
 * from the ship's side and 10–14 m up, near enough for Scylla's necks to reach the deck. To
 * starboard, a bowshot off, the lower rock with its great wild fig tree in full leaf, and under
 * it Charybdis sucking down the black water: an animated whirlpool with spiral foam, a dark
 * throat and spray. Use with the 'ship' set.
 *
 * The whirlpool's throat sinks below the ocean disc: an invisible cap (depth only, drawn after
 * the throat and before the sea) keeps the ocean from covering it.
 *
 * Draw calls: cliff, cloud and mist, throat, cap, foam ring, fig rock, fig wood, fig leaves = 8.
 */
import { createNoise } from '../../../core/noise.js';
import { createRng } from '../../../core/math.js';
import { makeKit, sstep } from './kit-indoor.js';

const CAVE = [-14.6, 12, -2]; // the mouth of Scylla's cave
const CHARYB = [40, -6]; // centre of the whirlpool
const CR = 13; // its radius
const DEPTH = 9; // depth of the throat below the sea
const FIG_ROCK = [50, -19];

export function build(api) {
  const { THREE, tex } = api;
  const kit = makeKit(api);
  const N = createNoise(1273);
  const R = createRng(12234);
  const sea = api.oceanY ?? -1.2;
  const group = new THREE.Group();

  const cliffMat = kit.mat('straitCliff', { map: tex.get('cliffStrata'), normalMap: tex.get('cliffNormal'), roughness: 0.55 }, { aoDirect: 0.5 });
  cliffMat.normalScale.set(0.45, 0.45);
  const woodMat = kit.mat('straitFigWood', { roughness: 0.9 });
  const leafMat = kit.mat('straitFigLeaves', { roughness: 0.7, normalMap: tex.get('rockNormal') });
  leafMat.normalScale.set(0.8, 0.8);

  // --- Scylla's cliff: a smooth sheer face from below the sea into the cloud ---
  // Face x at height y and along-shore z (leaning back a little as it rises).
  const faceX = (y, z) => -13.4 - Math.max(0, y) * 0.09 - 1.6 * N.noise3(z * 0.02, y * 0.02, 0.5) - 0.35 * N.noise3(z * 0.08, y * 0.08, 3);
  {
    const lin = (a0, a1, n, skipFirst) => Array.from({ length: n + 1 }, (_, i) => a0 + ((a1 - a0) * i) / n).slice(skipFirst ? 1 : 0);
    // Rows and columns crowd round the cave mouth.
    const zs = [...lin(-900, -24, 50), ...lin(-24, 18, 56, true), ...lin(18, 700, 40, true)];
    const ys = [...lin(sea - 6, 5, 6), ...lin(5, 20, 36, true), ...lin(20, 170, 28, true)];
    const NZ = zs.length - 1;
    const NY = ys.length - 1;
    const pos = [];
    const uv = [];
    const dark = [];
    for (let j = 0; j <= NY; j++) {
      for (let i = 0; i <= NZ; i++) {
        let y = ys[j];
        const z = zs[i];
        // Far along the shore the face wanders in and out a little.
        let x = faceX(y, z) - 14 * N.noise3(z * 0.006, 0, 2) * sstep(40, 140, Math.abs(z));
        // Ragged peaks above: the upper rows stretch by a noise of the shore position.
        if (y > 40) y = 40 + (y - 40) * (0.55 + 0.6 * (N.noise3(z * 0.012, 4, 0) * 0.5 + 0.5) + 0.25 * N.noise3(z * 0.05, 9, 0));
        // The cave: an oval mouth with a sharp lip, deep and black, its depth turned toward −Z.
        const ex = (z - CAVE[2]) / 4.4;
        const ey = (y - CAVE[1]) / 3.2;
        const e = ex * ex + ey * ey + 0.08 * N.noise3(z * 0.4, y * 0.4, 7);
        let d = 0;
        if (e < 1.3) {
          const k = sstep(1.3, 0.85, e);
          x -= 12 * k * (1 + 0.3 * sstep(0, -1, ex));
          d = sstep(1.15, 0.7, e);
        }
        pos.push(x, y, z);
        uv.push(z / 9, y / 9);
        dark.push(d);
      }
    }
    // Finer rows around the cave: refine by giving the grid many rows near y 6–18 would cost a
    // custom layout; instead the cave lip is softened by its smoothstep.
    const idx = [];
    for (let j = 0; j < NY; j++) for (let i = 0; i < NZ; i++) {
      const a = j * (NZ + 1) + i;
      idx.push(a, a + NZ + 1, a + 1, a + 1, a + NZ + 1, a + NZ + 2);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    const b = kit.bucket();
    b.add(g, {
      color: (x, y, z, i) => {
        const k = dark[i];
        const wet = sstep(sea + 2.5, sea, y) * 0.4;
        const t = (0.36 + 0.06 * N.noise3(z * 0.05, y * 0.05, 1)) * (1 - wet) * (1 - 0.96 * k);
        return [t * 0.92, t * 0.94, t];
      },
      ao: (x, y, z, i) => 0.8 - 0.7 * dark[i] + 0.2 * sstep(sea, sea + 4, y),
    });
    group.add(b.mesh(cliffMat, { name: 'scyllaCliff', cast: false, receive: true }));
  }
  // The cave's mouth in mist; the dark cloud about the summit.
  {
    const list = [];
    for (let k = 0; k < 7; k++) list.push({ pos: [CAVE[0] + 1.5 + R.next() * 2, CAVE[1] - 2 + R.next() * 4, CAVE[2] - 4 + R.next() * 8], size: 5 + R.next() * 4, alpha: 0.35 });
    for (let k = 0; k < 40; k++) {
      const z = -110 + R.next() * 170;
      const y = 40 + R.next() * 60;
      list.push({ pos: [faceX(y, z) + 4 + R.next() * 12, y, z], size: 34 + R.next() * 30, alpha: 0.7 });
    }
    // Low sea-mist along the cliff foot.
    for (let k = 0; k < 10; k++) list.push({ pos: [-11 + R.next() * 3, sea + 1.5, -40 + R.next() * 70], size: 9 + R.next() * 5, alpha: 0.25 });
    group.add(kit.puffs(list, tex.get('cloud'), { tint: [0.78, 0.82, 0.9], drift: 0.6 }));
    // Spray thrown up round the whirlpool's lip, rising and fading.
    const spray = [];
    for (let k = 0; k < 22; k++) {
      const a = R.next() * Math.PI * 2;
      const r = CR * (0.75 + R.next() * 0.35);
      spray.push({ pos: [CHARYB[0] + Math.cos(a) * r, sea + 0.5, CHARYB[1] + Math.sin(a) * r], size: 7 + R.next() * 5, alpha: 1, seed: k * 1.7 });
    }
    group.add(kit.puffs(spray, tex.get('smoke'), { tint: [1.1, 1.12, 1.15], drift: 0.3, rise: 1.6 }));
  }

  // --- Charybdis ---
  const swirl = { uTime: api.time };
  const swirlChunk = (outer) => ({
    extra: (sh) => {
      sh.uniforms.uTime = swirl.uTime;
      sh.vertexShader = `varying vec2 vSw;\n${sh.vertexShader}`.replace('#include <begin_vertex>', '#include <begin_vertex>\nvSw = position.xz;');
      sh.fragmentShader = `varying vec2 vSw;\nuniform float uTime;\n${sh.fragmentShader}`.replace(
        '#include <color_fragment>',
        `#include <color_fragment>
        {
          float r = length( vSw ) / ${CR.toFixed(1)};
          float a = atan( vSw.y, vSw.x );
          // Spiral arms that wind tighter toward the throat and turn faster there.
          float spin = uTime * ( 0.6 + 1.6 / ( r + 0.25 ) );
          float arm = sin( a * 5.0 + log( r + 0.02 ) * 9.0 + spin );
          float arm2 = sin( a * 11.0 + log( r + 0.02 ) * 15.0 + spin * 1.3 + 1.7 );
          float foam = smoothstep( 0.55, 0.95, arm ) * 0.8 + smoothstep( 0.75, 0.98, arm2 ) * 0.4;
          ${outer
            ? 'foam *= smoothstep( 1.45, 1.0, r ) * smoothstep( 0.9, 1.05, r ); diffuseColor.a = clamp( foam * 0.8, 0.0, 0.6 );'
            : 'foam *= smoothstep( 0.05, 0.4, r ) * ( 0.5 + 0.5 * smoothstep( 0.2, 0.9, r ) );'}
          vec3 water = mix( vec3( 0.004, 0.012, 0.016 ), vec3( 0.02, 0.075, 0.085 ), smoothstep( 0.0, 0.9, r ) );
          diffuseColor.rgb = mix( water, vec3( 0.62, 0.7, 0.72 ), clamp( foam * 0.85, 0.0, 1.0 ) );
        }`,
      );
    },
  });
  {
    // The throat: radial rings from the centre (deep) to the rim (sea level).
    const NR = 28, NA = 64;
    const mk = (r0, r1, yOf) => {
      const pos = [];
      for (let j = 0; j <= NR; j++) {
        const r = r0 + (r1 - r0) * (j / NR);
        for (let i = 0; i <= NA; i++) {
          const a = (i / NA) * Math.PI * 2;
          pos.push(Math.cos(a) * r, yOf(r), Math.sin(a) * r);
        }
      }
      const idx = [];
      for (let j = 0; j < NR; j++) for (let i = 0; i < NA; i++) {
        const a = j * (NA + 1) + i;
        idx.push(a, a + 1, a + NA + 1, a + 1, a + NA + 2, a + NA + 1);
      }
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
      g.setIndex(idx);
      g.computeVertexNormals();
      return g;
    };
    const throatY = (r) => -DEPTH * Math.pow(1 - r / CR, 1.35);
    const throatMat = kit.mat('charybdis', { roughness: 0.15, metalness: 0, color: 0xffffff }, { ao: false, ...swirlChunk(false) });
    throatMat.vertexColors = false;
    const throat = new THREE.Mesh(mk(0.3, CR, throatY), throatMat);
    throat.name = 'charybdis';
    throat.position.set(CHARYB[0], sea, CHARYB[1]);
    throat.renderOrder = -13;
    throat.receiveShadow = true;
    kit.freeze(throat);
    group.add(throat);
    // The cap: depth only, over the throat, so the ocean (drawn later) does not cover it.
    const capMat = new THREE.MeshBasicMaterial({ colorWrite: false });
    capMat.name = 'charybdisCap';
    const cap = new THREE.Mesh(new THREE.CircleGeometry(CR - 0.05, 64).rotateX(-Math.PI / 2), capMat);
    cap.name = 'charybdisCap';
    cap.position.set(CHARYB[0], sea + 0.005, CHARYB[1]);
    cap.renderOrder = -12;
    kit.freeze(cap);
    group.add(cap);
    // Foam streaming in over the rim, on top of the sea.
    const ringMat = kit.mat('charybdisFoam', { roughness: 0.6, transparent: true, depthWrite: false, color: 0xffffff }, { ao: false, ...swirlChunk(true) });
    ringMat.vertexColors = false;
    const ring = new THREE.Mesh(mk(CR - 0.6, CR * 1.5, () => 0.02), ringMat);
    ring.name = 'charybdisFoam';
    ring.position.set(CHARYB[0], sea, CHARYB[1]);
    ring.renderOrder = -8;
    kit.freeze(ring);
    group.add(ring);
  }

  // --- The fig rock and its great wild fig (12.103, 12.432–436) ---
  {
    const b = kit.bucket();
    const [fx, fz] = FIG_ROCK;
    b.add(kit.stoneGeo(N, 5, 3), {
      pos: [fx, sea + 0.5, fz], rot: [0, 0.7, 0], scl: [9, 5.5, 7],
      color: (x, y, z) => { const t = 0.6 + 0.12 * N.noise3(x * 0.3, y * 0.3, z * 0.3) - 0.25 * sstep(sea + 1.5, sea, y); return [t, t * 0.95, t * 0.88]; },
      ao: (x, y) => 0.55 + 0.45 * sstep(sea, sea + 5, y), uvScale: [5, 3],
    });
    for (let k = 0; k < 6; k++) {
      const a = R.next() * Math.PI * 2;
      b.add(kit.stoneGeo(N, 20 + k, 1), { pos: [fx + Math.cos(a) * 8, sea + 0.2, fz + Math.sin(a) * 6.5], rot: [R.next(), R.next() * 6, 0], scl: [1.5 + R.next() * 2, 1 + R.next(), 1.5 + R.next() * 2], color: [0.58, 0.55, 0.5], ao: 0.8, uvScale: [2, 2] });
    }
    group.add(b.mesh(api.mats.rock, { name: 'figRock', receive: true }));
  }
  const top = [FIG_ROCK[0] - 1.5, sea + 5.6, FIG_ROCK[1] + 1];
  {
    const b = kit.bucket();
    const bark = [0.42, 0.38, 0.33];
    const branch = (pts, r0, r1) => {
      const curve = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)));
      const g = new THREE.TubeGeometry(curve, 12, 1, 6);
      const pa = g.attributes.position;
      const cp = curve.getSpacedPoints(12);
      for (let i = 0; i < pa.count; i++) {
        const seg = Math.floor(i / 7);
        const c = cp[Math.min(seg, 12)];
        const r = r0 + (r1 - r0) * (seg / 12);
        pa.setXYZ(i, c.x + (pa.getX(i) - c.x) * r, c.y + (pa.getY(i) - c.y) * r, c.z + (pa.getZ(i) - c.z) * r);
      }
      g.computeVertexNormals();
      b.add(g, { color: bark, ao: 0.85 });
    };
    const [tx, ty, tz] = top;
    // A twisted trunk leaning out over the whirlpool, and spreading limbs.
    branch([[tx, ty - 1, tz], [tx - 0.8, ty + 1.5, tz + 0.4], [tx - 2.2, ty + 3.2, tz + 1.4], [tx - 3.8, ty + 4.4, tz + 2.6]], 0.55, 0.3);
    const limbs = [];
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2 + 0.3;
      const s = [tx - 3.0, ty + 3.9, tz + 2.0];
      const e = [s[0] + Math.cos(a) * 4.2, s[1] + 1.5 + R.next() * 1.5, s[2] + Math.sin(a) * 4.2];
      branch([s, [(s[0] + e[0]) / 2, s[1] + 1.4, (s[2] + e[2]) / 2], e], 0.28, 0.08);
      limbs.push(e);
    }
    // Roots gripping the rock.
    for (let k = 0; k < 4; k++) {
      const a = (k / 4) * Math.PI * 2;
      branch([[tx, ty - 0.6, tz], [tx + Math.cos(a) * 1.2, ty - 1.1, tz + Math.sin(a) * 1.2], [tx + Math.cos(a) * 2.2, ty - 2.0, tz + Math.sin(a) * 2.2]], 0.25, 0.08);
    }
    group.add(b.mesh(woodMat, { name: 'figWood', cast: true }));
    // Leaves: lumpy clusters of deep green over the limbs.
    const lb = kit.bucket();
    const crowns = [...limbs, [tx - 3.4, ty + 5.4, tz + 2.2]];
    for (const [cx, cy, cz] of crowns) {
      for (let k = 0; k < 3; k++) {
        const s = 1.6 + R.next() * 1.2;
        lb.add(kit.lumpy(new THREE.IcosahedronGeometry(1, 2), N, 0.3, 2.2, cx + k), {
          pos: [cx + (R.next() - 0.5) * 2, cy + (R.next() - 0.3) * 1.2, cz + (R.next() - 0.5) * 2], scl: [s, s * 0.7, s],
          color: (x, y, z) => { const t = 0.8 + 0.25 * N.noise3(x * 1.3, y * 1.3, z * 1.3); return [0.22 * t, 0.36 * t, 0.12 * t]; },
          ao: (x, y) => 0.55 + 0.45 * sstep(cy - s * 0.6, cy + s * 0.6, y), uvScale: [3, 3],
        });
      }
    }
    group.add(lb.mesh(leafMat, { name: 'figLeaves', cast: true }));
  }

  return {
    group,
    ground: () => null,
    // A cold, grey-green sea running between the rocks, breaking white in the wind off the cliff.
    sea: { shallow: [0.06, 0.1, 0.085], deep: [0.012, 0.03, 0.026], chop: 0.42, whitecap: 0.85 },
    markers: {
      scyllaCave: [CAVE[0], CAVE[1], CAVE[2]],
      charybdis: [CHARYB[0], sea, CHARYB[1]],
      figTree: [top[0] - 3, top[1] + 4, top[2] + 2],
    },
    update() {
      // The swirl runs on the world clock (api.time) in the shader; nothing to do per frame.
    },
  };
}
