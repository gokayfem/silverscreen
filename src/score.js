// Each cue specifies tonic (MIDI), orchestration, bass degrees at cuts,
// theme degrees and the number of subdivisions in a seven-second phrase.
const cues = {
  frost: [38, 'snow', '0530', '42061', 8],
  grove: [36, 'wood', '0350', '02452', 9],
  ember: [33, 'dust', '0640', '42031', 6],
  tide: [35, 'deep', '0520', '10642', 6],
  relay: [37, 'rail', '0560', '04261', 14],
  dawn: [39, 'sky', '5340', '24574', 8],
  falls: [34, 'surf', '3020', '75420', 12],
  ice: [36, 'deep', '0650', '76401', 8],
  aurora: [33, 'sky', '5030', '14752', 9],
  array: [38, 'stars', '0620', '41574', 12],
  citadel: [35, 'sky', '0350', '04754', 6],
  caldera: [33, 'iron', '0150', '41032', 8],
  armada: [36, 'iron', '0530', '02476', 12],
  ocean: [37, 'stars', '3050', '24751', 9],
  drydock: [34, 'dust', '0620', '63041', 8],
  subsidence: [37, 'deep', '0160', '32104', 9],
  inversion: [35, 'rail', '0650', '74036', 12],
  furnace: [38, 'iron', '0310', '01046', 14],
  breach: [36, 'deep', '0640', '40176', 12],
  saltern: [39, 'surf', '0340', '14240', 8],
  quarry: [34, 'dust', '0360', '46210', 9],
  viaduct: [38, 'rail', '0530', '02421', 16],
  kilns: [35, 'iron', '0360', '20431', 9],
  polder: [37, 'wood', '5340', '50241', 6],
  cenote: [33, 'deep', '0350', '72431', 9],
  tidal: [38, 'surf', '5040', '54201', 6],
  mangrove: [35, 'wood', '5020', '31042', 8],
  fjordport: [34, 'snow', '0650', '64210', 12],
  paddy: [36, 'surf', '3020', '02475', 9],
  observatory: [34, 'stars', '0350', '14762', 8],
  towers: [33, 'iron', '0560', '47310', 12],
  boneyard: [36, 'dust', '0620', '03642', 6],
  eclipse: [35, 'stars', '0150', '70631', 6],
  harvest: [38, 'sky', '3500', '54724', 9],
  bamboo: [38, 'wood', '0250', '74202', 12],
  terracotta: [37, 'dust', '0310', '40132', 9],
  basilica: [36, 'snow', '0350', '14270', 6],
  tundra: [35, 'surf', '5300', '24742', 8],
  ash: [34, 'wood', '0620', '06124', 6],
  squall: [36, 'iron', '0610', '10643', 8],
  switchback: [33, 'rail', '0350', '42042', 12],
  nightfall: [34, 'stars', '5020', '24642', 14],
  plume: [35, 'sky', '0540', '01475', 12],
  karst: [37, 'wood', '0350', '24521', 9],
  granite: [33, 'snow', '0560', '04762', 9],
  orbit: [36, 'stars', '3040', '71452', 9],
  rift: [34, 'iron', '0160', '43104', 12],
  yard: [36, 'rail', '0620', '04216', 16],
  delta: [33, 'surf', '0350', '01452', 12],
  crossing: [37, 'snow', '5030', '72410', 6],
}
const minor = [0, 2, 3, 5, 7, 8, 10],
  major = [0, 2, 4, 5, 7, 9, 11]
const dorian = [0, 2, 3, 5, 7, 9, 10],
  phrygian = [0, 1, 3, 5, 7, 8, 10]
// Scale, air band, string brightness, hammer overtone, room return, pulse
const colours = {
  snow: [minor, 670, 0.28, 4.01, 0.45, 0],
  wood: [dorian, 2500, 0.19, 3.98, 0.24, 0.32],
  dust: [phrygian, 490, 0.41, 2.01, 0.29, 0.38],
  deep: [minor, 113, 0.15, 2.76, 0.52, 0],
  rail: [minor, 1250, 0.34, 3.02, 0.22, 0.83],
  sky: [major, 820, 0.49, 3.01, 0.4, 0.24],
  surf: [major, 1750, 0.21, 4.07, 0.34, 0],
  stars: [dorian, 290, 0.14, 5.38, 0.54, 0.27],
  iron: [phrygian, 170, 0.63, 2.71, 0.36, 0.72],
}
const cache = new WeakMap()
function instruments(c) {
  if (cache.has(c)) return cache.get(c)
  let state = 381
  const white = () =>
    (state = (Math.imul(1664525, state) + 1013904223) | 0) / 2147483648
  const air = c.createBuffer(1, c.sampleRate * 4, c.sampleRate)
  const samples = air.getChannelData(0)
  for (let i = 0; i < samples.length; i++) samples[i] = white()
  const room = c.createBuffer(2, Math.ceil(2.9 * c.sampleRate), c.sampleRate)
  for (let channel = 0; channel < 2; channel++) {
    const data = room.getChannelData(channel)
    let smooth = 0
    for (let i = Math.floor(c.sampleRate * 0.034); i < data.length; i++) {
      smooth = 0.74 * smooth + 0.26 * white()
      data[i] = smooth * (1 - i / data.length) ** 5
    }
  }
  const waves = {}
  for (const [key, [, , b]] of Object.entries(colours)) {
    const harmonics = new Float32Array([
      0,
      1,
      b,
      0.75 * b,
      0.4 * b,
      0.23 * b,
      0.25 * b,
      0.11 * b,
      0.08 * b,
      0.05 * b,
    ])
    waves[key] = c.createPeriodicWave(
      new Float32Array(harmonics.length),
      harmonics,
    )
  }
  const bank = { air, room, waves }
  cache.set(c, bank)
  return bank
}

export function score(context, destination, id, seconds = 0) {
  const c = context,
    offset = Math.max(0, seconds)
  if (offset >= 30) return () => {}
  const [root, key, bass, theme, count] = cues[id] || cues.frost
  const [scale, band, , overtone, wet, pulse] = colours[key]
  const { air, room, waves } = instruments(c)
  const nodes = [],
    sources = []
  function link(node, out) {
    nodes.push(node)
    node.connect(out)
    return node
  }
  const output = link(c.createGain(), destination)
  const mix = link(c.createGain(), output)
  const send = link(c.createGain(), output)
  send.gain.value = wet
  const hall = link(c.createConvolver(), send)
  hall.buffer = room
  mix.connect(hall)
  const now = c.currentTime
  // Interpolate automation at a seek, including the decay of earlier notes.
  function curve(param, t, points) {
    let previous = points[0]
    for (const point of points) {
      const start = t + point[0]
      if (start >= offset) {
        if (t + previous[0] < offset) {
          const part = (offset - t - previous[0]) / (point[0] - previous[0])
          param.setValueAtTime(
            previous[1] + part * (point[1] - previous[1]),
            now,
          )
        }
        if (point === points[0])
          param.setValueAtTime(point[1], now + start - offset)
        else param.linearRampToValueAtTime(point[1], now + start - offset)
      }
      previous = point
    }
  }
  curve(output.gain, 0, [
    [0, 0],
    [0.4, 1],
    [6, 0.82],
    [7, 1],
    [13, 0.88],
    [14, 1.1],
    [19, 1],
    [21, 1.15],
    [26, 0.94],
    [30, 0],
  ])
  // Separate gate avoids a discontinuity when a seek lands on a loud note.
  mix.gain.setValueAtTime(0, now)
  mix.gain.linearRampToValueAtTime(1, now + 0.035)
  const hz = (d) =>
    440 *
    2 ** ((root - 69 + 12 * Math.floor(d / 7) + scale[((d % 7) + 7) % 7]) / 12)
  function voice(
    t,
    len,
    frequency,
    level,
    attack,
    pan,
    drift = 0,
    style = 'bow',
    bend = 0,
  ) {
    if (t + len <= offset || t >= 30) return
    const stereo = link(c.createStereoPanner(), mix)
    curve(stereo.pan, t, [
      [0, pan],
      [len, pan + drift],
    ])
    const env = link(c.createGain(), stereo)
    const held = style === 'bow' || style === 'air'
    curve(env.gain, t, [
      [0, 0],
      [attack, level],
      [attack + (len - attack) * 0.28, level * (held ? 0.82 : 0.27)],
      [attack + (len - attack) * 0.64, level * (held ? 0.68 : 0.053)],
      [len, 0],
    ])
    let src
    if (style === 'air') {
      const filter = link(c.createBiquadFilter(), env)
      filter.type = 'bandpass'
      filter.Q.value = 0.73
      curve(filter.frequency, t, [
        [0, frequency * 0.65],
        [attack, frequency],
        [len, frequency * 0.52],
      ])
      src = link(c.createBufferSource(), filter)
      src.buffer = air
      src.loop = true
      src.playbackRate.value = 1 + pan * 0.23
      src.start(
        now + Math.max(0, t - offset),
        (0.3 +
          Math.abs(pan) * 3 +
          Math.max(0, offset - t) * src.playbackRate.value) %
          4,
      )
    } else {
      src = link(c.createOscillator(), env)
      if (style === 'bow' || style === 'felt') src.setPeriodicWave(waves[key])
      curve(src.frequency, t, [
        [0, frequency * (1 + bend)],
        [attack + 0.08, frequency],
        [len, frequency * (held ? 0.997 : 1)],
      ])
      src.start(now + Math.max(0, t - offset))
    }
    src.stop(now + Math.min(30, t + len) - offset)
    sources.push(src)
  }
  for (let shot = 0; shot < 4; shot++) {
    const t = 7 * shot,
      d = +bass[shot],
      swell = [0.74, 0.89, 1.08, 0.91][shot]
    const low = d > 3 ? d - 7 : d
    const side = shot % 2 ? 1 : -1
    voice(t, 8.9, hz(low), 0.111 * swell, 0.85, 0, 0, 'bow', -0.009)
    // Open fifths and inverted thirds, with independently bowed desks.
    for (const [part, degree] of [
      low + 4,
      d + 7,
      d + 9 > 13 ? d + 2 : d + 9,
      low + 11,
    ].entries()) {
      for (const sign of [-1, 1]) {
        const p = sign * (0.24 + 0.13 * part)
        voice(
          t + 0.09 * part,
          8.2,
          hz(degree) * (1 + 0.003 * sign),
          0.032 * swell,
          1.25 + 0.45 * part,
          p,
          -p * 0.56,
          'bow',
          0.006 * sign,
        )
      }
    }
    voice(t, 8.8, band, 0.088, 2.8, side * 0.76, -side * 1.41, 'air')
    voice(t, 8.7, 155, 0.21, 3.4, -side * 0.5, side * 0.73, 'air')
    if (shot) {
      voice(
        t - 1.6,
        3.85,
        band * 1.8,
        0.12,
        1.49,
        -side * 0.84,
        side * 1.68,
        'air',
      )
      voice(t, 3.6, hz(low) / 2, 0.145 * swell, 0.066, 0, 0, 'sine', 0.82)
    }
    for (let step = 0; step < count; step++) {
      const at = t + (step * 7) / count
      if (shot === 3 && step > count * 0.58) break
      if (pulse && (shot || step % 3 === 0)) {
        const accent = step % 3 === 0 ? 1 : 0.53
        voice(
          at,
          0.75,
          hz(low + (step % 3 === 1 ? 4 : 0)),
          0.098 * pulse * accent,
          0.024,
          side * 0.16,
          0,
          'felt',
          0.085,
        )
        if (key === 'rail' || key === 'iron')
          voice(
            at + 0.024,
            0.24,
            step % 2 ? 1220 : 535,
            0.122 * pulse * accent,
            0.009,
            side * 0.38,
            0,
            'air',
          )
      }
    }
    const rhythm = count % 3 === 0 ? [0, 2, 3, 5, 7] : [0, 3, 4, 6, 7]
    for (let i = 0; i < [3, 4, 5, 3][shot]; i++) {
      const at =
        t +
        0.25 +
        (rhythm[i] * 7) / (count % 3 === 0 ? 9 : 8) +
        0.04 * Math.sin(i + root)
      const degree =
        shot === 3 && i === 2
          ? 14
          : d + 14 + Number(theme[shot === 1 ? 4 - i : i])
      const f = hz(degree > 21 ? degree - 7 : degree)
      const p = side * (0.56 - i * 0.23)
      const a = 0.071 * swell * (i % 2 ? 0.68 : 1)
      voice(at, 4.8, f, a, 0.025, p, -p * 0.7, 'felt', 0.004)
      voice(at + 0.009, 3.5, f * 1.002, a * 0.45, 0.036, -p, 0, 'sine')
      voice(at, 1.1, f * overtone, a * 0.24, 0.009, p, 0, 'sine')
      voice(at, 0.105, 1100, a * 0.46, 0.006, p, 0, 'air')
    }
  }
  return () => {
    for (const source of sources) source.stop()
    for (const node of nodes) node.disconnect()
    sources.length = nodes.length = 0
  }
}
