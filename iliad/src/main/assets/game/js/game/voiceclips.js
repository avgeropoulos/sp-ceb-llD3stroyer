// Recorded voice lines: game/chapters.js LINES key -> clip length in seconds.
// The clips are audio/voice/<key>.ogg (Opus, mono, 48 kHz), rendered offline with the
// open Kokoro neural voice model (Apache-2.0), one voice per speaker. Generated; edit LINES, not this.

export const CLIP_SECONDS = {};

/** The clip of line `key` as the 'voice' event carries it, or null when it has none. */
export function clipFor(key) {
  const dur = Object.prototype.hasOwnProperty.call(CLIP_SECONDS, key) ? CLIP_SECONDS[key] : 0;
  return dur > 0 ? { file: 'audio/voice/' + key + '.ogg', dur } : null;
}
