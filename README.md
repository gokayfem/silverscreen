# Silverscreen

[Watch the films](https://gokayfem.github.io/silverscreen/) · [Open the launch](https://gokayfem.github.io/silverscreen/#plume) · [Ride the night train](https://gokayfem.github.io/silverscreen/#viaduct)

![The Last Orbit](assets/cover.jpg)

Fifty 30-second films made with WebGL 2 and Three.js. Each film has four camera shots and its own generative stereo score. The opening film follows an orbital station into sunrise.

Choose a film in the index, then click the picture or press Space. Sound starts on a user gesture. Move the pointer to reveal the controls. On mobile, swipe to change films and tap to reveal the controls. Rotate to landscape for the full composition.

| Keys | Action |
| --- | --- |
| Space | Play or pause |
| I | Open the index |
| N / P | Next or previous film |
| M / F | Toggle sound or fullscreen |
| Left / right | Seek by one second |
| Comma / period | Step by one frame while paused |
| Home | Return to the opening shot |

Each film has a permalink. For example, [a storm at 17 seconds](https://gokayfem.github.io/silverscreen/?t=17#squall). Use the query parameter autoplay=1 for a muted start.

## Rendering

The browser loads the current landscape from [films](films). Each fragment shader receives the 30-second clock, shot number, shot progress and a slower continuous environmental clock. Cuts fall at 7, 14 and 21 seconds. The [engine](src/engine.js) integrates the scene with a floating-point optical pass, an optional spectral ocean simulation, and shared procedural terrain, tree and atmospheric data. Posters are still previews. Playback runs from shader code.

The player targets 24 fps and adapts the render resolution to the device. Use a browser with hardware acceleration, WebGL 2 and floating-point render targets. First compilation of a complex landscape can take several seconds. Some films contain flashes of lightning and other bright effects.

[The score](src/score.js) uses Web Audio. Cues share nine instrumental palettes, with separate pitch sequences and rhythms for each film. Seeking rebuilds the voices and room response at the selected time.

## Development

Run with Node.js, npm and Python 3.

~~~sh
npm ci
npm run dev
~~~

Open http://127.0.0.1:8097/. Edit the GLSL directly and refresh. After changes to the shared JavaScript, catalog or shared shader modules, run npm run build. The compiled entry points are checked in to serve from the root of the main branch on GitHub Pages. There are no runtime CDN dependencies.

Optional render checks use Python, Pillow, Playwright and installed Chrome. Start the local server, then run these in another terminal.

~~~sh
python -m pip install pillow playwright
python tools/smoke.py
python tools/review.py
~~~

The review script samples nine moments in each film and saves four-shot contact sheets under .review. To inspect one scene, append its identifier, for example karst.

## Credits

Rendering uses [Three.js](https://threejs.org/), ocean code from [AnyWater](https://github.com/apekshik/anywater) and [Ultra Water](https://github.com/Humpalumps/Ultra-Water), tree atlas work derived from [ProcThreeTree](https://github.com/SamG-Coder/ProcThreeTree), and Instrument Serif. See [third-party notices](licenses).

## License

The original code and documentation are available under the [MIT License](LICENSE). You may use, modify and distribute them commercially. Include the copyright and permission notice in copies or substantial portions of the software.

You can use the original shaders in paid apps. The [third-party components](#credits) retain their own licenses and notices, including [AnyWater](licenses/anywater.txt). The MIT grant covers the software and documentation. It does not grant separate rights to media assets.

## Citation

If you use this repository in your work, please cite it using the BibTeX below or the [citation metadata](CITATION.cff). Please also cite any third-party work you use.

Repository maintained by [Gökay Aydoğan](https://www.researchgate.net/profile/Goekay-Aydogan-2) at [fal.ai](https://fal.ai) ([ORCID](https://orcid.org/0000-0002-2343-9433) · [gokay@fal.ai](mailto:gokay@fal.ai)).

<details>
<summary>📚 <i>BibTeX</i></summary>

```bibtex
@misc{aydogan2026silverscreen,
  author       = {Gökay Aydoğan},
  title        = {{Silverscreen}},
  year         = {2026},
  howpublished = {\url{https://github.com/gokayfem/silverscreen}},
  note         = {GitHub repository, fal.ai},
  url          = {https://github.com/gokayfem/silverscreen}
}
```

</details>
