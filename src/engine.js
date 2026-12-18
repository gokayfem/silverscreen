import * as T from 'three'
import { OceanSim } from './sea.js'
import { waterSource } from './water.js'
import { makeCamera } from './optics.js'
import material from './material.glsl'
import atmosphere from './aerosol.glsl'

const nova =
  'squall switchback nightfall plume karst granite orbit rift yard delta crossing'.split(
    ' ',
  )
const header = `precision highp float;
precision highp int;
uniform vec2 iResolution, jitter;
uniform float weight, iTime, filmTime, shotProgress, iSeed;
uniform int shotIndex, iDebug;
out vec4 vesperColor;
`
const lens = `
void main(){
 float s=shotProgress;
 float focal=shotIndex==0?1.+.06*s:shotIndex==1?1.22-.047*s:shotIndex==2?1.39+.085*s:1.087-.087*s;
 vec2 uv=(gl_FragCoord.xy+jitter)/iResolution.xy-.5;
 vec2 fc=(uv/focal+.5)*iResolution.xy;
 mainImage(vesperColor,fc);
 vec3 rgb=clamp(vesperColor.rgb,0.,1.);
 vesperColor=vec4(rgb*rgb*weight,1.);
}`
export async function engine(canvas) {
  const renderer = new T.WebGLRenderer({
    canvas,
    preserveDrawingBuffer: true,
    antialias: false,
    powerPreference: 'high-performance',
  })
  if (
    !renderer.extensions.has('EXT_color_buffer_float') ||
    !renderer.extensions.has('OES_texture_float_linear')
  )
    throw Error('Floating point textures are unavailable.')
  const scene = new T.Scene(),
    cam = new T.Camera(),
    mesh = new T.Mesh(new T.PlaneGeometry(2, 2))
  scene.add(mesh)
  mesh.frustumCulled = false
  const u = {
    iResolution: { value: new T.Vector2() },
    jitter: { value: new T.Vector2() },
  }
  for (const key of [
    'iTime',
    'filmTime',
    'shotProgress',
    'shotIndex',
    'iSeed',
    'iDebug',
    'divider',
    'weight',
    'hazeGain',
    'disp0',
    'disp1',
    'disp2',
    'slope0',
    'slope1',
    'slope2',
    'slope3',
  ])
    u[key] = { value: key === 'hazeGain' ? 1 : 0 }
  const camera = makeCamera(renderer, u, scene, cam)
  const loader = new T.TextureLoader(),
    cache = {}
  async function map(name) {
    if (cache[name]) return cache[name]
    return (cache[name] = (async () => {
      if (name === 'airVolume') {
        const data = await fetch('assets/mist.bin').then((r) => r.arrayBuffer())
        const a = new T.Data3DTexture(new Uint8Array(data), 64, 64, 64)
        a.format = T.RedFormat
        a.minFilter = a.magFilter = T.LinearFilter
        a.wrapS = a.wrapT = a.wrapR = T.RepeatWrapping
        a.needsUpdate = true
        u[name] = { value: a }
      } else {
        const a = await loader.loadAsync('assets/' + name + '.png')
        if (name === 'geology') a.wrapS = a.wrapT = T.RepeatWrapping
        else a.premultiplyAlpha = true
        u[name] = { value: a }
      }
    })())
  }
  let sim,
    wind,
    current,
    seq = 0
  renderer.debug.onShaderError = (gl, p, v, f) => {
    throw Error(gl.getShaderInfoLog(f) || gl.getProgramInfoLog(p))
  }
  async function load(film) {
    const ticket = ++seq
    const res = await fetch('films/' + film.id + '.glsl')
    if (!res.ok) throw Error(film.id + ' unavailable')
    let source = await res.text()
    if (nova.includes(film.id))
      source = material + '\n' + atmosphere + '\n' + source
    const dependencies = []
    if (source.includes('airVolume')) dependencies.push(map('airVolume'))
    if (source.includes('sampler2D geology')) dependencies.push(map('geology'))
    for (const key of ['deciduous', 'evergreen'])
      if (
        source.includes('stand(' + key) ||
        source.includes('textureLod(' + key) ||
        source.includes('texture(' + key)
      )
        dependencies.push(map(key))
    await Promise.all(dependencies)
    if (seq !== ticket) return
    const speed = { ocean: 4.7, tide: 3.4 }[film.id] || 5.5
    if (film.water && wind !== speed) {
      if (sim) sim.dispose()
      wind = speed
      sim = new OceanSim(renderer, {
        windSpeed: wind,
        windDirection: 31,
        fetchKm: 36,
        spreadBlend: 0.83,
        windSwell: 0.22,
        gamma: 3.3,
        shortWavesFade: 0.047,
        capillaryFade: 0.096,
        waveScale: 0.87,
        swellScale: 0.36,
        swellWindSpeed: 5.4,
        swellDirection: -23,
        swellFetchKm: 58,
        swellSwell: 1,
        choppiness: 0.75,
        foamRecovery: 0.7,
        timeScale: 1,
      })
      sim.initMat.uniforms.uSeed.value = 1337
      sim.dirty = true
    }
    const previous = mesh.material
    mesh.material = new T.RawShaderMaterial({
      glslVersion: T.GLSL3,
      transparent: true,
      depthTest: false,
      depthWrite: false,
      blending: T.AdditiveBlending,
      uniforms: u,
      vertexShader:
        'in vec3 position;void main(){gl_Position=vec4(position.xy,0.,1.);}',
      fragmentShader:
        header + (film.water ? waterSource : '') + '\n' + source + '\n' + lens,
    })
    previous.dispose()
    current = film
    await renderer.compileAsync(scene, cam)
  }
  function draw(time, width, height, samples = 1) {
    if (!current) return
    if (u.iResolution.value.x !== width || u.iResolution.value.y !== height) {
      renderer.setSize(width, height, false)
      u.iResolution.value.set(width, height)
    }
    const shot = Math.min(3, Math.floor(time / 7))
    u.filmTime.value = time
    u.iTime.value = time * 0.4
    u.shotIndex.value = shot
    u.shotProgress.value = (time - shot * 7) / (shot === 3 ? 9 : 7)
    if (current.water) {
      sim.time = 43 + u.iTime.value
      sim.update(0)
      sim.displacement.slice(0, 3).forEach((t, i) => (u['disp' + i].value = t))
      sim.slope.forEach((t, i) => (u['slope' + i].value = t))
    }
    camera(samples, samples > 1 ? 0.008 : 0)
  }
  return { load, draw }
}
