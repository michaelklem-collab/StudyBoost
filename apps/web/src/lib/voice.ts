import { settings } from './store.ts';

/** Reads text aloud with the voice that comes with the device. Nothing is sent anywhere. */
export const canSpeak = () => typeof speechSynthesis !== 'undefined' && typeof SpeechSynthesisUtterance !== 'undefined';
let turn = 0;
export const hush = () => { turn++; if (canSpeak()) speechSynthesis.cancel(); };
/** `then` always runs once, also when it is silent or the device has no voice, unless something else is said first. */
export function say(text: string, then?: () => void, silent = false) {
  hush(); const mine = turn; let over = false; const end = () => { if (over || mine !== turn) return; over = true; then?.(); };
  const read = 900 + text.length * 62; // About how long it takes to read or say.
  if (silent || !canSpeak()) { setTimeout(end, read); return; }
  const u = new SpeechSynthesisUtterance(text); u.lang = 'en'; u.rate = 1.02; const v = speechSynthesis.getVoices().filter((x) => x.lang.startsWith('en')); const own = v.find((x) => x.lang === navigator.language && x.localService) ?? v.find((x) => x.localService) ?? v[0]; if (own) { u.voice = own; u.lang = own.lang; }
  u.onend = end; u.onerror = end; speechSynthesis.speak(u);
  // Some browsers accept the text and never say a word or report back.
  setTimeout(end, read * 2 + 2500);
}
/** Says it only when the person has turned the voice on. */
export const coach = (text: string) => { if (settings().voice) say(text); };
