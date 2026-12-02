# Cover recording

`cover.html` plays a short scene: a session in a fictional demo project (`recipe-box`) told "pick up where we left off", reading the context files and git state as `AGENTS.md` §2 says, then giving the briefing. `record.mjs` renders it with Playwright:

- `out/cover.png`: the final frame, 1600×1000 (16:10), used as `../cover.png` and the portfolio cover.
- `out/cover.webm`: the animation (about 12 s), for a video upload.

```bash
node media/cover/record.mjs
```

It needs Playwright (`PLAYWRIGHT_DIR`, default `~/code/card-web`) and the portfolio site's fonts: Bowlby One, Silkscreen and IBM Plex Mono (`FONT_DIR`, `OG_DIR`; defaults point into `~/code/enigmic-portfolio-site`). The fonts aren't committed here. `out/` is git-ignored.

To change the scene, edit the `steps` array in `cover.html`. `cover.html?final` shows the last frame without the animation.
