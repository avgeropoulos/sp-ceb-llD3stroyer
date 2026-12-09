/**
 * Post-processing: bloom (DESIGN.md §15). On Medium and High quality, with Settings → Display →
 * Glow on, the frame is drawn through an EffectComposer: the world, then the first-person view over
 * it (depth cleared, as main.js's direct path does), then a soft bloom on what is brighter than
 * BLOOM.threshold (the sun on bronze, the raging blade, sparks), then OutputPass (the renderer's
 * tone mapping and sRGB, which a render target skips). The bloom works at half resolution.
 * Low quality, or Glow off, keeps the direct two-pass render.
 */
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { Pass } from 'three/addons/postprocessing/Pass.js';

export const BLOOM = Object.freeze({ strength: 0.5, radius: 0.5, threshold: 0.82, scale: 0.5 });

/** Is bloom wanted at this quality with these settings? */
export function bloomWanted(quality, settings) {
  return quality !== 'low' && !(settings && settings.glow === false);
}

// Draws the first-person view into the composer's buffer, over the world, after clearing depth.
class ViewmodelPass extends Pass {
  constructor(scene, camera) {
    super();
    this.scene = scene;
    this.camera = camera;
    this.needsSwap = false;
    this.draw = true;
  }

  render(renderer, writeBuffer, readBuffer) {
    if (!this.draw) return;
    const auto = renderer.autoClear;
    renderer.autoClear = false;
    renderer.setRenderTarget(this.renderToScreen ? null : readBuffer);
    renderer.clearDepth();
    renderer.render(this.scene, this.camera);
    renderer.autoClear = auto;
  }
}

/**
 * @param {THREE.WebGLRenderer} renderer
 * @param {{ scene: THREE.Scene, camera: THREE.Camera, vm: { scene: THREE.Scene, camera: THREE.Camera }, antialias: boolean }} o
 */
export function createPost(renderer, { scene, camera, vm, antialias }) {
  const size = new THREE.Vector2();
  renderer.getSize(size);
  const target = new THREE.WebGLRenderTarget(size.x, size.y, {
    type: THREE.HalfFloatType,
    samples: antialias ? 4 : 0,
  });
  const composer = new EffectComposer(renderer, target);
  const worldPass = new RenderPass(scene, camera);
  const vmPass = new ViewmodelPass(vm.scene, vm.camera);
  const bloom = new UnrealBloomPass(new THREE.Vector2(size.x * BLOOM.scale, size.y * BLOOM.scale), BLOOM.strength, BLOOM.radius, BLOOM.threshold);
  composer.addPass(worldPass);
  composer.addPass(vmPass);
  composer.addPass(bloom);
  composer.addPass(new OutputPass());

  return {
    composer,
    bloom,
    /** Draws a frame: the world, the first-person view when `drawVm`, bloom and the output. */
    render(drawVm) {
      vmPass.draw = !!drawVm;
      composer.render();
    },
    /** Follows the renderer's size and pixel ratio (main.js applySize). */
    setSize(w, h, pixelRatio) {
      composer.setPixelRatio(pixelRatio);
      composer.setSize(w, h);
      bloom.setSize(Math.max(1, Math.round(w * pixelRatio * BLOOM.scale)), Math.max(1, Math.round(h * pixelRatio * BLOOM.scale)));
    },
    dispose() {
      composer.dispose();
      bloom.dispose();
    },
  };
}
