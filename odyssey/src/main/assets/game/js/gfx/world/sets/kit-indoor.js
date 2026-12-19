/**
 * Shared helpers for the hand-built sets (cave, megaron, ship, sirens, strait): patched
 * materials, canvas textures, per-material geometry buckets merged into one static mesh each,
 * GPU-animated flame billboards and firelight flicker. Nothing here touches the DOM at import
 * time; canvases are created only when a set is built.
 */
import { mergeGeometries, mergeVertices } from 'three/addons/BufferGeometryUtils.js';

const KEEP = ['position', 'normal', 'uv', 'color', 'ao'];

/**
 * @param {object} api the set api (world.js setApi)
 */
export function makeKit(api) {
  const { THREE } = api;
  const _m = new THREE.Matrix4();
  const _q = new THREE.Quaternion();
  const _e = new THREE.Euler();
  const _s = new THREE.Vector3();
  const _p = new THREE.Vector3();
  const _v = new THREE.Vector3();

  /** A MeshStandardMaterial with vertex colours, patched with the world's fog and vertex AO. */
  function mat(key, params = {}, opts = {}) {
    const m = new THREE.MeshStandardMaterial({ roughness: 0.9, metalness: 0, vertexColors: true, ...params });
    m.name = key;
    api.patch(m, { key: `set-${key}`, fog: {}, ao: true, ...opts });
    return m;
  }

  /** A canvas painted by draw(ctx, w, h) as a repeating sRGB texture. */
  function canvasTex(w, h, draw, { repeat = [1, 1], linear = false } = {}) {
    const c = document.createElement('canvas');
    c.width = w;
    c.height = h;
    const g = c.getContext('2d');
    draw(g, w, h);
    const t = new THREE.CanvasTexture(c);
    t.colorSpace = linear ? THREE.NoColorSpace : THREE.SRGBColorSpace;
    t.wrapS = THREE.RepeatWrapping;
    t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(repeat[0], repeat[1]);
    t.anisotropy = 4;
    t.generateMipmaps = true;
    t.minFilter = THREE.LinearMipmapLinearFilter;
    return t;
  }

  /** Matrix from position, euler rotation [x,y,z] and scale (number or [x,y,z]). */
  function mtx(pos = [0, 0, 0], rot = [0, 0, 0], scl = 1) {
    _e.set(rot[0] || 0, rot[1] || 0, rot[2] || 0);
    _q.setFromEuler(_e);
    if (typeof scl === 'number') _s.set(scl, scl, scl);
    else _s.set(scl[0], scl[1], scl[2]);
    _p.set(pos[0], pos[1], pos[2]);
    return new THREE.Matrix4().compose(_p, _q, _s);
  }

  /**
   * Gives a geometry the merged layout: indexed, position/normal/uv/colour/ao. color: [r,g,b] or
   * (x,y,z,i) → [r,g,b]; ao: number or (x,y,z,i) → number (evaluated after the transform).
   */
  function prep(g, { color = [1, 1, 1], ao = 1, matrix = null, uvScale = null } = {}) {
    if (matrix) g.applyMatrix4(matrix);
    for (const k of Object.keys(g.attributes)) if (!KEEP.includes(k)) g.deleteAttribute(k);
    const n = g.attributes.position.count;
    if (!g.index) {
      const idx = new (n > 65535 ? Uint32Array : Uint16Array)(n);
      for (let i = 0; i < n; i++) idx[i] = i;
      g.setIndex(new THREE.BufferAttribute(idx, 1));
    }
    if (!g.attributes.normal) g.computeVertexNormals();
    if (!g.attributes.uv) g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(n * 2), 2));
    if (uvScale) {
      const uv = g.attributes.uv;
      for (let i = 0; i < n; i++) uv.setXY(i, uv.getX(i) * uvScale[0], uv.getY(i) * uvScale[1]);
    }
    const pa = g.attributes.position;
    const col = new Float32Array(n * 3);
    const aoA = new Float32Array(n);
    const cf = typeof color === 'function';
    const af = typeof ao === 'function';
    for (let i = 0; i < n; i++) {
      const x = pa.getX(i), y = pa.getY(i), z = pa.getZ(i);
      const c = cf ? color(x, y, z, i) : color;
      col[i * 3] = c[0];
      col[i * 3 + 1] = c[1];
      col[i * 3 + 2] = c[2];
      aoA[i] = af ? ao(x, y, z, i) : ao;
    }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    g.setAttribute('ao', new THREE.BufferAttribute(aoA, 1));
    return g;
  }

  /** A list of prepared geometries that becomes one static mesh. */
  function bucket() {
    const parts = [];
    return {
      parts,
      add(g, opts = {}) {
        const m = opts.matrix || (opts.pos || opts.rot || opts.scl ? mtx(opts.pos, opts.rot, opts.scl) : null);
        parts.push(prep(g, { ...opts, matrix: m }));
        return this;
      },
      geometry() {
        if (!parts.length) return null;
        const g = mergeGeometries(parts, false);
        for (const p of parts) p.dispose();
        parts.length = 0;
        g.computeBoundingSphere();
        return g;
      },
      mesh(material, { cast = false, receive = true, name = '' } = {}) {
        const g = this.geometry();
        if (!g) return null;
        const mesh = new THREE.Mesh(g, material);
        mesh.name = name;
        mesh.castShadow = cast;
        mesh.receiveShadow = receive;
        freeze(mesh);
        return mesh;
      },
    };
  }

  function freeze(o) {
    o.matrixAutoUpdate = false;
    o.updateMatrix();
    return o;
  }

  /** An InstancedMesh from a prepared geometry and a list of matrices (optional colours). */
  function instanced(g, material, matrices, colors = null, { cast = false, receive = true, name = '' } = {}) {
    const im = new THREE.InstancedMesh(g, material, matrices.length);
    im.name = name;
    for (let i = 0; i < matrices.length; i++) im.setMatrixAt(i, matrices[i]);
    if (colors) for (let i = 0; i < colors.length; i++) im.setColorAt(i, new THREE.Color(colors[i][0], colors[i][1], colors[i][2]));
    im.instanceMatrix.needsUpdate = true;
    im.castShadow = cast;
    im.receiveShadow = receive;
    im.computeBoundingSphere();
    freeze(im);
    return im;
  }

  /**
   * Flame billboards, animated on the GPU: list of { pos:[x,y,z], w, h, seed?, glow? }. A glow
   * entry is a soft round halo (embers, lamp glow); the rest are licking flame tongues.
   */
  function flames(list, { time = api.time, intensity = 1 } = {}) {
    const n = list.length;
    const pos = new Float32Array(n * 4 * 3);
    const corner = new Float32Array(n * 4 * 2);
    const info = new Float32Array(n * 4 * 4);
    const idx = new Uint16Array(n * 6);
    list.forEach((f, i) => {
      const cs = [[-0.5, 0], [0.5, 0], [0.5, 1], [-0.5, 1]];
      for (let k = 0; k < 4; k++) {
        const o = i * 4 + k;
        pos.set(f.pos, o * 3);
        corner[o * 2] = cs[k][0];
        corner[o * 2 + 1] = f.glow ? cs[k][1] - 0.5 : cs[k][1];
        info[o * 4] = f.w;
        info[o * 4 + 1] = f.h;
        info[o * 4 + 2] = f.seed ?? i * 1.37;
        info[o * 4 + 3] = f.glow ? 1 : 0;
      }
      idx.set([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3], i * 6);
    });
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setAttribute('corner', new THREE.BufferAttribute(corner, 2));
    g.setAttribute('info', new THREE.BufferAttribute(info, 4));
    g.setIndex(new THREE.BufferAttribute(idx, 1));
    const m = new THREE.ShaderMaterial({
      uniforms: { uTime: time, uI: { value: intensity } },
      transparent: true,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
      vertexShader: /* glsl */ `
        attribute vec2 corner;
        attribute vec4 info;
        uniform float uTime;
        varying vec2 vC;
        varying float vSeed;
        varying float vGlow;
        void main() {
          vC = corner;
          vSeed = info.z;
          vGlow = info.w;
          vec4 mv = modelViewMatrix * vec4( position, 1.0 );
          float fl = 1.0 + 0.12 * sin( uTime * 9.0 + info.z * 3.1 ) + 0.07 * sin( uTime * 17.0 + info.z );
          float h = info.y * ( vGlow > 0.5 ? 1.0 : fl );
          // Cylindrical billboard for tongues (they stay upright), spherical for halos.
          vec3 up = vGlow > 0.5 ? vec3( 0.0, 1.0, 0.0 ) : normalize( ( viewMatrix * vec4( 0.0, 1.0, 0.0, 0.0 ) ).xyz );
          vec3 side;
          if ( vGlow < 0.5 ) { side = normalize( cross( up, normalize( -mv.xyz ) ) ); }
          else { side = vec3( 1.0, 0.0, 0.0 ); up = vec3( 0.0, 1.0, 0.0 ); }
          mv.xyz += side * corner.x * info.x + up * corner.y * h;
          gl_Position = projectionMatrix * mv;
        }`,
      fragmentShader: /* glsl */ `
        uniform float uTime;
        uniform float uI;
        varying vec2 vC;
        varying float vSeed;
        varying float vGlow;
        float hash( vec2 p ) { return fract( sin( dot( p, vec2( 127.1, 311.7 ) ) ) * 43758.5453 ); }
        float vnoise( vec2 p ) {
          vec2 i = floor( p ); vec2 f = fract( p ); f = f * f * ( 3.0 - 2.0 * f );
          return mix( mix( hash( i ), hash( i + vec2( 1, 0 ) ), f.x ), mix( hash( i + vec2( 0, 1 ) ), hash( i + vec2( 1, 1 ) ), f.x ), f.y );
        }
        void main() {
          if ( vGlow > 0.5 ) {
            float r = length( vC ) * 2.0;
            float a = pow( max( 0.0, 1.0 - r ), 2.2 ) * ( 0.85 + 0.15 * sin( uTime * 7.0 + vSeed ) );
            gl_FragColor = vec4( vec3( 1.0, 0.42, 0.12 ) * a * 0.6 * uI, 1.0 );
            return;
          }
          float y = vC.y;
          float n = vnoise( vec2( vC.x * 4.0 + vSeed, y * 3.0 - uTime * 3.2 ) ) * 0.6 + vnoise( vec2( vC.x * 9.0 - vSeed, y * 7.0 - uTime * 6.0 ) ) * 0.4;
          float wdt = 0.5 * ( 1.0 - y ) * ( 0.55 + 0.45 * sqrt( max( 0.0, y * 3.0 ) ) );
          wdt *= 0.7 + 0.6 * n;
          float x = abs( vC.x + ( n - 0.5 ) * 0.35 * y );
          float body = smoothstep( wdt, wdt * 0.35, x ) * smoothstep( 0.0, 0.08, y );
          body *= smoothstep( 1.0, 0.45 + 0.3 * n, y );
          float core = smoothstep( wdt * 0.6, 0.0, x ) * smoothstep( 0.7, 0.05, y );
          vec3 col = mix( vec3( 0.9, 0.18, 0.02 ), vec3( 1.0, 0.62, 0.18 ), body );
          col = mix( col, vec3( 1.0, 0.92, 0.65 ), core );
          gl_FragColor = vec4( col * body * 1.4 * uI, 1.0 );
        }`,
    });
    m.name = 'setFlames';
    const mesh = new THREE.Mesh(g, m);
    mesh.name = 'flames';
    mesh.frustumCulled = false;
    mesh.renderOrder = 5;
    freeze(mesh);
    return mesh;
  }

  /** Firelight flicker in 0.75…1.15, smooth and irregular. */
  function flicker(t, seed = 0) {
    return 0.93 + 0.09 * Math.sin(t * 7.3 + seed) + 0.06 * Math.sin(t * 13.1 + seed * 2.3) + 0.05 * Math.sin(t * 23.7 + seed * 0.7);
  }

  /** An unlit, fog-free bright surface (daylight seen through a doorway or smoke hole). */
  function glowMat(color, opts = {}) {
    const m = new THREE.MeshBasicMaterial({ color, fog: false, toneMapped: true, ...opts });
    m.name = 'setGlow';
    return m;
  }

  /** Pushes every vertex along its direction from the origin by amp * noise (lumpy stones, wool). */
  function lumpy(g, N, amp, freq, seed = 0) {
    if (!g.index) {
      // Polyhedra come unindexed (flat facets): weld them so the lumps shade smooth, and give
      // them a wrapped uv (welding drops the original seams).
      g.deleteAttribute('normal');
      g.deleteAttribute('uv');
      const w = mergeVertices(g, 1e-4);
      g.dispose();
      g = w;
      const p = g.attributes.position;
      const uv = new Float32Array(p.count * 2);
      for (let i = 0; i < p.count; i++) {
        uv[i * 2] = (Math.atan2(p.getZ(i), p.getX(i)) / Math.PI + 1) * 2;
        uv[i * 2 + 1] = p.getY(i) * 1.3;
      }
      g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
    }
    const pa = g.attributes.position;
    for (let i = 0; i < pa.count; i++) {
      _v.set(pa.getX(i), pa.getY(i), pa.getZ(i));
      const d = 1 + amp * N.noise3(_v.x * freq + seed, _v.y * freq - seed, _v.z * freq + seed * 0.5)
        + amp * 0.4 * N.noise3(_v.x * freq * 2.7 - seed, _v.y * freq * 2.7, _v.z * freq * 2.7 + seed);
      pa.setXYZ(i, _v.x * d, _v.y * d, _v.z * d);
    }
    g.computeVertexNormals();
    return g;
  }

  /** A fieldstone: a lumpy, slightly flattened icosahedron of radius ~1 (unit before scaling). */
  function stoneGeo(N, seed, detail = 1) {
    const g = new THREE.IcosahedronGeometry(1, detail);
    return lumpy(g, N, 0.22, 1.3, seed);
  }

  /** A turned vessel (pail, bowl, krater) from [radius, height] pairs, bottom to rim and back in. */
  function vessel(profile, segs = 14) {
    return new THREE.LatheGeometry(profile.map(([r, h]) => new THREE.Vector2(r, h)), segs);
  }

  /** Painted wood grain (olive, oak, pine by tone): long streaks with a few knots. */
  function woodTex(base = '#7a5a3a', dark = '#4a3320', light = '#9c7a52', { w = 256, h = 256, repeat = [1, 1] } = {}) {
    return canvasTex(w, h, (g) => {
      g.fillStyle = base;
      g.fillRect(0, 0, w, h);
      let s = 7;
      const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
      for (let i = 0; i < 110; i++) {
        const x = rnd() * w;
        g.strokeStyle = rnd() < 0.5 ? dark : light;
        g.globalAlpha = 0.12 + rnd() * 0.25;
        g.lineWidth = 0.6 + rnd() * 2.2;
        g.beginPath();
        g.moveTo(x, 0);
        for (let y = 0; y <= h; y += 16) g.lineTo(x + Math.sin(y * 0.05 + i) * 2.5 + (rnd() - 0.5) * 1.5, y);
        g.stroke();
      }
      g.globalAlpha = 0.5;
      for (let i = 0; i < 4; i++) {
        g.fillStyle = dark;
        g.beginPath();
        g.ellipse(rnd() * w, rnd() * h, 2 + rnd() * 3, 5 + rnd() * 6, 0, 0, Math.PI * 2);
        g.fill();
      }
      g.globalAlpha = 1;
    }, { repeat });
  }

  /**
   * Soft camera-facing puffs (cloud, mist, spray): list of { pos, size, alpha?, seed? } with a
   * sprite texture (alpha = density), lit by the world's sky light; they drift slowly.
   */
  function puffs(list, map, { tint = [1, 1, 1], drift = 0.4, rise = 0, time = api.time, renderOrder = 6 } = {}) {
    const n = list.length;
    const pos = new Float32Array(n * 12);
    const corner = new Float32Array(n * 8);
    const info = new Float32Array(n * 12);
    const idx = new Uint16Array(n * 6);
    list.forEach((p, i) => {
      const cs = [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]];
      for (let k = 0; k < 4; k++) {
        const o = i * 4 + k;
        pos.set(p.pos, o * 3);
        corner.set(cs[k], o * 2);
        info.set([p.size, p.alpha ?? 1, p.seed ?? i * 2.17], o * 3);
      }
      idx.set([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3], i * 6);
    });
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setAttribute('corner', new THREE.BufferAttribute(corner, 2));
    g.setAttribute('info', new THREE.BufferAttribute(info, 3));
    g.setIndex(new THREE.BufferAttribute(idx, 1));
    const lit = api.lit || {};
    const m = new THREE.ShaderMaterial({
      uniforms: {
        uTime: time, map: { value: map }, uTint: { value: new THREE.Color(tint[0], tint[1], tint[2]) },
        uLight: lit.light || { value: new THREE.Color(1, 1, 1) }, uShade: lit.shade || { value: new THREE.Color(0.6, 0.65, 0.7) },
        uDrift: { value: drift }, uRise: { value: rise },
      },
      transparent: true,
      depthWrite: false,
      vertexShader: /* glsl */ `
        attribute vec2 corner;
        attribute vec3 info;
        uniform float uTime;
        uniform float uDrift;
        uniform float uRise;
        varying vec2 vUv;
        varying float vA;
        varying float vY;
        void main() {
          vec3 p = position;
          float ph = uTime * 0.1 + info.z;
          p.x += sin( ph ) * uDrift * info.x * 0.1;
          p.z += cos( ph * 0.7 ) * uDrift * info.x * 0.1;
          float life = fract( uTime * uRise * 0.05 + info.z * 0.37 );
          p.y += uRise > 0.0 ? life * info.x * 0.8 : 0.0;
          vA = info.y * ( uRise > 0.0 ? sin( life * 3.14159 ) : 1.0 );
          vec4 mv = modelViewMatrix * vec4( p, 1.0 );
          float a = info.z * 2.3 + uTime * 0.02;
          vec2 c = mat2( cos( a ), -sin( a ), sin( a ), cos( a ) ) * corner;
          mv.xy += c * info.x;
          vUv = corner + 0.5;
          vY = corner.y;
          gl_Position = projectionMatrix * mv;
        }`,
      fragmentShader: /* glsl */ `
        uniform sampler2D map;
        uniform vec3 uTint;
        uniform vec3 uLight;
        uniform vec3 uShade;
        varying vec2 vUv;
        varying float vA;
        varying float vY;
        void main() {
          vec4 t = texture2D( map, vUv );
          vec3 col = mix( uShade, uLight, 0.45 + 0.35 * vY ) * uTint * t.rgb;
          gl_FragColor = vec4( col, t.a * vA );
          #include <tonemapping_fragment>
          #include <colorspace_fragment>
        }`,
    });
    m.name = 'setPuffs';
    const mesh = new THREE.Mesh(g, m);
    mesh.frustumCulled = false;
    mesh.renderOrder = renderOrder;
    freeze(mesh);
    return mesh;
  }

  return { THREE, mat, canvasTex, puffs, mtx, prep, bucket, freeze, instanced, flames, flicker, glowMat, lumpy, stoneGeo, vessel, woodTex, _v };
}

/** Smooth hermite step (local copy; the kit has no core imports). */
export function sstep(a, b, v) {
  const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
  return t * t * (3 - 2 * t);
}
