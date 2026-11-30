# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A single parametric OpenSCAD model (`src/eurorack_clip.scad`) for Eurorack patch-cable clips: a two-screw **bridge** and a one-screw **hook**. They're printed FDM in PETG on a Bambu Lab X2D.

Layout (the same as `~/GitHub/eurorack-blank`): `src/` holds the model. `web/` holds the configurator (`web/index.html`), with `web/eurorack_clip.scad` as a symlink into `src/`. `dist/stl/` holds the shipped clips generated from the model; never edit them by hand. `tools/` has the script that checks `dist/`. `media/social/` has the social card's render pipeline and image. `.github/` is GitHub config only. Run every command below from the repo root.

## Commands

Use the `openscad@snapshot` Homebrew cask, at the version pinned as `OPENSCAD_VERSION` in `.github/workflows/check.yml`. The 2021.01 stable release (`brew install openscad`) has no Manifold backend.

```sh
# Validate / render one clip (assertions fail loudly on impossible combinations)
openscad -D hp=8 -o /tmp/check.stl src/eurorack_clip.scad
openscad -D 'clip="hook"' -o /tmp/check.stl src/eurorack_clip.scad

# Regenerate the shipped STLs after any model change
# (keep this list in sync with CLIPS in check.yml and the README table)
for hp in 8 10 12 16; do openscad --backend=manifold -D hp=$hp -o dist/stl/eurorack_clip_bridge_${hp}hp.stl src/eurorack_clip.scad; done
openscad --backend=manifold -D 'clip="hook"' -o dist/stl/eurorack_clip_hook_8hp.stl src/eurorack_clip.scad

# Cut a release after the geometry changes (v* tags are immutable, so pick a new version)
gh release create vX.Y.Z dist/stl/eurorack_clip_*.stl --title vX.Y.Z --notes "..."
```

CI (`.github/workflows/check.yml`) re-renders every shipped clip with a pinned OpenSCAD AppImage and compares geometry against `dist/stl/` with `tools/compare_stl.py`, so a push with stale STLs goes red. It also checks that a 7 HP bridge is still rejected. When you upgrade OpenSCAD locally, bump `OPENSCAD_VERSION` and `OPENSCAD_SHA256` there to match (snapshots are at files.openscad.org/snapshots). If the shipped clips change, update `CLIPS` there and the README table too.

Repo settings: `main` is protected by a ruleset (no deletion, no force-push, linear history; direct pushes are fine), only squash merges are allowed, and `v*` tags are immutable. Releases are tagged `vX.Y.Z` with the shipped STLs attached; cut a new one when the geometry changes. The GitHub social preview card is rendered from the real model by `media/social/render.sh` (scene and tuned camera/lights in `scene.html`); re-run it when the clips' look changes, then upload `social-preview.png` by hand in Settings, since GitHub has no API for it. The repo's setup (settings, rulesets, labels, `.github/` layout) mirrors `marcja/eurorack-blank`; keep them in step.

After geometry changes, render previews of the bridge (8 HP and 16 HP), the hook, and each `mount_style`, and look at them before delivering. The part is built on its side, so the `/openscad` skill's `multi-preview.sh` names don't match what you see. Render these directly:

```sh
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,0,0,0,0   -o profile.png src/eurorack_clip.scad  # bent profile (as on the bed)
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,235,0,25,0 -o seats.png   src/eurorack_clip.scad  # tops of the feet: outer seats
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,55,0,25,0  -o under.png   src/eurorack_clip.scad  # undersides: the reversed centre seat
```

To check that a change didn't move a shape it shouldn't (e.g. the 8 HP bridge), render the old and new STLs, `import()` both into one `.scad`, render `difference(){a();b();} difference(){b();a();}`, and check the result's volume is near zero.

## Checking the configurator

Serve `web/` (`python3 -m http.server 8000 --bind 127.0.0.1 -d web`) and screenshot it with headless Chrome. Settings go in the hash, e.g. `#clip=hook&hp=10`:

```sh
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --window-size=1400,2000 \
  --virtual-time-budget=6000 --screenshot=out.png "http://127.0.0.1:8000/#hp=16"
```

- Add `--blink-settings=preferredColorScheme=1` for light mode; the default headless run renders dark.
- The 3D tab only loads when it's clicked. To screenshot it, use a throwaway same-origin wrapper page that iframes `index.html` and clicks `#tab-3d` (and a `[data-pose]` button). Add `--use-angle=swiftshader --enable-unsafe-swiftshader` for WebGL. Put the wrapper outside the repo or delete it afterwards.
- A first run with an empty browser cache can screenshot before the jsDelivr modules arrive, so retake it before assuming the 3D view is broken.
- The in-page "Build and download STL" (openscad-wasm) has never been exercised. Only the equivalent command line has been verified.

## Design constraints that aren't obvious from the code

- **Provenance:** the geometry is a port of `~/GitHub/ADDAC004` (a three.js reconstruction of ADDAC0040/0041 from photos). The 8 HP bridge still matches its approved, first-print-confirmed export to about 0.2 mm³ of symmetric difference. The 10/12 HP bridges (now with `wing_growth`) and the hook (now sized in HP, so its crown is 2.64 mm longer at 8 HP) deliberately differ from what was printed. Don't change the defaults without a reason. Don't use ADDAC's name or branding beyond the attribution already in the README and page.
- **Scale anchor:** `hp` is in Doepfer HP (5.08 mm), 6–16 (the owner's practical maximum is 16). For the bridge it's the outer-hole spacing; the holes sit `foot/2` from each end, so total length is `span + foot`. For the hook it's screw to tip end, so length is `foot/2 + span` and `hook_crown` is derived; there's no crown parameter.
- **Two ways to mount the bridge:** on its ends (two screws, cables under the crown) or reversed on its centre (crown down on one screw, cables under the raised feet, the "wings"). Above `BASE_HP` (8) the extra length is split: `wing_growth` of it into the two feet and the rest into the crown, so reversed bridges get longer wings as they widen. `foot` is the foot length at 8 HP. The minimum HP is found by searching `crown_at(h)` against `crown_min`.
- **Bends are true sheet-metal bends.** `path()` replaces each corner of the centreline with an arc of radius `bend_radius + t/2`, and `strip_2d()` offsets it by ±t/2. That gives an inside radius of `bend_radius` and an outside of `bend_radius + t`. The tangent length is capped at `FILLET_CAP` (0.38) of each segment, as in ADDAC004, and an assert catches an inside radius ≤ 0.
- **Thin at the screw, thick at the bends.** The rail screw passes through the clip *and* the module panel. `land_thickness` (1.5) is all that sits under the washer, and the 2.8 body stays everywhere else. The screw-reach echo (`screw_reach − land − panel − recess`) is why. Knurlies measured 7 mm below the washer, with a 5 mm head and washer, so the seat is 5.6.
- **The centre seat opens the other way.** Outer seats are cut from above, so the feet keep a flat underside. The bridge's centre seat is cut from the crown underside, so the bridge can be mounted reversed with the crown top flat on the panel. `seat_cutter()` handles this with `scale([1, -1, 1])` about the seat floor.
- **Saddle ends:** a saddle shoulder that would leave less than `SADDLE_MIN_LIP` at the end of a strip is dropped, and the land runs out through the end. ADDAC004 left a 0.2 mm sliver there.
- **Orientation:** built on its side. The profile is in XY with the feet underside at y = 0, the strip width is z = 0..`width`, and the screw axes run along Y. Perimeters run round the bends, and only the hole and seat roofs bridge. Don't reorient it to lie flat.
- **Asserts, not silent fixes:** ADDAC004 silently bumped HP, foot and width to satisfy constraints. Here they're asserts with messages that say the minimum. Keep it that way, and mirror any new one in the configurator's `geometry().errors`.
- **PETG:** the README's print table is the retained first-print baseline (X2D, PETG Basic, SuperTack, 0.12 mm, six walls). Only the 2.8 mm recessed design has been printed. The 3.6 mm body, saddle and flat styles are untested.
- **The configurator (`web/index.html`) mirrors the model.** Its `PARAMS` list and `geometry()` copy the parameters, defaults, path, bends, wing growth, sites, saddle opening rule and asserts. The drawings, the hero case view (which shows a bridge both ways, with true-size profiles) and the 3D tab all use that one `geometry()`. The 3D tab is a separate module script: three.js and three-bvh-csg from jsDelivr through an import map, loaded only when the tab opens. It extrudes `outline` and subtracts the bores and seats with CSG, and after an in-page OpenSCAD build it shows that exact STL until a setting changes. When you add or change a parameter, default or layout rule here, update the page in the same change.
- **The configurator is live on GitHub Pages** (https://marcja.github.io/eurorack-clip/) as the site root. `.github/workflows/pages.yml` deploys it on every push to `main` that touches `web/` or `src/`. It copies `web/` with the symlink resolved, so the site has `index.html` and `eurorack_clip.scad` side by side. The page fetches the model by relative path, so if you move `src/`, fix the symlink too. The repo is `marcja/eurorack-clip`.
- Parameters use OpenSCAD Customizer comment syntax (`/* [Group] */`, `// [min:step:max]`); keep it when adding parameters, and put derived constants under `/* [Hidden] */`.
