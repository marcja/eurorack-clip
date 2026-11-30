# Eurorack Cable Clips

[![Check model](https://github.com/marcja/eurorack-clip/actions/workflows/check.yml/badge.svg)](https://github.com/marcja/eurorack-clip/actions/workflows/check.yml)

![Four bridge clips and a hook, rendered from the model in cream PETG on a dark background](media/social/social-preview.png)

3D-printable clips that hold patch cables against your Eurorack panels. They screw down with the rail screws you already have, on top of a module's panel. A single parametric OpenSCAD file makes both kinds:

- **Bridge:** a flat-topped arch that mounts two ways. On its ends, a screw goes through each foot and the cables run under the crown. Reversed, it sits crown-down on one screw through its middle and the cables run under both wings.
- **Hook:** one rail screw, a crown and a tip that slopes back down. Cables slide in under the tip.

It's tuned for a Bambu Lab X2D printing Bambu PETG Basic, but any printer will do.

## Just want to print one?

Download a ready-made file from the [latest release](https://github.com/marcja/eurorack-clip/releases/latest), or grab it from [`dist/stl/`](dist/stl/):

| File | Clip |
|---|---|
| `eurorack_clip_bridge_8hp.stl` | Bridge, outer holes 8 HP (40.64 mm) apart · 50.64 mm long |
| `eurorack_clip_bridge_10hp.stl` | Bridge, 10 HP (50.80 mm) · 60.80 mm long |
| `eurorack_clip_bridge_12hp.stl` | Bridge, 12 HP (60.96 mm) · 70.96 mm long |
| `eurorack_clip_bridge_16hp.stl` | Bridge, 16 HP (81.28 mm) · 91.28 mm long |
| `eurorack_clip_hook_8hp.stl` | Hook, tip end 8 HP (40.64 mm) from the screw · 46.14 mm long |

All of them are 12.8 mm tall and 8 mm wide. The files are already oriented **on their side**: the bent profile lies flat on the bed and the 8 mm strip width is the print height. Keep that orientation (see [Printing tips](#printing-tips)).

To fit a bridge on its ends, find two module rail screws the right number of HP apart, take them out, put the bridge's feet over the holes and screw them back in through the clip. To fit it reversed, take out one screw, turn the bridge crown-down over the hole and screw it in through the middle.

## Making a different size

The easiest way is the **[online configurator](https://marcja.github.io/eurorack-clip/)**. It shows what each setting does on a live drawing, a 3D view you can turn, and a true-size case view, builds the STL right in your browser, and gives you the exact command or Customizer preset for your clip.

The same page is in the repo as [`web/index.html`](web/index.html). To build STLs from a local copy, serve it first (`python3 -m http.server -d web`, then open `localhost:8000`).

Otherwise, you need a recent [OpenSCAD](https://openscad.org) development snapshot. On a Mac, run `brew install --cask openscad@snapshot`. On Windows or Linux, get a snapshot from the [downloads page](https://openscad.org/downloads.html#snapshots). The older 2021.01 release (what plain `brew install openscad` gives you) has no Manifold backend, so it's much slower, and the shipped files weren't made with it.

**With the GUI:** open [`src/eurorack_clip.scad`](src/eurorack_clip.scad) and use **Window → Customizer**. Set `clip` and `hp`, press F6 to render, then F7 to export the STL.

**From the command line:**

```sh
openscad -D hp=16 -o eurorack_clip_bridge_16hp.stl src/eurorack_clip.scad
openscad -D 'clip="hook"' -D hp=10 -o eurorack_clip_hook_10hp.stl src/eurorack_clip.scad
```

If a combination doesn't work (a span too short for the crown, a seat too wide for the strip, and so on), OpenSCAD stops with an error that says what to change. The console also reports how much of the screw is left to reach the rail thread.

## What you can adjust

| Setting | Default | What it does |
|---|---|---|
| `clip` | `bridge` | `bridge` or `hook` |
| `hp` | 8 | Span in HP (1 HP = 5.08 mm), 6–16. Bridge: outer-hole spacing (8 HP minimum). Hook: screw to tip end |
| `thickness` | 2.8 mm | Strip thickness. 3.6 mm (with `bend_radius` 2.2) is a stiffer option |
| `bend_radius` | 1.5 mm | Inside radius of every bend. It's reduced on short segments so neighbouring bends don't overlap |
| `width` | 8 mm | Strip width, which is also the print height |
| `height` | 10 mm | Clearance under the crown, up from the panel |
| `foot`, `slope` | 10 / 7 mm | Length of each flat foot at 8 HP (the screw sits half this far from the end) and the horizontal run of each ramp |
| `wing_growth` | 0.5 | Bridge: share of the length above 8 HP that goes into longer feet rather than a longer crown (see below) |
| `hook_tip` | 12 mm | Hook: horizontal run of the tip. The crown takes up whatever length `hp` leaves |
| `hook_gap` | 3 mm | Hook: nominal gap under the end of the tip |
| `mount_style` | `recessed` | How each screw seats: `recessed`, `saddle` or `flat` (see below) |
| `hole_diameter` | 3.4 mm | M3 through-hole |
| `land_thickness` | 1.5 mm | Plastic left under the washer |
| `seat_diameter` | 5.6 mm | Flat diameter of the seat (a 5 mm head with 0.3 mm to spare all round) |
| `saddle_shoulder` | 2 mm | Saddle: run of each S-shaped shoulder |
| `center_hole` | on | Bridge: hole in the crown, seated from below, for mounting it reversed |
| `screw_reach`, `panel_thickness`, `rail_recess` | 7 / 2 / 0 mm | Only used for the screw-reach report |
| `bed_x`, `bed_y` | 256 × 256 mm | Printer bed size, used for the length check |

## Wider bridges

The outer holes are always 5 mm in from each end, so a bridge of any width mounts on its ends. Up to 8 HP the extra length all goes into the crown. Above 8 HP, `wing_growth` shares it out: by default half lengthens the two feet and half lengthens the crown. The feet are the wings when the bridge is reversed, so a wider reversed bridge reaches further and holds more cables at each end. Set `wing_growth = 0` to put it all in the crown again.

Spans go up to 16 HP, which is about as wide as is practical.

## Thin at the screw, thick at the bends

The clip sits on the module's panel, so the rail screw has to go through the clip and the panel before it reaches the rail thread. A thick clip would leave almost no thread. So the strip is thick everywhere it bends (2.8 mm, with rounded roots) and thin only where the washer sits (1.5 mm).

There are three ways to make that thin spot:

- **recessed** (default): a flat-bottomed round seat with a small rounded corner at the floor and a full-thickness rim around it. This is the printed and tested style.
- **saddle:** a flat land straight across the strip, with smooth S-shaped shoulders back up to full thickness. Open at the sides, so the screw head is easy to get at. Where a shoulder would leave a sliver at the end of a foot, the land runs straight out through the end instead.
- **flat:** no seat. The washer sits on the full body, which costs the screw the most reach.

The outer seats open upward, so the feet keep a flat underside on the panel. The bridge's centre seat opens **downward**, from the underside of the crown. Turn the bridge over and the crown top becomes the flat face on the panel, and the screw seats on the same 1.5 mm land.

## Will the screw still reach?

What's left for the thread is the screw length below its washer, minus the land, the panel, and any gap between the panel and the rail thread.

These clips were fitted with **Befaco Knurlies** (M3, measured at 7 mm below the fitted washer, 5 mm head and washer) in an Arturia RackBrute, where the panels sit flush on the threaded strip:

| Land under the washer | Through a 2 mm panel | Through a 3 mm panel |
|---|---:|---:|
| **1.5 mm (default)** | **3.5 mm** | **2.5 mm** |
| 1.2 mm | 3.8 mm | 2.8 mm |
| 2.8 mm (`flat`) | 2.2 mm | 1.2 mm |

That's geometric reach, not a guarantee of full thread engagement. If you use longer screws, or your rails sit back from the panel, set the Hardware values and the console tells you what's left.

## Dimensions and where they came from

The shapes are reconstructed from photos of ADDAC System's metal ADDAC0040 (bridge) and ADDAC0041 (hook) clips; this project isn't affiliated with ADDAC. The scale anchor is the bridge's 8 HP description: its outer holes are taken as **8 × 5.08 = 40.64 mm** apart. Every other dimension is an estimate from the photos, then thickened for PETG:

| | Metal original (estimate) | This model |
|---|---:|---:|
| Body thickness | 1.2 mm | 2.8 mm |
| Under the washer | 1.2 mm | 1.5 mm |
| Inside bend radius | 0.5 mm | 1.5 mm |
| Hole | 3.2 mm | 3.4 mm |
| Strip width | 8 mm | 8 mm |
| Crown underside | 10 mm | 10 mm |
| Foot / ramp run | 10 / 7 mm | 10 / 7 mm |
| Hook crown / tip run / tip gap | 14 / 12 / 3 mm | 16.64 at 8 HP / 12 / 3 mm |

The metal clips also have small bend-relief notches, which the printed version leaves out.

## Printing tips

The clips were printed on a **Bambu Lab X2D** (0.4 mm nozzle) in **Bambu PETG Basic** on a **Bambu Cool Plate SuperTack**, and fit and worked first time (8, 10 and 12 HP bridges and the hook, 2026-11-22). Since then the 10 and 12 HP bridges have moved some length from the crown into the feet, the hook's crown is 2.64 mm longer at 8 HP, and a 16 HP bridge has been added; the 8 HP bridge is unchanged. That was a fit check, not a strength or long-term test: thin PETG under a screw can creep, so check the screws now and then.

**Orientation:** keep the STL as it comes, on its side. The perimeters then run continuously round every bend, which is where the clip is loaded, and only the short roofs of the holes and seats have to bridge. Printed flat, the bends would be split across layer lines.

In Bambu Studio, start from **0.12 mm High Quality @BBL X2D** and the stock **Bambu PETG Basic** filament preset, then change:

| Setting | Value | Why |
|---|---|---|
| Plate type | Cool Plate SuperTack, 60 °C | Its PETG Basic preset. Choosing the wrong plate in the slicer is a common cause of bad first layers |
| Nozzle | 245 °C first layer, 250 °C after | Stock PETG Basic X2D values; leave them |
| Layer height | 0.12 mm, first layer 0.20 mm | Finer stair-steps on the hole roofs and smoother cable faces |
| Wall loops | 6 | In a 2.8 mm strip the walls fill nearly the whole section |
| Infill | 100% Rectilinear | Fills whatever core the walls leave |
| Top / bottom shells | 8 / 8 | |
| Wall order | Inner/outer | Supports the overhang at the top of each horizontal hole |
| Outer / inner wall speed | 30 / 50 mm/s | Calm outer surface |
| Outer wall and top acceleration | 1000 mm/s² | |
| First layer speed | 20 mm/s | The clip stands on a narrow edge |
| Seam | Aligned, on an end face | Keep it off the seats and the cable faces |
| Supports | Off | Check the hole and seat roofs in the preview; they bridged fine on the test prints |
| Brim | Outer only, 4 mm, 0.15 mm gap | Used on the test prints. Whether it's needed hasn't been tested |

- **Dry the filament first.** PETG Basic: 65 °C for 8 hours.
- **The 12 HP bridge** had a little spaghetti in its first few layers on the test print, then recovered and only needed cleaning up. The cause isn't known; watch the first layers on long bridges.
- **Hole tops** come out a little rough, because they're bridged. They still take the screw.
- **Check the fit first:** print one 8 HP bridge and try it on your case before printing a set.

## What's in the repo

| Folder | What it holds |
|---|---|
| [`src/`](src/) | The model, `eurorack_clip.scad` |
| [`web/`](web/) | The configurator, published to GitHub Pages |
| [`dist/`](dist/) | Files generated from the model: the shipped STLs. Don't edit them by hand |
| [`tools/`](tools/) | Scripts that check `dist/` |
| [`media/`](media/) | Render script and image for the GitHub social card |

## Problems or ideas?

[Open an issue](https://github.com/marcja/eurorack-clip/issues/new/choose). For a print or fit problem, check the [printing tips](#printing-tips) first, then include the clip and its size, your printer, plate and filament, and any slicer settings that differ from the table above. For a screw that won't reach, give the screw length, the panel thickness and your case. Photos help.
