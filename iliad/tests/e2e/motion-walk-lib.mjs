// A motion-mode player for the end-to-end scripts (motion-walk-*.mjs), on review-motion-lib's
// harness: the phone's motion is synthesized and fed through the fake Android bridge, and the
// glass is touched with real PointerEvents on the DOM. The pilot never writes the player's
// position or yaw: it WALKS only with the thumb stick and TURNS only by turning the phone (gyro
// look), so a chapter it finishes is one a motion player can finish.
export function installPilot() {
  const R = window.__R;
  const g = window.__game;
  const ctx = g.ctx;
  const SRC = 'android';
  const STICK_ID = 11;
  const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
  const P = {
    stick: null, // the stick thumb's start point while it is down
    shieldSeen: 0, // frames with the shield held while only the stick thumb was down
    shieldTouch: false,
    log: [],
    turned: 0, // rad the gyro look has turned the view under face()
    /** The stick zone's middle (the off hand's side), clear of the corner buttons. */
    home() {
      const left = !!ctx.settings.leftHanded;
      return { x: Math.round(window.innerWidth * (left ? 0.82 : 0.18)), y: Math.round(window.innerHeight * 0.62) };
    },
    /** Thumb down on the stick side and pushed by (fx, fz) in −1..1 (fz > 0: forward). */
    push(fx, fz) {
      const h = P.stick || P.home();
      if (!P.stick) {
        R.touch('pointerdown', h.x, h.y, STICK_ID);
        P.stick = h;
      }
      R.touch('pointermove', h.x + fx * 56, h.y - fz * 56, STICK_ID);
    },
    lift() {
      if (!P.stick) return;
      R.touch('pointerup', P.stick.x, P.stick.y, STICK_ID);
      P.stick = null;
    },
    onFrame: null, // called after every frame the pilot runs
    walked: 0, // metres moved while the stick thumb was pushing
    frames(n) {
      const p = ctx.player.pos;
      let x = p.x, z = p.z;
      R.frames(n, 1 / 60, () => {
        if (P.stick && !P.shieldTouch && ctx.input.shieldHeld) P.shieldSeen++;
        const d = Math.hypot(p.x - x, p.z - z);
        if (P.stick && d < 0.5) P.walked += d;
        x = p.x;
        z = p.z;
        if (P.onFrame) P.onFrame();
      });
    },
    bearing(t) {
      const p = ctx.player.pos;
      const x = t.pos ? t.pos.x : t[0];
      const z = t.pos ? t.pos.z : t[2];
      return Math.atan2(p.x - x, p.z - z);
    },
    dist(t) {
      const p = ctx.player.pos;
      const x = t.pos ? t.pos.x : t[0];
      const z = t.pos ? t.pos.z : t[2];
      return Math.hypot(p.x - x, p.z - z);
    },
    /** Turns the PHONE until the view faces `yaw` (closed loop on what the gyro look did). */
    face(yaw, tol = 0.12) {
      let gain = 1;
      for (let i = 0; i < 12; i++) {
        const d = wrap(yaw - ctx.player.yaw);
        if (Math.abs(d) <= tol) return true;
        const want = Math.max(-1.1, Math.min(1.1, d / gain));
        const y0 = ctx.player.yaw;
        const samples = g.synth([{ kind: 'turn', yaw: want, duration: Math.max(0.5, Math.abs(want) * 1.1) }, { kind: 'idle', duration: 0.25 }], { rot: window.__nativeRot });
        const { dur } = R.feed(samples, SRC);
        P.frames(Math.ceil((dur + 0.1) * 60));
        const got = wrap(ctx.player.yaw - y0);
        P.turned += Math.abs(got);
        if (Math.abs(want) > 0.2 && Math.abs(got) > 0.05) gain = Math.max(0.3, Math.min(3, got / want));
      }
      return Math.abs(wrap(yaw - ctx.player.yaw)) <= tol * 2;
    },
    /** Walks to within r of the target (a point or an actor): face it, push the stick, correct. */
    walkTo(target, r, maxS = 40, stop = null) {
      const t0 = ctx.time.gnow;
      while (P.dist(target) > r && ctx.time.gnow - t0 < maxS && !(stop && stop())) {
        if (Math.abs(wrap(P.bearing(target) - ctx.player.yaw)) > 0.3) {
          P.push(0, 0);
          P.face(P.bearing(target));
        }
        P.push(0, 1);
        P.frames(20);
      }
      P.lift();
      P.frames(2);
      return P.dist(target) <= r || !!(stop && stop());
    },
    /** One swing of the phone (dir: rad, 0 = to the right), through the sensors. */
    swing(dir = 0, speed = 10) {
      const samples = g.synth([{ kind: 'swing', dir, speed }, { kind: 'idle', duration: 0.2 }], { rot: window.__nativeRot });
      const { dur } = R.feed(samples, SRC);
      P.frames(Math.ceil((dur + 0.05) * 60));
    },
    still(s) {
      const samples = g.synth([{ kind: 'idle', duration: s }], { rot: window.__nativeRot });
      R.feed(samples, SRC);
      P.frames(Math.ceil(s * 60));
    },
    note(what) {
      const p = ctx.player;
      const o = ctx.waves.objective;
      P.log.push(`${ctx.time.gnow.toFixed(1)}s ${what} | pos ${p.pos.x.toFixed(1)},${p.pos.z.toFixed(1)} yaw ${p.yaw.toFixed(2)} | objective: ${o ? o.text : '-'}`);
    },
    shot() {
      R.draw();
    },
  };
  window.__P = P;
  return true;
}
