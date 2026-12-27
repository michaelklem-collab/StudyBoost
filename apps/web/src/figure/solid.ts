import { BONES, PARTS, rig } from '@tensile/core/motion/body.ts';
import { drawEquip, type Camera } from '@tensile/core/motion/draw.ts';
import type { Figure } from '@tensile/core/motion/player.ts';
import bodyUrl from './body.bin?url';
import { Solids } from './mesh.ts';
import type { FigureInk, Lit, Place } from './paint.ts';

/** How the demonstrator looks. Skin and hair are colours; `build` blends between two body shapes. */
export interface Look { build: number; skin: string; hair: string; bun: boolean }

const BODY_VS = `#version 300 es
precision highp float;
layout(location=0) in vec3 aP; layout(location=1) in vec3 aD; layout(location=2) in vec3 aN; layout(location=3) in vec3 aM; layout(location=4) in uvec4 aB; layout(location=5) in vec4 aW; layout(location=6) in vec2 aG; layout(location=7) in float aA;
uniform vec4 uBone[${BONES * 3}]; uniform mat4 uView; uniform float uBuild;
out vec3 vP; out vec3 vN; out vec3 vR; out vec2 vG; out float vA;
void main(){ vec4 p = vec4(aP * 2.0479375 + aD * 0.0508 * uBuild, 1.0); vec3 n = normalize(mix(aN, aM, uBuild)); vec4 a = vec4(0.0), b = vec4(0.0), c = vec4(0.0);
  for (int i = 0; i < 4; i++) { int k = int(aB[i]) * 3; a += uBone[k] * aW[i]; b += uBone[k+1] * aW[i]; c += uBone[k+2] * aW[i]; }
  vP = vec3(dot(a, p), dot(b, p), dot(c, p)); vN = vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)); vR = aP * 2.0479375; vG = aG; vA = aA; gl_Position = uView * vec4(vP, 1.0); }`;
const GEAR_VS = `#version 300 es
precision highp float;
layout(location=0) in vec3 aP; layout(location=1) in vec3 aN; layout(location=2) in vec4 aC; uniform mat4 uView; out vec3 vP; out vec3 vN; out vec4 vC;
void main(){ vP = aP; vN = aN; vC = aC; gl_Position = uView * vec4(aP, 1.0); }`;
const LIGHT = `
uniform highp sampler2DShadow uShade; uniform mat4 uSun; uniform vec3 uKey, uEye, uSky, uGround; uniform float uTexel;
float shade(vec3 p, vec3 n, float spread){ vec4 q = uSun * vec4(p + n * 0.012, 1.0); vec3 s = q.xyz * 0.5 + 0.5; if (s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0) return 1.0; float r = 0.0; for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) r += texture(uShade, vec3(s.xy + vec2(i, j) * uTexel * spread, s.z - 0.0016)); return r / 25.0; }
vec3 lit(vec3 base, vec3 n, vec3 p, float ao, float gloss, float shine, vec3 bleed){ vec3 v = uEye; float nl = dot(n, uKey); float s = shade(p, n, 1.1);
  float d = clamp((nl + 0.12) / 1.12, 0.0, 1.0); d = d * mix(0.24, 1.0, s); vec3 amb = mix(uGround, uSky, n.y * 0.5 + 0.5) * (0.35 + 0.65 * ao); vec3 h = normalize(uKey + v); float sp = pow(max(dot(n, h), 0.0), gloss) * shine * s; float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0) * (0.35 + 0.65 * ao) * smoothstep(-0.2, 0.6, n.y);
  float edge = smoothstep(0.0, 0.35, nl + 0.18) * (1.0 - smoothstep(0.1, 0.55, nl)); return base * (amb + vec3(1.0, 0.965, 0.91) * d * 1.18) + bleed * edge * 0.09 * ao + vec3(sp) + uSky * rim * 0.42; }
vec3 tone(vec3 c){ c = c / (1.0 + max(max(c.r, c.g), c.b) * 0.16); return pow(max(c, 0.0), vec3(1.0 / 2.2)); }`;
const BODY_FS = `#version 300 es
precision highp float;
in vec3 vP; in vec3 vN; in vec3 vR; in vec2 vG; in float vA; out vec4 o; uniform vec3 uSkin, uHair, uShirt, uShorts, uShoe, uSole, uHot, uWarm; uniform float uGlow, uBuild; ${LIGHT}
float cut(float d){ float w = max(fwidth(d) * 0.75, 1e-5); return smoothstep(-w, w, d); }
void main(){
  vec3 r = vR; float a = abs(r.z); vec3 n = normalize(vN); float t = (r.y - 1.41) * ${(-Math.cos((50 * Math.PI) / 180)).toFixed(6)} + (a - 0.18) * ${Math.sin((50 * Math.PI) / 180).toFixed(6)};
  float sleeve = min(t - 0.135, 0.1 - abs((r.y - 1.41) * ${Math.sin((50 * Math.PI) / 180).toFixed(6)} + (a - 0.18) * ${Math.cos((50 * Math.PI) / 180).toFixed(6)})); vec3 base = uSkin; float gloss = 26.0, shine = 0.075; vec3 bleed = uSkin * vec3(1.0, 0.28, 0.16);
  float fl = 1.727 - a * a * 6.0; float hl = r.x > 0.03 ? fl : r.x > -0.015 ? 1.672 + (fl - 1.672) * pow((r.x + 0.015) / 0.045, 1.5) : max(1.588, 1.672 - (-0.015 - r.x) * 2.4); float hairy = smoothstep(-0.003, 0.004, r.y - hl) * step(1.55, r.y);
  if (r.y > 1.55) { vec2 f = vec2(a - 0.0295, r.y - 1.6735); float front = step(0.055, r.x);
    float eye = length(vec2(f.x / 0.0125, f.y / 0.0062)); float iris = length(vec2(f.x + 0.0005, f.y * 1.05) / 0.0056); float lid = abs(f.y - 0.0055 + f.x * f.x * 24.0) ;
    base = mix(base, vec3(0.62, 0.6, 0.58), front * (1.0 - smoothstep(0.88, 1.05, eye))); base = mix(base, vec3(0.05, 0.035, 0.03), front * (1.0 - smoothstep(0.85, 1.1, iris)) * step(eye, 1.05)); base = mix(base, uHair * 0.6, front * (1.0 - smoothstep(0.0009, 0.0024, lid)) * (1.0 - smoothstep(0.012, 0.0145, abs(f.x))));
    float brow = abs(f.y - 0.0185 + pow(max(0.0, f.x - 0.004), 2.0) * 14.0 - f.x * 0.06); base = mix(base, uHair, front * 0.85 * (1.0 - smoothstep(0.0022, 0.0042, brow)) * (1.0 - smoothstep(0.015, 0.019, abs(f.x - 0.001))));
    float lip = length(vec2(r.z / 0.0225, (r.y - 1.603) / 0.0092)); base = mix(base, uSkin * vec3(0.82, 0.55, 0.52), step(0.06, r.x) * 0.75 * (1.0 - smoothstep(0.75, 1.1, lip))); base = mix(base, uSkin * 0.35, step(0.06, r.x) * 0.7 * (1.0 - smoothstep(0.0005, 0.0017, abs(r.y - 1.6028))) * (1.0 - smoothstep(0.017, 0.021, a))); }
  if (hairy > 0.0) { base = mix(base, uHair * (0.94 + 0.06 * sin(r.z * 900.0 + r.x * 260.0)), hairy); gloss = mix(gloss, 34.0, hairy); shine = mix(shine, 0.09, hairy); bleed *= 1.0 - hairy; }
  float collar = min(length(vec3((r.x + 0.004) * 0.8, (r.y - 1.512) * 0.95, a * 0.86)) - 0.074, 1.522 - r.y); float tee = cut(collar) * cut(-sleeve) * step(0.94, r.y) * step(r.y, 1.56); float shorts = step(a, 0.26) * cut(0.999 - r.y) * cut(r.y - 0.665);
  float cloth = max(tee, shorts); vec3 fab = mix(uShirt, uShorts, shorts); float trim = max(tee * (1.0 - smoothstep(0.0, 0.009, collar)), shorts * smoothstep(0.972, 0.974, r.y)); fab *= 1.0 - 0.22 * trim; float side = shorts * smoothstep(0.0, 0.002, 0.012 - abs(r.x + 0.004)) * step(0.13, a) * step(r.y, 0.97); fab = mix(fab, uSole, side * 0.55);
  base = mix(base, fab, cloth); gloss = mix(gloss, 9.0, cloth); shine = mix(shine, 0.035, cloth); bleed *= 1.0 - cloth;
  if (r.y < 0.17) { float sock = cut(0.165 - r.y); float shoe = cut(max(0.119 - r.y, (r.x - 0.075) * 4.0)); base = mix(base, uSole * 0.92, sock); vec3 up = mix(uShoe, uHot, (1.0 - smoothstep(0.011, 0.013, abs(r.x * 1.25 + r.y - 0.098))) * step(0.034, r.y) * step(0.02, a - 0.095 + 0.0) ); base = mix(base, up, shoe); float sole = cut(0.0335 + 0.012 * smoothstep(0.1, 0.2, r.x) - r.y); base = mix(base, uSole, sole); bleed *= 1.0 - sock; gloss = 18.0; shine = 0.05; }
  vec3 c0 = base; float g1 = vG.x * uGlow, g2 = vG.y * uGlow; vec3 hot = mix(uHot, base * 0.5 + uHot * 0.6, 0.12); base = mix(base, uWarm * (0.75 + 0.25 * dot(c0, vec3(0.4))), g2 * 0.62); base = mix(base, hot, g1 * 0.92);
  vec3 c = lit(base, n, vP, vA, gloss, shine, bleed); c += uHot * g1 * 0.12; o = vec4(tone(c), 1.0); }`;
const GEAR_FS = `#version 300 es
precision highp float;
in vec3 vP; in vec3 vN; in vec4 vC; out vec4 o; ${LIGHT}
void main(){ vec3 n = normalize(vN); if (dot(n, uEye) < 0.0) n = -n; float m = vC.a; o = vec4(tone(lit(vC.rgb, n, vP, 1.0, mix(10.0, 60.0, m), mix(0.03, 0.55, m), vec3(0.0)) + vC.rgb * m * pow(max(0.0, n.y * 0.5 + 0.5), 4.0) * 0.5), 1.0); }`;
const FLOOR_FS = `#version 300 es
precision highp float;
in vec3 vP; in vec3 vN; in vec4 vC; out vec4 o; ${LIGHT} uniform vec3 uMid; uniform float uDark;
void main(){ float s = 1.0 - shade(vP, vec3(0.0), 2.6); float d = length((vP.xz - uMid.xz)) ; float a = s * uDark * (1.0 - smoothstep(0.7, 1.7, d)); o = vec4(vec3(0.0), a); }`;
const DEPTH_FS = `#version 300 es
precision mediump float; out vec4 o; void main(){ o = vec4(1.0); }`;

type M4 = Float32Array;
/** How far the camera stands back. */
export const FAR = 5.4;
/** The file holds the right half of the body, a column at a time. Add the left half. */
function mirror(file: ArrayBuffer) {
  const head = new DataView(file); const h = head.getUint32(4, true), ni = head.getUint32(8, true); const from = new Uint8Array(file, 16, 28 * h); const index = new Uint16Array(file.slice(16 + 28 * h, 16 + 28 * h + ni * 2));
  const z = new Int16Array(file.slice(16, 16 + 6 * h)); const twin = new Uint16Array(h); let V = h; for (let i = 0; i < h; i++) twin[i] = z[i * 3 + 2] === 0 ? i : V++;
  const columns = new Uint8Array(28 * V); const neg = (b: number) => (256 - b) & 255; const limbs = 5, side = (BONES - limbs) / 2;
  for (const [off, w] of [[0, 6], [6, 3], [9, 3], [12, 3], [15, 4], [19, 4], [23, 4], [27, 1]] as const) { columns.set(from.subarray(off * h, (off + w) * h), off * V); for (let i = 0; i < h; i++) { const t = twin[i]!; if (t === i) continue; for (let b = 0; b < w; b++) { let v = from[off * h + i * w + b]!; if (off === 15 && v >= limbs) v = v >= limbs + side ? v - side : v + side; if ((off === 6 || off === 9 || off === 12) && b === 2) v = neg(v); columns[off * V + t * w + b] = v; } if (off === 0) new DataView(columns.buffer).setInt16(t * 6 + 4, -z[i * 3 + 2]!, true); } }
  const all = new Uint16Array(ni * 2); all.set(index); for (let i = 0; i < ni; i += 3) { all[ni + i] = twin[index[i]!]!; all[ni + i + 1] = twin[index[i + 2]!]!; all[ni + i + 2] = twin[index[i + 1]!]!; } return { verts: V, columns, index: all };
}
/** The same body with far fewer triangles: points that share a small cell, a bone and a facing become one. Enough for shadows and slow devices. */
function coarse(v: { verts: number; columns: Uint8Array; index: Uint16Array }, cell: number) {
  const at = new Int16Array(v.columns.buffer, 0, v.verts * 3); const n = new Int8Array(v.columns.buffer, 6 * v.verts, v.verts * 3); const bone = v.columns.subarray(15 * v.verts); const first = new Map<string, number>(); const to = new Uint16Array(v.verts);
  for (let i = 0; i < v.verts; i++) { const face = [0, 1, 2].reduce((a, j) => (Math.abs(n[i * 3 + j]!) > Math.abs(n[i * 3 + a]!) ? j : a), 0); const key = `${Math.floor(at[i * 3]! / cell)},${Math.floor(at[i * 3 + 1]! / cell)},${Math.floor(at[i * 3 + 2]! / cell)},${bone[i * 4]},${face}${n[i * 3 + face]! > 0}`; let f = first.get(key); if (f === undefined) first.set(key, (f = i)); to[i] = f; }
  const out = new Uint16Array(v.index.length); let k = 0; for (let i = 0; i < v.index.length; i += 3) { const a = to[v.index[i]!]!, b = to[v.index[i + 1]!]!, c = to[v.index[i + 2]!]!; if (a !== b && b !== c && a !== c) { out[k++] = a; out[k++] = b; out[k++] = c; } } return out.slice(0, k);
}
/** Whether this device draws 3D without a graphics chip. */
const chipless = () => { const gl = document.createElement('canvas').getContext('webgl2'); if (!gl) return false; const x = gl.getExtension('WEBGL_debug_renderer_info'); const name = String(gl.getParameter(x ? x.UNMASKED_RENDERER_WEBGL : gl.RENDERER)); gl.getExtension('WEBGL_lose_context')?.loseContext(); return /swiftshader|llvmpipe|softpipe|software|basic render/i.test(name); };
const hex = (h: string): [number, number, number] => [1, 3, 5].map((i) => (parseInt(h.slice(i, i + 2), 16) / 255) ** 2.2) as [number, number, number];

export class Solid {
  canvas: HTMLCanvasElement | OffscreenCanvas; private gl: WebGL2RenderingContext; private prog: Record<'body' | 'gear' | 'floor' | 'bodyD' | 'gearD', WebGLProgram>; private loc = new Map<WebGLProgram, Map<string, WebGLUniformLocation | null>>();
  private n: number; private vao: WebGLVertexArrayObject; private glow: WebGLBuffer; private parts: Uint8Array; private verts: number; private gearVao: WebGLVertexArrayObject; private gearBuf: WebGLBuffer; private shadow: WebGLFramebuffer; private depth: WebGLTexture; private bones = new Float32Array(BONES * 12); private lastLit: Lit | undefined;
  private solids: Solids; /** Use the simpler body, on devices that can't keep up. */ plain: boolean; private few: number; /** Pixels along one side of the shadow map. */ private map: number; private ink!: FigureInk; private cols = new Map<string, readonly [number, number, number, number]>(); lost = false;
  constructor(file: ArrayBuffer) {
    const c = document.createElement('canvas'); c.width = c.height = 64; const want = { alpha: true, premultipliedAlpha: true, powerPreference: 'low-power' } as const; /* Smooth edges and fine shadows only where a graphics chip does the work. */ const chip = !chipless(); this.plain = !chip; const gl = c.getContext('webgl2', { ...want, antialias: chip }); if (!gl) throw new Error('No WebGL2'); this.map = chip ? 1024 : 512; this.canvas = c; this.gl = gl; c.addEventListener('webglcontextlost', () => { this.lost = true; ready = undefined; });
    const make = (vs: string, fs: string) => { const p = gl.createProgram()!; for (const [k, s] of [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]] as const) { const h = gl.createShader(k)!; gl.shaderSource(h, s); gl.compileShader(h); if (!gl.getShaderParameter(h, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(h) ?? 'shader'); gl.attachShader(p, h); } gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS) && !gl.isContextLost()) throw new Error(gl.getProgramInfoLog(p) ?? 'link'); return p; };
    this.prog = { body: make(BODY_VS, BODY_FS), gear: make(GEAR_VS, GEAR_FS), floor: make(GEAR_VS, FLOOR_FS), bodyD: make(BODY_VS, DEPTH_FS), gearD: make(GEAR_VS, DEPTH_FS) };
    const whole = mirror(file); const V = (this.verts = whole.verts); this.n = whole.index.length; const file2 = whole.columns; this.parts = file2.subarray(23 * V, 27 * V);
    this.vao = gl.createVertexArray()!; gl.bindVertexArray(this.vao); const buf = gl.createBuffer()!; gl.bindBuffer(gl.ARRAY_BUFFER, buf); gl.bufferData(gl.ARRAY_BUFFER, file2, gl.STATIC_DRAW);
    const at = (i: number, size: number, type: number, norm: boolean, off: number) => { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, size, type, norm, 0, off * V); }; at(0, 3, gl.SHORT, true, 0); at(1, 3, gl.BYTE, true, 6); at(2, 3, gl.BYTE, true, 9); at(3, 3, gl.BYTE, true, 12); gl.enableVertexAttribArray(4); gl.vertexAttribIPointer(4, 4, gl.UNSIGNED_BYTE, 0, 15 * V); at(5, 4, gl.UNSIGNED_BYTE, true, 19); at(7, 1, gl.UNSIGNED_BYTE, true, 27);
    this.glow = gl.createBuffer()!; gl.bindBuffer(gl.ARRAY_BUFFER, this.glow); gl.bufferData(gl.ARRAY_BUFFER, 2 * V, gl.DYNAMIC_DRAW); gl.enableVertexAttribArray(6); gl.vertexAttribPointer(6, 2, gl.UNSIGNED_BYTE, true, 0, 0);
    const ib = gl.createBuffer()!; gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, ib); const few = coarse(whole, 440); this.few = few.length; const both = new Uint16Array(this.n + few.length); both.set(whole.index); both.set(few, this.n); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, both, gl.STATIC_DRAW);
    this.gearVao = gl.createVertexArray()!; gl.bindVertexArray(this.gearVao); this.gearBuf = gl.createBuffer()!; gl.bindBuffer(gl.ARRAY_BUFFER, this.gearBuf); for (const [i, s, o] of [[0, 3, 0], [1, 3, 12], [2, 4, 24]] as const) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, s, gl.FLOAT, false, 40, o); }
    this.depth = gl.createTexture()!; gl.bindTexture(gl.TEXTURE_2D, this.depth); gl.texImage2D(gl.TEXTURE_2D, 0, gl.DEPTH_COMPONENT24, this.map, this.map, 0, gl.DEPTH_COMPONENT, gl.UNSIGNED_INT, null); for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE], [gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL]] as const) gl.texParameteri(gl.TEXTURE_2D, k, v);
    this.shadow = gl.createFramebuffer()!; gl.bindFramebuffer(gl.FRAMEBUFFER, this.shadow); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, this.depth, 0); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    this.solids = new Solids((part) => this.cols.get(part) ?? [0.3, 0.3, 0.3, 0]);
  }
  private u(p: WebGLProgram, name: string) { let m = this.loc.get(p); if (!m) this.loc.set(p, (m = new Map())); let l = m.get(name); if (l === undefined) m.set(name, (l = this.gl.getUniformLocation(p, name))); return l; }
  private setLit(lit: Lit) { if (this.lastLit === lit) return; this.lastLit = lit; const V = this.verts; const a = new Uint8Array(2 * V); const p = this.parts; const kind = [0, ...PARTS.map((x) => (lit.primary.has(x) ? 1 : lit.secondary.has(x) ? 2 : 0))]; for (let i = 0; i < V; i++) for (let c = 0; c < 2; c++) { const k = kind[p[i * 4 + c * 2]!]; const v = p[i * 4 + c * 2 + 1]!; if (k) { const o = i * 2 + k - 1; a[o] = Math.min(255, a[o]! + v); } } const gl = this.gl; gl.bindBuffer(gl.ARRAY_BUFFER, this.glow); gl.bufferSubData(gl.ARRAY_BUFFER, 0, a); }
  /** Gives back the room of larger pictures, which would be copied along with every small one. */
  trim() { this.canvas.width = this.canvas.height = 64; }
  /** Draw one instant into the shared canvas, bottom left, `w` by `h` pixels. */
  draw(fig: Figure, sec: number, cam: Camera, w: number, h: number, place: Place, ink: FigureInk, lit: Lit, look: Look, o: { glow?: number; floor?: boolean; light?: boolean } = {}) {
    const gl = this.gl; const c = this.canvas; if (c.width < w || c.height < h) { c.width = Math.max(c.width, w); c.height = Math.max(c.height, h); } this.setLit(lit);
    if (this.ink !== ink) { this.ink = ink; this.cols.clear(); for (const [k, m] of [['steel', 1], ['plate', 0.16], ['pad', 0.08], ['frame', 0.25], ['band', 0.1], ['cable', 0.4], ['floor', 0], ['wood', 0.05]] as const) this.cols.set(k, [...hex(o.light && k === 'floor' ? '#ccd3dc' : ink[k]), m]); }
    const { k, phase, side } = fig.track.pose(sec); const eq = fig.equipOn(side); const { grip } = rig(k, eq, fig.track.clip.under, this.bones); const s = this.solids; s.reset(); for (const q of eq) if (q.k === 'wall') drawEquip(s, k, [q]); const wall = s.count; this.cols.set('skin', [...hex(look.hair), 0.1]);
    for (const q of eq) if (q.k === 'box') s.block([q.x, q.h / 2, q.z ?? 0], (q.d ?? 0.5) / 2, q.h / 2, (q.w ?? 0.6) / 2, 'wood'); else if (q.k === 'mat') s.block([(q.x0 + q.x1) / 2, -0.009, 0], (q.x1 - q.x0) / 2, 0.009, q.z ?? 0.36, 'floor');
    drawEquip(s, { ...k, grip }, eq.filter((q) => q.k !== 'box' && q.k !== 'mat' && q.k !== 'wall'), phase);
    if (look.bun) { const f = k.headF; const hd = k.head; const at = (x: number, y: number) => [0, 1, 2].map((i) => hd[i]! + f.f[i]! * x + f.u[i]! * y) as unknown as readonly [number, number, number]; s.dot(at(-0.112, 0.062), 0.04, 'skin'); s.limb(at(-0.085, 0.058), 0.03, at(-0.112, 0.062), 0.03, 'skin'); }
    const gear = s.count; const g = o.floor === false ? 0 : 6; if (g) { const y = eq.some((q) => q.k === 'mat') ? -0.018 : 0; s.poly([[-2.2, y, -2.2], [2.2, y, -2.2], [2.2, y, 2.2], [-2.2, y, 2.2]], 'floor'); }
    gl.bindVertexArray(this.gearVao); gl.bindBuffer(gl.ARRAY_BUFFER, this.gearBuf); gl.bufferData(gl.ARRAY_BUFFER, s.data.subarray(0, s.count * 10), gl.DYNAMIC_DRAW);
    // ---- Camera: the same framing as the flat drawing, with a little perspective.
    const ya = (cam.yaw * Math.PI) / 180, pi = (cam.pitch * Math.PI) / 180; const R = [Math.cos(ya), 0, -Math.sin(ya)], U = [-Math.sin(pi) * Math.sin(ya), Math.cos(pi), -Math.sin(pi) * Math.cos(ya)], F = [Math.cos(pi) * Math.sin(ya), Math.sin(pi), Math.cos(pi) * Math.cos(ya)];
    const cx = place.x, cy = -place.y, kx = (2 * place.k) / w, ky = (2 * place.k) / h, ox = (2 * place.ox) / w, oy = (-2 * place.oy) / h, D = FAR; const view = new Float32Array(16) as M4; for (let i = 0; i < 3; i++) { view[i * 4] = R[i]! * kx * D - F[i]! * ox; view[i * 4 + 1] = U[i]! * ky * D - F[i]! * oy; view[i * 4 + 2] = -F[i]! * 1.35; view[i * 4 + 3] = -F[i]!; } view[12] = (ox - cx * kx) * D; view[13] = (oy - cy * ky) * D; view[14] = 0; view[15] = D;
    const L0 = [0, 1, 2].map((i) => -0.62 * R[i]! + 0.62 * F[i]! + (i === 1 ? 1.15 : 0)); const ll = Math.hypot(...L0); const L = L0.map((x) => x / ll) as [number, number, number]; const mid = [(k.hip[0] + k.neck[0]) / 2, 0.75, (k.hip[2] + k.neck[2]) / 2];
    const A = [L[2], 0, -L[0]]; const al = Math.hypot(...A) || 1; A.forEach((x, i) => { A[i] = x / al; }); const B = [L[1] * A[2]! - L[2] * A[1]!, L[2] * A[0]! - L[0] * A[2]!, L[0] * A[1]! - L[1] * A[0]!]; const S = 1.45; const sun = new Float32Array(16); const off = (q: readonly number[]) => q[0]! * mid[0]! + q[1]! * mid[1]! + q[2]! * mid[2]!; for (let i = 0; i < 3; i++) { sun[i * 4] = A[i]! / S; sun[i * 4 + 1] = B[i]! / S; sun[i * 4 + 2] = -L[i]! / 2.6; } sun[12] = -off(A) / S; sun[13] = -off(B) / S; sun[14] = off(L) / 2.6; sun[15] = 1;
    const run = (p: WebGLProgram, m: M4) => { gl.useProgram(p); gl.uniformMatrix4fv(this.u(p, 'uView'), false, m); }; const dressed = (p: WebGLProgram) => { gl.uniform4fv(this.u(p, 'uBone'), this.bones); gl.uniform1f(this.u(p, 'uBuild'), look.build); };
    // ---- Shadow map, then the picture.
    gl.enable(gl.DEPTH_TEST); gl.disable(gl.BLEND); gl.bindFramebuffer(gl.FRAMEBUFFER, this.shadow); gl.viewport(0, 0, this.map, this.map); gl.clear(gl.DEPTH_BUFFER_BIT); gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, null); gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(1.5, 3);
    run(this.prog.bodyD, sun); dressed(this.prog.bodyD); gl.bindVertexArray(this.vao); gl.drawElements(gl.TRIANGLES, this.few, gl.UNSIGNED_SHORT, this.n * 2); run(this.prog.gearD, sun); gl.bindVertexArray(this.gearVao); if (gear > wall) gl.drawArrays(gl.TRIANGLES, wall, gear - wall); gl.disable(gl.POLYGON_OFFSET_FILL);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, w, h); gl.enable(gl.SCISSOR_TEST); gl.scissor(0, 0, w, h); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.disable(gl.SCISSOR_TEST); gl.bindTexture(gl.TEXTURE_2D, this.depth);
    const lights = (p: WebGLProgram) => { gl.uniform1i(this.u(p, 'uShade'), 0); gl.uniformMatrix4fv(this.u(p, 'uSun'), false, sun); gl.uniform3f(this.u(p, 'uKey'), ...L); gl.uniform3f(this.u(p, 'uEye'), F[0]!, F[1]!, F[2]!); gl.uniform1f(this.u(p, 'uTexel'), 1 / this.map); if (o.light) { gl.uniform3f(this.u(p, 'uSky'), 0.62, 0.65, 0.7); gl.uniform3f(this.u(p, 'uGround'), 0.34, 0.32, 0.31); } else { gl.uniform3f(this.u(p, 'uSky'), 0.5, 0.56, 0.66); gl.uniform3f(this.u(p, 'uGround'), 0.17, 0.155, 0.16); } };
    const P = this.prog; if (wall) { run(P.gear, view); lights(P.gear); gl.bindVertexArray(this.gearVao); gl.depthMask(false); gl.drawArrays(gl.TRIANGLES, 0, wall); gl.depthMask(true); } run(P.body, view); dressed(P.body); lights(P.body); const col = (n: string, h: string) => gl.uniform3f(this.u(P.body, n), ...hex(h)); col('uSkin', look.skin); col('uHair', look.hair); col('uShirt', o.light ? '#5d6573' : '#454c58'); col('uShorts', o.light ? '#2c323c' : '#23282f'); col('uShoe', o.light ? '#3a404b' : '#363c47'); col('uSole', '#eceef1'); col('uHot', ink.primary); col('uWarm', ink.secondary); gl.uniform1f(this.u(P.body, 'uGlow'), o.glow ?? 1);
    gl.bindVertexArray(this.vao); gl.drawElements(gl.TRIANGLES, this.plain ? this.few : this.n, gl.UNSIGNED_SHORT, this.plain ? this.n * 2 : 0); run(P.gear, view); lights(P.gear); gl.bindVertexArray(this.gearVao); if (gear > wall) gl.drawArrays(gl.TRIANGLES, wall, gear - wall);
    if (g) { gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.depthMask(false); run(P.floor, view); lights(P.floor); gl.uniform3f(this.u(P.floor, 'uMid'), mid[0]!, 0, mid[2]!); gl.uniform1f(this.u(P.floor, 'uDark'), o.light ? 0.3 : 0.5); gl.drawArrays(gl.TRIANGLES, gear, g); gl.depthMask(true); }
    return c;
  }
}
let ready: Promise<Solid | null> | undefined;
/** The 3D view, or nothing on devices that can't show it, where the flat drawing takes over. */
export const solid = () => (ready ??= fetch(bodyUrl).then(async (r) => { if (!r.ok) throw new Error('no body'); return new Solid(await r.arrayBuffer()); }).catch(() => null));
