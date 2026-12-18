import { build } from 'esbuild'
await build({
  entryPoints: ['src/app.js', 'src/engine.js'],
  bundle: true,
  splitting: true,
  format: 'esm',
  outdir: 'build',
  chunkNames: 'common',
  minify: true,
  loader: { '.glsl': 'text' },
  legalComments: 'inline',
})
