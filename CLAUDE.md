# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A single parametric OpenSCAD model (`eurorack_clip.scad`) for Eurorack patch-cable clips: a two-screw **bridge** and a one-screw **hook**. They're printed FDM in PETG on a Bambu Lab X2D. `stl/` holds pre-exported clips generated from the `.scad`; never edit them by hand. The project follows the same layout as `~/GitHub/eurorack-blank` (one `.scad`, `stl/`, a mirrored `configurator.html` on GitHub Pages).

## Commands

```sh
# Validate / render one clip (assertions fail loudly on impossible combinations)
openscad -D hp=8 -o /tmp/check.stl eurorack_clip.scad
openscad -D 'clip="hook"' -o /tmp/check.stl eurorack_clip.scad

# Regenerate the shipped STLs after any model change
for hp in 8 10 12; do openscad --backend=manifold -D hp=$hp -o stl/eurorack_clip_bridge_${hp}hp.stl eurorack_clip.scad; done
openscad --backend=manifold -D 'clip="hook"' -o stl/eurorack_clip_hook.stl eurorack_clip.scad
```

After geometry changes, render previews of the bridge (8 HP and 24 HP), the hook, and each `mount_style`, and look at them before delivering. The part is built on its side, so the `/openscad` skill's `multi-preview.sh` names don't match what you see. Render these directly:

```sh
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,0,0,0,0   -o profile.png eurorack_clip.scad  # bent profile (as on the bed)
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,235,0,25,0 -o seats.png   eurorack_clip.scad  # tops of the feet: outer seats
openscad --autocenter --viewall --imgsize=900,600 --camera=0,0,0,55,0,25,0  -o under.png   eurorack_clip.scad  # undersides: the reversed centre seat
```

## Design constraints that aren't obvious from the code

- **Provenance:** the geometry is a port of `~/GitHub/ADDAC004` (a three.js reconstruction of ADDAC0040/0041 from photos). Its approved, first-print-confirmed exports match this model to about 0.2 mm³ of symmetric difference, with identical bounding boxes, at 8/10/12 HP and for the hook. Don't change the defaults without a reason; they are the printed and tested baseline. Don't use ADDAC's name or branding beyond the attribution already in the README and page.
- **Scale anchor:** the bridge's outer holes are `hp * 5.08` mm apart (the Doepfer HP pitch). Total length is `span + foot`, because each hole sits mid-foot. Only the crown grows with HP.
- **Bends are true sheet-metal bends.** `path()` replaces each corner of the centreline with an arc of radius `bend_radius + t/2`, and `strip_2d()` offsets it by ±t/2. That gives an inside radius of `bend_radius` and an outside of `bend_radius + t`. The tangent length is capped at `FILLET_CAP` (0.38) of each segment, as in ADDAC004, and an assert catches an inside radius ≤ 0.
- **Thin at the screw, thick at the bends.** The rail screw passes through the clip *and* the module panel. `land_thickness` (1.5) is all that sits under the washer, and the 2.8 body stays everywhere else. The screw-reach echo (`screw_reach − land − panel − recess`) is why. Knurlies measured 7 mm below the washer, with a 5 mm head and washer, so the seat is 5.6.
- **The centre seat opens the other way.** Outer seats are cut from above, so the feet keep a flat underside. The bridge's centre seat is cut from the crown underside, so the bridge can be mounted reversed with the crown top flat on the panel. `seat_cutter()` handles this with `scale([1, -1, 1])` about the seat floor.
- **Saddle ends:** a saddle shoulder that would leave less than `SADDLE_MIN_LIP` at the end of a strip is dropped, and the land runs out through the end. ADDAC004 left a 0.2 mm sliver there.
- **Orientation:** built on its side. The profile is in XY with the feet underside at y = 0, the strip width is z = 0..`width`, and the screw axes run along Y. Perimeters run round the bends, and only the hole and seat roofs bridge. Don't reorient it to lie flat.
- **Asserts, not silent fixes:** ADDAC004 silently bumped HP, foot and width to satisfy constraints. Here they're asserts with messages that say the minimum. Keep it that way, and mirror any new one in the configurator's `geometry().errors`.
- **PETG:** the README's print table is the retained first-print baseline (X2D, PETG Basic, SuperTack, 0.12 mm, six walls). Only the 2.8 mm recessed design has been printed. The 3.6 mm body, saddle and flat styles are untested.
- **`configurator.html` mirrors the model.** Its `PARAMS` list and `geometry()` copy the parameters, defaults, path, bends, sites, saddle opening rule and asserts for the preview drawing. When you add or change a parameter, default or layout rule here, update the page in the same change.
- **The configurator is meant for GitHub Pages**, served from `main` at the repo root. `index.html` only forwards to `configurator.html` and keeps the `#settings` hash. The page fetches `eurorack_clip.scad` by relative path, so keep it at the root. `.nojekyll` turns off Jekyll. The repo has no remote yet.
- Parameters use OpenSCAD Customizer comment syntax (`/* [Group] */`, `// [min:step:max]`); keep it when adding parameters, and put derived constants under `/* [Hidden] */`.
