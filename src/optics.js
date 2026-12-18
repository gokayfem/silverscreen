import * as T from 'three'

// Integrate rays before applying the lens response. Keeping the sum in FP16
// prevents dark stone and distant windows from quantizing between samples.
export function makeCamera(renderer, u, scene, cam) {
  const plate = new T.WebGLRenderTarget(1, 1, {
    type: T.HalfFloatType,
    depthBuffer: false,
    generateMipmaps: true,
    minFilter: T.LinearMipmapLinearFilter,
  })
  const resolve = new T.Scene()
  const post = new T.RawShaderMaterial({
    glslVersion: T.GLSL3,
    depthTest: false,
    depthWrite: false,
    uniforms: {
      source: { value: plate.texture },
      iDebug: u.iDebug,
      size: u.iResolution,
    },
    vertexShader:
      'in vec3 position;out vec2 st;void main(){st=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}',
    fragmentShader: `precision highp float;
    uniform sampler2D source;uniform vec2 size;
    uniform int iDebug;in vec2 st;out vec4 finalColor;
    vec3 glow(float scale){
      vec2 dx=exp2(scale)*.48/size;
      return .25*(textureLod(source,st+dx,scale).rgb+textureLod(source,st-dx,scale).rgb+
       textureLod(source,st+vec2(dx.x,-dx.y),scale).rgb+textureLod(source,st+vec2(-dx.x,dx.y),scale).rgb);
    }
    void main(){
     vec3 raw=textureLod(source,st,0.).rgb;
     if(iDebug!=0){finalColor=vec4(sqrt(raw),1.);return;}
     float lod=max(1.,log2(size.y/260.));
     vec3 tight=glow(lod),wide=glow(lod+2.6);
     vec3 veil=glow(lod+4.2);
     vec3 v=raw*.951+.035*tight+.011*wide+.003*veil;
     v+=.105*max(tight-.37,0.)+.16*max(wide-.24,0.)+.062*max(veil-.24,0.);
     // Mild film shoulder and local contrast at the print stage.
     v=sqrt(max(v,vec3(0.)));
     v+=.044*(v-sqrt(tight));
     v=mix(v,v*v*(3.-2.*v),.123);
     finalColor=vec4(v,1.);
    }`,
  })
  const quad = new T.Mesh(new T.PlaneGeometry(2, 2), post)
  quad.frustumCulled = false
  resolve.add(quad)
  const halton = (n, base) => {
    let x = 0,
      d = 1
    while (n) {
      d /= base
      x += d * (n % base)
      n = Math.floor(n / base)
    }
    return x
  }
  // Use antithetic subpixel pairs so the optical center stays put on pause.
  const patterns = new Map([
    [
      2,
      [
        [-0.25, -0.25],
        [0.25, 0.25],
      ],
    ],
    [
      4,
      [
        [-0.125, -0.375],
        [0.375, -0.125],
        [-0.375, 0.125],
        [0.125, 0.375],
      ],
    ],
    [
      8,
      [
        [1, -3],
        [-1, 3],
        [5, 1],
        [-5, -1],
        [-3, -5],
        [3, 5],
        [7, -7],
        [-7, 7],
      ].map((p) => p.map((x) => x / 16)),
    ],
  ])
  function pattern(n) {
    if (patterns.has(n)) return patterns.get(n)
    const pts = []
    if (n % 2) pts.push([0, 0])
    for (let k = 0; k < Math.floor(n / 2); k++) {
      const x = (k + 0.5) / n,
        y = ((halton(k + 1, 2) + 0.125) % 1) - 0.5
      pts.push([x, y], [-x, -y])
    }
    patterns.set(n, pts)
    return pts
  }
  return (samples = 1, shutter = 0) => {
    const t = u.iTime.value
    plate.setSize(u.iResolution.value.x, u.iResolution.value.y)
    renderer.autoClear = false
    u.weight.value = 1 / samples
    for (let i = 0; i < samples; i++) {
      plate.texture.generateMipmaps = i === samples - 1
      renderer.setRenderTarget(plate)
      if (!i) renderer.clear()
      if (samples > 1) u.jitter.value.set(...pattern(samples)[i])
      else u.jitter.value.set(0, 0)
      u.iTime.value = t + shutter * ((i + 0.5) / samples - 0.5)
      renderer.render(scene, cam)
    }
    u.iTime.value = t
    renderer.setRenderTarget(null)
    renderer.render(resolve, cam)
  }
}
