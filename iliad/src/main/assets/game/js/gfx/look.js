/**
 * The light the characters' shared shader takes from the hour besides the scene lights
 * (gfx/characters/atlas.js reads it, gfx/world.js sets it in setTimeOfDay): uniforms only, one
 * object for every character material, written when the time of day changes and never per frame.
 */
import * as THREE from 'three';

export const LOOK = {
  /** The sky's light on the edges of a body turned away from the eye (linear RGB, scene units). */
  rim: { value: new THREE.Color(0.5, 0.56, 0.66) },
};
