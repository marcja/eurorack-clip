// Eurorack patch-cable clip — parametric, for FDM printing (Bambu Lab X2D, PETG)
//
// Two clips that screw to the case rails with the modules' own rail screws
// and hold patch cables against the panel:
//   * bridge .. a strip bent into a flat-topped arch. Its two feet screw to
//               rail holes `hp` HP apart and cables run under the crown. A
//               third hole in the crown lets it mount upside down (reversed).
//   * hook .... one foot, a crown and a descending tip that cables slide
//               under.
//
// Scale anchor: the bridge's outer hole centres are hp * 5.08 mm apart (the
// Doepfer A-100 HP pitch), 8 HP by default. Every other dimension is a
// reconstruction from photos of the ADDAC0040 / ADDAC0041 metal clips,
// thickened for PETG, then confirmed by a first print (2026-11-22).
//
// Print orientation: built ON ITS SIDE. The bent silhouette lies in XY, the
// underside of the feet is y = 0, and the strip width is the build height
// (z = 0 .. width). Perimeters run continuously round the bends, and the
// screw axes run along Y, so only the short hole and seat roofs bridge.
//
// Each screw seat thins the strip to `land_thickness` under the washer, so
// the screw still reaches the rail thread; the body stays thick at the bends.

/* [Clip] */
clip = "bridge";              // [bridge, hook]
hp = 8;                       // [8:1:24] Bridge: outer-hole spacing in HP (ignored by the hook)

/* [Body] */
thickness = 2.8;              // [1.2:0.1:4] Strip thickness (3.6 = the stiffer trial body)
bend_radius = 1.5;            // [0.3:0.1:4] Inside radius at each bend (2.2 suits a 3.6 body)
width = 8;                    // [6:0.5:16] Strip width; also the print height
height = 10;                  // [5:0.5:20] Clearance under the crown, from the panel face

/* [Shape] */
foot = 10;                    // [6:0.5:20] Length of each flat foot (the screw sits in its middle)
slope = 7;                    // [3:0.5:15] Horizontal run of each ramp from foot to crown
hook_crown = 14;              // [6:0.5:30] Hook: length of the flat crown
hook_tip = 12;                // [4:0.5:25] Hook: horizontal run of the descending tip
hook_gap = 3;                 // [0:0.5:15] Hook: nominal clearance under the tip end

/* [Mounting] */
// recessed: flat-bottom round seat with a rim; saddle: flat land across the
// strip with smooth shoulders; flat: full thickness under the washer.
mount_style = "recessed";     // [recessed, saddle, flat]
hole_diameter = 3.4;          // [2.8:0.1:4.5] Through-hole (M3 clearance)
land_thickness = 1.5;         // [0.8:0.1:4] Material left under the washer
seat_diameter = 5.6;          // [4:0.1:9] Seat: flat diameter (5 mm Knurlies head + 0.3 mm each side)
saddle_shoulder = 2;          // [0.5:0.25:5] Saddle: run of each S-shaped shoulder
center_hole = true;           // Bridge: crown hole + seat underneath, for mounting it reversed

/* [Hardware] */
// Used only for the screw-reach report in the console; no effect on the shape.
screw_reach = 7;              // [3:0.5:16] Screw length below the seated washer
panel_thickness = 2;          // [1:0.5:4] Module panel under the clip
rail_recess = 0;              // [0:0.5:5] Gap from panel back to the rail thread

/* [Printer] */
bed_x = 256;
bed_y = 256;

/* [Hidden] */
$fn = 48;
HP_MM = 5.08;
eps = 0.01;
FILLET_CAP = 0.38;                         // bend tangent may use at most this share of a segment
END_ROUND = min(0.55, thickness / 4);      // softens the square strip ends
SEAT_FLARE_MAX = 0.4;                      // rounded corner at the seat floor
ARC_STEPS = 16;

is_bridge = clip == "bridge";
span = hp * HP_MM;
clip_len = is_bridge ? span + foot : foot + slope + hook_crown + hook_tip;
clip_h = height + thickness;
mounting = mount_style != "flat";
land = mounting ? min(land_thickness, thickness) : thickness;

// Shortest bridge that still leaves room on the crown for the centre seat.
min_span = foot + 2 * slope
         + (mounting ? max(seat_diameter + 2 * saddle_shoulder + 2, foot + 2)
                     : hole_diameter + 5);
min_hp = ceil(min_span / HP_MM - 1e-9);

assert(hp == floor(hp), "hp must be a whole number");
assert(!is_bridge || hp >= min_hp,
       str(hp, " HP leaves no room on the crown; with these settings the minimum is ", min_hp, " HP"));
assert(!mounting || land_thickness <= thickness,
       str("land_thickness (", land_thickness, ") can't exceed thickness (", thickness, ")"));
assert(!mounting || foot >= seat_diameter + 2,
       str("foot must be at least seat_diameter + 2 = ", seat_diameter + 2, " mm"));
assert(!mounting || width >= seat_diameter + 2.4,
       str("width must be at least seat_diameter + 2.4 = ", seat_diameter + 2.4, " mm"));
assert(hole_diameter < (mounting ? seat_diameter : width) - 0.8, "hole_diameter too big for the seat");
assert(is_bridge || hook_gap <= height - 1, str("hook_gap must be at most height - 1 = ", height - 1, " mm"));
assert(clip_len <= max(bed_x, bed_y),
       str("clip is ", clip_len, " mm long, more than the bed"));

// ---------------------------------------------------------------- path
// Centreline vertices of the bent strip, before the bends are rounded.
// It sits thickness/2 up, so feet undersides are at y = 0, the crown
// underside at `height`, and the hook tip's underside at `hook_gap`.
function corners() =
    let(h = height, t2 = thickness / 2)
    [for (v = is_bridge
            ? [[0, 0], [foot, 0], [foot + slope, h],
               [clip_len - foot - slope, h], [clip_len - foot, 0], [clip_len, 0]]
            : [[0, 0], [foot, 0], [foot + slope, h],
               [foot + slope + hook_crown, h], [clip_len, hook_gap]])
        v + [0, t2]];

function unit(v) = v / norm(v);
function lnormal(u) = [-u[1], u[0]];                       // left-hand normal
function cross2(a, b) = a[0] * b[1] - a[1] * b[0];

// One bend at vertex b between a and c, as [point, left normal] pairs along
// a circular arc. Centreline radius is bend_radius + t/2, so the inside of
// the bend is bend_radius and the outside bend_radius + t (a sheet-metal
// bend), capped so neighbouring bends never overlap.
function bend(a, b, c) =
    let(u1 = unit(b - a), u2 = unit(c - b),
        theta = acos(max(-1, min(1, u1 * u2))),
        s = cross2(u1, u2) > 0 ? 1 : -1,
        want = (bend_radius + thickness / 2) * tan(theta / 2),
        d = min(want, FILLET_CAP * norm(b - a), FILLET_CAP * norm(c - b)),
        r = d / tan(theta / 2),
        p0 = b - u1 * d,
        ctr = p0 + s * r * lnormal(u1),
        a0 = atan2(p0[1] - ctr[1], p0[0] - ctr[0]))
    [for (i = [0 : ARC_STEPS])
        let(ang = a0 + s * theta * i / ARC_STEPS,
            p = ctr + r * [cos(ang), sin(ang)])
        [p, s * (ctr - p) / r]];

// The whole centreline as [point, left normal]: straight runs between
// consecutive entries, arcs at each bend.
function path() =
    let(v = corners(), n = len(v))
    concat([[v[0], lnormal(unit(v[1] - v[0]))]],
           [for (i = [1 : n - 2]) each bend(v[i - 1], v[i], v[i + 1])],
           [[v[n - 1], lnormal(unit(v[n - 1] - v[n - 2]))]]);

// Overall length of the finished outline. The hook's tip end is square to
// the slanted tip, so its rounded top corner reaches past clip_len.
function outline_len() =
    let(e = path()[len(path()) - 1], p = e[0], n = e[1], u = [n[1], -n[0]],
        r = END_ROUND)
    max([for (k = [-1, 1]) (p + k * n * (thickness / 2 - r) - u * r)[0] + r]);

// Inside bend radius actually achieved (smaller than bend_radius if capped).
function min_inside_radius() =
    let(v = corners())
    min([for (i = [1 : len(v) - 2])
        let(u1 = unit(v[i] - v[i - 1]), u2 = unit(v[i + 1] - v[i]),
            th = acos(max(-1, min(1, u1 * u2))),
            d = min((bend_radius + thickness / 2) * tan(th / 2),
                    FILLET_CAP * norm(v[i] - v[i - 1]), FILLET_CAP * norm(v[i + 1] - v[i])))
        d / tan(th / 2) - thickness / 2]);

assert(min_inside_radius() > 0,
       "segments too short for this thickness: the inside of a bend would fold over");

// ---------------------------------------------------------------- body
module strip_2d() {
    pth = path();
    t2 = thickness / 2;
    offset(r = END_ROUND) offset(delta = -END_ROUND)
        polygon(concat([for (e = pth) e[0] + t2 * e[1]],
                       [for (i = [len(pth) - 1 : -1 : 0]) pth[i][0] - t2 * pth[i][1]]));
}

// ---------------------------------------------------------------- mounts
// Screw sites: [x, reversed]. A normal site takes the washer on top of a
// foot; the bridge's reversed centre site takes it on the crown underside,
// so the crown top becomes the face that sits on the panel.
function sites() =
    is_bridge
      ? concat([[clip_len / 2 - span / 2, false]],
               center_hole ? [[clip_len / 2, true]] : [],
               [[clip_len / 2 + span / 2, false]])
      : [[foot / 2, false]];

// Seat floor height (y) and the direction the seat opens (+1 up, -1 down).
function seat_floor(rev) = rev ? clip_h - land : land;

CUT_H = clip_h + 4;                        // cutters reach well past the part

// Flat-bottom round seat with a rounded floor corner, axis along +Z.
module recess_cutter() {
    r = seat_diameter / 2;
    f = min(SEAT_FLARE_MAX, (thickness - land) * 0.4,
            max(0, (width - seat_diameter - 1.6) / 2));
    rotate_extrude($fn = 64)
        polygon(concat([[0, 0], [r, 0]],
                       [for (i = [1 : 12]) let(a = 90 * i / 12) [r + f * sin(a), f * (1 - cos(a))]],
                       [[r + f, CUT_H], [0, CUT_H]]));
}

function bez(p0, p1, p2, p3, t) =
    pow(1 - t, 3) * p0 + 3 * pow(1 - t, 2) * t * p1 + 3 * (1 - t) * t * t * p2 + pow(t, 3) * p3;

// Open saddle in the profile plane: a flat land, then S-shaped shoulders
// back up to the body surface. Opens towards +Y; drawn about x = 0, y = 0.
// A shoulder that would leave a sliver (< SADDLE_MIN_LIP) at the strip end
// is dropped and the land runs straight out through the end instead.
SADDLE_MIN_LIP = 1;
module saddle_2d(open_l = false, open_r = false) {
    fl = seat_diameter / 2;
    run = saddle_shoulder;
    dp = thickness - land;
    n = 16;
    far = fl + run + 2;
    left  = open_l ? [[-far, CUT_H], [-far, 0]]
          : concat([[-fl - run, CUT_H]],
                   [for (i = [0 : n]) bez([-fl - run, dp], [-fl - run / 2, dp], [-fl - run / 2, 0], [-fl, 0], i / n)]);
    right = open_r ? [[far, 0], [far, CUT_H]]
          : concat([for (i = [0 : n]) bez([fl, 0], [fl + run / 2, 0], [fl + run / 2, dp], [fl + run, dp], i / n)],
                   [[fl + run, CUT_H]]);
    polygon(concat(left, right));
}

module seat_cutter(x, rev) {
    reach = seat_diameter / 2 + saddle_shoulder + SADDLE_MIN_LIP;
    translate([x, seat_floor(rev), 0])
        scale([1, rev ? -1 : 1, 1]) {
            if (mount_style == "recessed")
                translate([0, 0, width / 2]) rotate([-90, 0, 0]) recess_cutter();
            else if (mount_style == "saddle")
                translate([0, 0, -1]) linear_extrude(width + 2)
                    saddle_2d(open_l = x < reach, open_r = clip_len - x < reach);
        }
}

module hole_cutter(x) {
    translate([x, -1, width / 2]) rotate([-90, 0, 0]) cylinder(d = hole_diameter, h = clip_h + 2);
}

// ---------------------------------------------------------------- clip
module eurorack_clip() {
    difference() {
        linear_extrude(width) strip_2d();
        for (s = sites()) {
            if (mounting && land < thickness - 0.001) seat_cutter(s[0], s[1]);
            hole_cutter(s[0]);
        }
    }
}

reach = screw_reach - land - panel_thickness - rail_recess;
echo(str("Eurorack clip: ", clip,
         is_bridge ? str(", ", hp, " HP (outer holes ", span, " mm apart)") : "",
         "; ", round(outline_len() * 100) / 100, " x ", clip_h, " x ", width, " mm (L x H x print height)"));
echo(str("Mounting: ", mount_style, ", ", land, " mm under the washer, ",
         len(sites()), " hole(s); screw reach past the panel = ", reach,
         " mm (geometric, not thread engagement)"));
if (reach < 1.5) echo(str("WARNING: only ", reach, " mm of screw reaches the rail; use a longer screw or a thinner land"));

eurorack_clip();
