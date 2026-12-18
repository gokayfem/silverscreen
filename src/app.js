import films from './films.json'
import { engine } from './engine.js'
import { score } from './score.js'

const $ = (id) => document.getElementById(id)
const ui = document.querySelector('main'),
  canvas = document.querySelector('canvas'),
  dialog = document.querySelector('dialog')
const message = document.querySelector('output'),
  seek = $('seek'),
  poster = $('poster')
const program =
  'array towers citadel tide caldera ocean breach basilica karst nightfall switchback plume orbit viaduct squall ash rift granite bamboo eclipse tidal yard ice aurora terracotta crossing kilns dawn mangrove relay delta armada observatory saltern ember falls boneyard grove paddy'.split(
    ' ',
  )
const order = [
  ...new Set([
    ...program.filter((id) => films.some((f) => f.id === id)),
    ...films.map((f) => f.id),
  ]),
].map((id) => films.find((f) => f.id === id))
let current = 0,
  generation = 0,
  time = 0,
  ready = false,
  running = false,
  pendingPlay = false
let ctx,
  bus,
  stopScore,
  origin = 0,
  useAudio = false,
  hideTimer,
  previousFrame = -1,
  changed = 0
let muted = false,
  cap = 1280,
  resizeTimer,
  resumeSeek = false
const pad = (i) => String(i).padStart(2, '0')
const clock = () => (useAudio ? ctx.currentTime : performance.now() / 1000)
const render = engine(canvas)
render.catch(() => {})
function updateSound() {
  $('sound').classList.toggle('muted', muted)
  $('sound').setAttribute('aria-label', muted ? 'Unmute' : 'Mute')
  if (bus) bus.gain.setTargetAtTime(muted ? 0 : 0.82, ctx.currentTime, 0.015)
}
function audio() {
  try {
    if (!ctx) {
      ctx = new AudioContext()
      bus = ctx.createGain()
      bus.gain.value = muted ? 0 : 0.82
      bus.connect(ctx.destination)
    }
    if (ctx.state !== 'running')
      ctx
        .resume()
        .then(() => {
          if (running && !useAudio) sync()
        })
        .catch(() => {})
  } catch {
    muted = true
    updateSound()
  }
}
function sync() {
  stopScore?.()
  stopScore = null
  useAudio = !!ctx && ctx.state === 'running'
  if (useAudio) {
    try {
      stopScore = score(ctx, bus, order[current].id, time)
    } catch (e) {
      console.warn(e)
    }
  }
  origin = clock() - time
}
function controls() {
  const on = running || pendingPlay
  $('play').innerHTML =
    '<svg viewBox="0 0 24 24"><path fill="currentColor" stroke="none" d="' +
    (on ? 'M5 3h5v18H5zM15 3h5v18h-5z' : 'M5 2v20l17-10Z') +
    '"/></svg>'
  $('play').setAttribute('aria-label', on ? 'Pause' : 'Play')
  $('play').title = on ? 'Pause (Space)' : 'Play (Space)'
}
function wake() {
  ui.classList.remove('away')
  clearTimeout(hideTimer)
  if (running) hideTimer = setTimeout(() => ui.classList.add('away'), 1800)
}
function meter() {
  seek.value = time
  seek.style.setProperty('--p', (time / 30) * 100 + '%')
  $('elapsed').textContent = '00:' + pad(Math.floor(time))
  $('curtain').style.opacity = running
    ? Math.max(0, Math.min(1, (time - 29.45) / 0.55))
    : 0
}
let renderer
function paint(hq = false) {
  if (!ready) return
  // Keep the wide composition intact on a portrait display by cropping the centre.
  const aspect = Math.max(1.48, innerWidth / innerHeight)
  const maxWidth = hq ? 2120 : cap
  const w = Math.ceil(
    Math.min(
      maxWidth,
      Math.max(innerWidth, innerHeight * aspect) * devicePixelRatio,
    ),
  )
  const h = Math.round(w / aspect)
  renderer.draw(Math.min(time, 29.999), w, h, hq ? 4 : 1)
  meter()
}
function stop() {
  running = pendingPlay = false
  stopScore?.()
  stopScore = null
  controls()
  wake()
  meter()
}
function fail(e) {
  stop()
  ready = false
  message.textContent =
    'Playback unavailable. Use a WebGL 2 browser with hardware acceleration.'
  console.error(e)
}
let raf = 0,
  last = 0,
  average = 42
function tick(now) {
  if (!running) return
  time = Math.min(30, Math.max(0, clock() - origin))
  const frame = Math.floor(time * 24)
  if (frame !== previousFrame) {
    if (last && now > last) {
      average = 0.84 * average + 0.16 * Math.min(180, now - last)
      if (now - changed > 1300) {
        const next =
          average > 64
            ? Math.max(640, cap - 240)
            : average < 48
              ? Math.min(1920, cap + 128)
              : cap
        if (next !== cap) {
          cap = next
          changed = now
        }
      }
    }
    last = now
    previousFrame = frame
    try {
      paint()
    } catch (e) {
      fail(e)
      return
    }
  }
  if (time >= 30) {
    stop()
    paint(true)
    return
  }
  raf = requestAnimationFrame(tick)
}
function start() {
  if (!ready) {
    if (!message.textContent.startsWith('Playback')) pendingPlay = true
    controls()
    return
  }
  if (time >= 29.99) time = 0
  running = true
  pendingPlay = false
  previousFrame = -1
  last = 0
  sync()
  controls()
  wake()
  cancelAnimationFrame(raf)
  raf = requestAnimationFrame(tick)
}
function toggle() {
  if (running || pendingPlay) {
    stop()
    paint(true)
  } else {
    audio()
    start()
  }
}
function position(value, hq = false) {
  time = Math.max(0, Math.min(30, value))
  if (running) sync()
  meter()
  paint(hq)
}
async function choose(index, at = 0, play = false) {
  const ticket = ++generation
  stop()
  ready = false
  current = (index + order.length) % order.length
  const item = order[current]
  time = at
  pendingPlay = play
  controls()
  meter()
  cap = matchMedia('(pointer:coarse)').matches ? 896 : 1440
  ui.classList.remove('ready')
  poster.src = 'posters/' + item.id + '.webp'
  $('number').textContent = pad(current + 1)
  const parts = item.title.split(' '),
    end = document.createElement('em')
  end.textContent = parts.pop()
  document
    .querySelector('h1')
    .replaceChildren(parts.join(' ') + (parts.length ? ' ' : ''), end)
  $('prev').title = 'Previous · ' + order[(current + 49) % 50].title
  $('next').title = 'Next · ' + order[(current + 1) % 50].title
  document.title = item.title + ' — Silverscreen'
  for (const [i, el] of [...$('grid').children].entries())
    el.setAttribute('aria-current', String(i === current))
  message.textContent = ''
  const slow = setTimeout(() => {
    if (ticket === generation && !ready) message.textContent = 'Preparing film…'
  }, 1600)
  try {
    renderer = await render
    if (ticket !== generation) return
    await renderer.load(item)
    if (ticket !== generation) return
    ready = true
    paint(!pendingPlay)
    ui.classList.add('ready')
    message.textContent = ''
    if (pendingPlay) start()
  } catch (e) {
    if (ticket === generation) fail(e)
  } finally {
    clearTimeout(slow)
  }
}
function move(index, keep = running || pendingPlay) {
  const id = order[(index + order.length) % order.length].id
  const url = new URL(location.href)
  url.search = ''
  url.hash = id
  history.pushState(null, '', url)
  choose(index, 0, keep)
}
function route() {
  const params = new URLSearchParams(location.search)
  const id = location.hash.slice(1) || params.get('film')
  const auto = params.get('autoplay') === '1'
  if (auto) {
    muted = true
    updateSound()
  }
  choose(
    Math.max(
      0,
      order.findIndex((item) => item.id === id),
    ),
    Math.max(0, Math.min(30, +params.get('t') || 0)),
    auto,
  )
}
for (const [i, item] of order.entries()) {
  const button = document.createElement('button')
  button.innerHTML =
    '<img loading="lazy" alt="" src="posters/' +
    item.id +
    '.webp"><span>' +
    pad(i + 1) +
    '</span><b>' +
    item.title +
    '</b>'
  button.onclick = () => {
    dialog.close()
    move(i, false)
  }
  $('grid').append(button)
}
$('browse').onclick = () => {
  stop()
  dialog.showModal()
  $('grid').children[current].scrollIntoView({ block: 'center' })
}
$('close').onclick = () => dialog.close()
$('play').onclick = toggle
$('next').onclick = () => move(current + 1)
$('prev').onclick = () => move(current - 1)
$('sound').onclick = () => {
  audio()
  muted = !muted
  updateSound()
  if (!muted && running && !useAudio && ctx?.state === 'running') sync()
}
$('full').onclick = async () => {
  try {
    if (document.fullscreenElement) await document.exitFullscreen()
    else await document.documentElement.requestFullscreen()
  } catch {
    message.textContent = 'Fullscreen unavailable'
    setTimeout(() => (message.textContent = ''), 1800)
  }
}
if (!document.fullscreenEnabled) $('full').hidden = true
seek.onpointerdown = () => {
  resumeSeek = running
  stop()
}
seek.oninput = () => position(Number(seek.value))
function release() {
  if (resumeSeek) {
    resumeSeek = false
    start()
  } else if (!running) paint(true)
}
seek.onchange = release
seek.onpointerup = release
seek.onpointercancel = release
ui.onclick = (e) => {
  if (e.target === ui) {
    if (ui.classList.contains('away') && matchMedia('(pointer:coarse)').matches)
      wake()
    else toggle()
  }
}
ui.onpointermove = wake
ui.addEventListener('focusin', wake)
let touch
ui.addEventListener(
  'touchstart',
  (e) => {
    touch = e.target === ui ? e.touches[0].clientX : null
  },
  { passive: true },
)
ui.addEventListener(
  'touchend',
  (e) => {
    if (touch != null && Math.abs(e.changedTouches[0].clientX - touch) > 64)
      move(current + Math.sign(touch - e.changedTouches[0].clientX))
    touch = null
  },
  { passive: true },
)
addEventListener('popstate', route)
addEventListener('resize', () => {
  clearTimeout(resizeTimer)
  resizeTimer = setTimeout(() => paint(!running), 130)
})
document.addEventListener('visibilitychange', () => {
  if (document.hidden && (running || pendingPlay)) stop()
})
addEventListener('keydown', (e) => {
  if (dialog.open || e.ctrlKey || e.altKey || e.metaKey) return
  const key = e.key.toLowerCase()
  if (e.target === seek && key.startsWith('arrow')) {
    e.preventDefault()
    position(time + (key === 'arrowleft' ? -1 : 1), !running)
    return
  }
  const action = {
    ' ': toggle,
    f: () => $('full').click(),
    m: () => $('sound').click(),
    i: () => $('browse').click(),
    home: () => position(0, true),
    arrowleft: () => position(time - 1, !running),
    arrowright: () => position(time + 1, !running),
    n: () => move(current + 1),
    p: () => move(current - 1),
    ',': () => {
      stop()
      position(time - 1 / 24, true)
    },
    '.': () => {
      stop()
      position(time + 1 / 24, true)
    },
  }[key]
  if (action) {
    e.preventDefault()
    action()
    wake()
  }
})
route()
