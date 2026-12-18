// Ocean simulation extracted from apekshik/anywater 1cee9b08, web/vendor/sea.js. See ultra-water.txt.
// The sea round the rig: a simulated ocean (waves from a wind spectrum, worked out on the graphics card every frame)
// drawn on a mesh that follows the camera.
//
// The wave simulation and the way the surface is meshed and shaded are ported from Ultra Water by Humpalumps
// (https://github.com/Humpalumps/Ultra-Water, MIT licence, copyright (c) 2026 Humpalumps); the licence text is in
// web/public/licenses/ultra-water.txt. From it: the four-cascade FFT in one atlas (OceanSim), the camera-centred
// polar grid with band-limited displacement, slope-variance roughness, roughness-aware Fresnel, the GGX sun, foam
// from the folding of the surface and the crest glow. Left out, because the rig stands in deep open water and the
// camera never goes under: shore breakers, refraction and seabed, caustics, the underwater view, floating bodies,
// spray, and the planar reflection (the sea mirrors the sky panorama only). hash12 is Dave Hoskins' "Hash without
// Sine" (MIT, https://www.shadertoy.com/view/4djSRW).
//
//   const sea = createSea({ renderer, skyMap, skyGain, defines, tone, sunDir, sunCol, night, level, fog, q });
//   sea.mesh                       add to the scene
//   sea.update(dt, cameraPosition) once a frame, before the world is drawn
//   sea.dispose()
// Returns null where the graphics card cannot draw into floating-point textures.
//
// URL: ?wind=m/s (11)  ?winddir=deg  ?chop=0..1  ?seafoam=n  ?seasun=n  ?searough=n  ?seafog=n
import * as THREE from 'three';

const N = 256, LOG_N = 8;
// the last cascade is the fine ripple band: only its slopes are used. 12 / 2.1 is not a whole number, so tiles never line up
const LENGTHS = [600, 85, 12, 2.1];
const G = 9.81, SIGMA_RHO = 7.4e-5;      // surface tension over density: w^2 = g k + (sigma / rho) k^3
const LOOP = 300;                        // wave frequencies are whole multiples of 2 pi / LOOP, so the sea repeats exactly

const tri = new THREE.BufferGeometry();
tri.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3));
const flatCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
const PASS_VERT = `in vec3 position; out vec2 vUv; void main() { vUv = position.xy * 0.5 + 0.5; gl_Position = vec4( position.xy, 0.0, 1.0 ); }`;
const pass = (fragmentShader, uniforms = {}) => new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: PASS_VERT, fragmentShader, uniforms, depthTest: false, depthWrite: false });

const COMMON = `
precision highp float;
precision highp int;
#define N ${N}
#define PI 3.14159265359
#define G ${G.toFixed(2)}
#define ST ${SIGMA_RHO.toExponential()}
vec2 cmul( vec2 a, vec2 b ) { return vec2( a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x ); }
float omega( float k ) { return sqrt( G * k + ST * k * k * k ); }
`;

// the starting spectrum: JONSWAP wind sea plus a swell, each with its own spread of directions
const INIT_FRAG = COMMON + `
uniform vec4 uSpecA[2]; // scale, angle, spreadBlend, swell
uniform vec4 uSpecB[2]; // alpha, peakOmega, gamma, shortWavesFade
uniform vec4 uLength;
uniform vec4 uCut;
uniform float uCapFade;
uniform uint uSeed;
out vec4 outColor;
uvec2 pcg2d( uvec2 v ) {
  v = v * 1664525u + 1013904223u;
  v.x += v.y * 1664525u; v.y += v.x * 1664525u; v ^= v >> 16u;
  v.x += v.y * 1664525u; v.y += v.x * 1664525u; v ^= v >> 16u;
  return v;
}
vec2 gauss( ivec2 id, int c ) {
  uvec2 h = pcg2d( uvec2( id ) + uvec2( uint( c ) * 7919u, uint( c ) * 104729u ) + uSeed );
  float u1 = ( float( h.x ) + 1.0 ) / 4294967296.0, u2 = float( h.y ) / 4294967296.0;
  return sqrt( - 2.0 * log( u1 ) ) * vec2( cos( 2.0 * PI * u2 ), sin( 2.0 * PI * u2 ) );
}
float jonswap( float w, vec4 a, vec4 b ) {
  float wp = b.y, sigma = w <= wp ? 0.07 : 0.09;
  float r = exp( - ( w - wp ) * ( w - wp ) / ( 2.0 * sigma * sigma * wp * wp ) );
  float iw = 1.0 / w, q = wp * iw;
  return a.x * b.x * G * G * iw * iw * iw * iw * iw * exp( - 1.25 * q * q * q * q ) * pow( b.z, r );
}
float normalisation( float s ) {
  float s2 = s * s, s3 = s2 * s, s4 = s3 * s;
  if ( s < 5.0 ) return - 0.000564 * s4 + 0.00776 * s3 - 0.044 * s2 + 0.192 * s + 0.163;
  return - 4.80e-08 * s4 + 1.07e-05 * s3 - 9.53e-04 * s2 + 5.90e-02 * s + 3.93e-01;
}
float directional( float theta, float w, vec4 a, vec4 b ) {
  float x = w / b.y;
  float s = x > 1.0 ? 9.77 * pow( x, - 2.5 ) : 6.97 * pow( x, 5.0 );
  s += 16.0 * tanh( min( x, 20.0 ) ) * a.w * a.w;
  float t = theta - a.y;
  float cosine2s = normalisation( s ) * pow( abs( cos( 0.5 * t ) ), 2.0 * s );
  return mix( 2.0 / PI * cos( t ) * cos( t ), cosine2s, a.z );
}
vec2 h0( ivec2 id, int c ) {
  float L = uLength[ c ], dk = 2.0 * PI / L;
  vec2 k = vec2( id - N / 2 ) * dk;
  float kl = length( k );
  float lo = c == 0 ? 1e-4 : uCut[ c - 1 ], hi = c == 3 ? 1e4 : uCut[ c ];
  if ( kl < lo || kl > hi ) return vec2( 0.0 );
  float w = omega( kl ), dwdk = ( G + 3.0 * ST * kl * kl ) / ( 2.0 * w ), theta = atan( k.y, k.x ), S = 0.0;
  for ( int i = 0; i < 2; i ++ ) {
    if ( uSpecA[ i ].x <= 0.0 ) continue;
    float fade = c == 3 ? uCapFade : uSpecB[ i ].w;
    S += jonswap( w, uSpecA[ i ], uSpecB[ i ] ) * directional( theta, w, uSpecA[ i ], uSpecB[ i ] ) * exp( - fade * fade * kl * kl );
  }
  return gauss( id, c ) * sqrt( 2.0 * S * dwdk / kl * dk * dk );
}
void main() {
  ivec2 p = ivec2( gl_FragCoord.xy );
  int c = p.y / N;
  ivec2 id = ivec2( p.x, p.y - c * N );
  vec2 a = h0( id, c ), b = h0( ( N - id ) % N, c );
  outColor = vec4( a, b.x, - b.y );
}`;

// the spectrum at this moment, and from it everything the surface needs, packed two real fields to one complex one
const EVOLVE_FRAG = COMMON + `
uniform highp sampler2D uH0;
uniform vec4 uLength;
uniform float uTime;
layout( location = 0 ) out vec4 out0;
layout( location = 1 ) out vec4 out1;
vec2 pack2( vec2 a, vec2 b ) { return vec2( a.x - b.y, a.y + b.x ); }
void main() {
  ivec2 p = ivec2( gl_FragCoord.xy );
  int c = p.y / N;
  vec2 k = vec2( ivec2( p.x, p.y - c * N ) - N / 2 ) * ( 2.0 * PI / uLength[ c ] );
  float kl = length( k ), ik = kl > 1e-6 ? 1.0 / kl : 0.0;
  const float W0 = 2.0 * PI / ${LOOP.toFixed(1)};
  float ph = 2.0 * PI * fract( floor( omega( kl ) / W0 ) * ( uTime / ${LOOP.toFixed(1)} ) );
  vec2 e = vec2( cos( ph ), sin( ph ) );
  vec4 h0 = texelFetch( uH0, p, 0 );
  vec2 h = cmul( h0.xy, e ) + cmul( h0.zw, vec2( e.x, - e.y ) ), ih = vec2( - h.y, h.x );
  vec2 dx = ih * k.x * ik, dz = ih * k.y * ik;
  vec2 dxdx = - h * k.x * k.x * ik, dzdz = - h * k.y * k.y * ik, dxdz = - h * k.x * k.y * ik;
  vec2 dydx = ih * k.x, dydz = ih * k.y;
  out0 = vec4( pack2( dx, dz ), pack2( h, dxdz ) );
  out1 = vec4( pack2( dydx, dydz ), pack2( dxdx, dzdz ) );
}`;

// one stage of the inverse transform (Stockham radix-2)
const FFT_FRAG = COMMON + `
uniform highp sampler2D uIn0;
uniform highp sampler2D uIn1;
uniform int uSub;
uniform int uVertical;
layout( location = 0 ) out vec4 out0;
layout( location = 1 ) out vec4 out1;
void main() {
  ivec2 p = ivec2( gl_FragCoord.xy );
  int i = uVertical == 1 ? p.y % N : p.x;
  int hs = uSub >> 1;
  int e = ( i / uSub ) * hs + ( i & ( hs - 1 ) );
  ivec2 pe, po;
  if ( uVertical == 1 ) { int base = p.y - i; pe = ivec2( p.x, base + e ); po = ivec2( p.x, base + e + N / 2 ); }
  else { pe = ivec2( e, p.y ); po = ivec2( e + N / 2, p.y ); }
  float a = 2.0 * PI * float( i & ( uSub - 1 ) ) / float( uSub );
  vec2 tw = vec2( cos( a ), sin( a ) );
  vec4 e0 = texelFetch( uIn0, pe, 0 ), o0 = texelFetch( uIn0, po, 0 );
  vec4 e1 = texelFetch( uIn1, pe, 0 ), o1 = texelFetch( uIn1, po, 0 );
  out0 = vec4( e0.xy + cmul( tw, o0.xy ), e0.zw + cmul( tw, o0.zw ) );
  out1 = vec4( e1.xy + cmul( tw, o1.xy ), e1.zw + cmul( tw, o1.zw ) );
}`;

// per cascade: displacement (x, y, z) with how folded the surface is in w, and slopes with their squares, whose
// smaller copies (mips) then hold the mean slope and its spread: that spread is the roughness of far water
const ASSEMBLE_FRAG = COMMON + `
uniform highp sampler2D uIn0;
uniform highp sampler2D uIn1;
uniform sampler2D uPrev;
uniform int uCascade;
uniform float uLambda;
uniform float uDt;
uniform float uFoamRecovery;
layout( location = 0 ) out vec4 outDisp;
layout( location = 1 ) out vec4 outSlope;
void main() {
  ivec2 id = ivec2( gl_FragCoord.xy );
  ivec2 p = id + ivec2( 0, uCascade * N );
  float s = ( ( id.x + id.y ) & 1 ) == 0 ? 1.0 : - 1.0;
  vec4 a = texelFetch( uIn0, p, 0 ) * s;
  vec4 b = texelFetch( uIn1, p, 0 ) * s;
  float dxx = uLambda * b.z, dzz = uLambda * b.w, dxz = uLambda * a.w;
  float jac = ( 1.0 + dxx ) * ( 1.0 + dzz ) - dxz * dxz;
  vec2 slope = b.xy / max( vec2( 1.0 + dxx, 1.0 + dzz ), vec2( 0.2 ) );
  float prev = texelFetch( uPrev, id, 0 ).w;
  float turb = min( jac, prev + uDt * uFoamRecovery / max( jac, 0.5 ) );
  outDisp = vec4( uLambda * a.x, a.z, uLambda * a.y, turb );
  outSlope = vec4( slope, slope * slope );
}`;

function jonswap(windSpeed, fetchKm) {
  const fetch = fetchKm * 1000;
  return { alpha: 0.076 * Math.pow((G * fetch) / (windSpeed * windSpeed), -0.22), peakOmega: 22 * Math.pow((windSpeed * fetch) / (G * G), -0.33) };
}

export class OceanSim {
  constructor(renderer, params) {
    this.renderer = renderer; this.params = params; this.time = 0; this.dirty = true; this.parity = 0;
    const fft = { type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false, generateMipmaps: false };
    const H = N * LENGTHS.length;
    this.h0RT = new THREE.WebGLRenderTarget(N, H, fft);
    const half = { ...fft, type: THREE.HalfFloatType, count: 2 };
    this.ping = new THREE.WebGLRenderTarget(N, H, half);
    this.pong = new THREE.WebGLRenderTarget(N, H, half);
    const out = { type: THREE.HalfFloatType, minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter, wrapS: THREE.RepeatWrapping, wrapT: THREE.RepeatWrapping,
      generateMipmaps: true, anisotropy: Math.min(4, renderer.capabilities.getMaxAnisotropy()), depthBuffer: false, count: 2 };
    this.out = LENGTHS.map(() => [new THREE.WebGLRenderTarget(N, N, out), new THREE.WebGLRenderTarget(N, N, out)]);
    // the fold value starts at 1 (no foam)
    const prevTarget = renderer.getRenderTarget(), prevColor = renderer.getClearColor(new THREE.Color()), prevAlpha = renderer.getClearAlpha();
    renderer.setClearColor(0x000000, 1);
    for (const pair of this.out) for (const rt of pair) { renderer.setRenderTarget(rt); renderer.clear(true, false, false); }
    renderer.setClearColor(prevColor, prevAlpha); renderer.setRenderTarget(prevTarget);

    const lengths = new THREE.Vector4(...LENGTHS);
    this.initMat = pass(INIT_FRAG, { uSpecA: { value: [new THREE.Vector4(), new THREE.Vector4()] }, uSpecB: { value: [new THREE.Vector4(), new THREE.Vector4()] }, uLength: { value: lengths },
      uCut: { value: new THREE.Vector4(...LENGTHS.slice(1).map((L) => (2 * Math.PI / L) * 6), 0) }, uCapFade: { value: 0 }, uSeed: { value: 1337 } });
    this.evolveMat = pass(EVOLVE_FRAG, { uH0: { value: this.h0RT.texture }, uLength: { value: lengths }, uTime: { value: 0 } });
    this.fftMat = pass(FFT_FRAG, { uIn0: { value: null }, uIn1: { value: null }, uSub: { value: 2 }, uVertical: { value: 0 } });
    this.assembleMat = pass(ASSEMBLE_FRAG, { uIn0: { value: null }, uIn1: { value: null }, uPrev: { value: null }, uCascade: { value: 0 }, uLambda: { value: 1 }, uDt: { value: 0 }, uFoamRecovery: { value: 0.45 } });
    this.quad = new THREE.Mesh(tri, this.initMat); this.quad.frustumCulled = false;
    this.displacement = this.out.map((p) => p[0].textures[0]);
    this.slope = this.out.map((p) => p[0].textures[1]);
  }

  draw(mat, target) { this.quad.material = mat; this.renderer.setRenderTarget(target); this.renderer.render(this.quad, flatCam); }

  updateSpectrum() {
    const p = this.params, u = this.initMat.uniforms, rad = THREE.MathUtils.degToRad;
    const wind = jonswap(p.windSpeed, p.fetchKm), swell = jonswap(p.swellWindSpeed, p.swellFetchKm);
    u.uSpecA.value[0].set(p.waveScale, rad(p.windDirection), p.spreadBlend, p.windSwell);
    u.uSpecB.value[0].set(wind.alpha, wind.peakOmega, p.gamma, p.shortWavesFade);
    u.uSpecA.value[1].set(p.swellScale * p.waveScale, rad(p.swellDirection), 1, p.swellSwell);
    u.uSpecB.value[1].set(swell.alpha, swell.peakOmega, p.gamma, p.shortWavesFade);
    u.uCapFade.value = p.capillaryFade;
    this.draw(this.initMat, this.h0RT);
    this.dirty = false;
  }

  // 22 small draws: the spectrum now, 16 transform stages, and one per cascade to write what the surface reads
  update(dt) {
    const p = this.params, r = this.renderer, prevTarget = r.getRenderTarget();
    if (this.dirty) this.updateSpectrum();
    dt *= p.timeScale;
    this.time = (this.time + dt) % LOOP;
    this.evolveMat.uniforms.uTime.value = this.time;
    this.draw(this.evolveMat, this.ping);
    let src = this.ping, dst = this.pong;
    const fu = this.fftMat.uniforms;
    for (let dir = 0; dir < 2; dir++) {
      fu.uVertical.value = dir;
      for (let s = 1; s <= LOG_N; s++) {
        fu.uSub.value = 1 << s; fu.uIn0.value = src.textures[0]; fu.uIn1.value = src.textures[1];
        this.draw(this.fftMat, dst);
        [src, dst] = [dst, src];
      }
    }
    const au = this.assembleMat.uniforms;
    au.uIn0.value = src.textures[0]; au.uIn1.value = src.textures[1]; au.uLambda.value = p.choppiness; au.uDt.value = dt; au.uFoamRecovery.value = p.foamRecovery;
    const next = this.parity ^ 1;
    for (let c = 0; c < this.out.length; c++) {
      au.uCascade.value = c; au.uPrev.value = this.out[c][this.parity].textures[0];
      this.draw(this.assembleMat, this.out[c][next]);
      this.displacement[c] = this.out[c][next].textures[0];
      this.slope[c] = this.out[c][next].textures[1];
    }
    this.parity = next;
    r.setRenderTarget(prevTarget);
  }

  dispose() {
    for (const rt of [this.h0RT, this.ping, this.pong, ...this.out.flat()]) rt.dispose();
    for (const m of [this.initMat, this.evolveMat, this.fftMat, this.assembleMat]) m.dispose();
  }
}



