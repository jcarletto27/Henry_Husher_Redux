// Two-Piece Rounded Rectangular Tube: Outer Sleeve + Stepped-Base Clipped 60-Deg Cone Monocore
// Intended for vertical FDM printing in PA6-CF (rimfire)
// All dimensions in millimeters

$fn = 64;

// --- Part Selector ("assembly", "sleeve", "monocore", "print_layout") ---
part = "print_layout";

// --- Outer Dimensions ---
width = 35;                 // Lower/upper flat side width (X)
height = 30;                // Side height (Y)
length = 150;               // Total assembled length (Z)
corner_radius = 4;          // Outer corner rounding radius
wall_thickness = 4;         // Outer sleeve wall thickness

// --- 1/2-28 UNEF Thread Parameters (Undersized for Tapping) ---
thread_major_d = 12.7;      // 1/2 inch = 12.7 mm
thread_pitch = 25.4 / 28;   // 28 TPI (~0.9071 mm)
thread_clearance = -0.25;   // Negative clearance to print undersized for tap chasing
thread_length = 20;         // Depth of full-profile threaded base
thread_fn = 48;             // Angular resolution for thread mesh

// --- Semicircular Impression ---
groove_d = 11;              // Diameter of semicircular cutout
groove_offset = 14;         // Distance from threaded hole center to groove center

// --- Monocore & Clipped 60-Degree Cone Parameters ---
core_clearance = 0.25;      // Fit clearance between sleeve and monocore
core_rail_w = 2.0;          // Thickness of monocore side rails connecting baffles
collar_length = 10;         // Solid collar above base for retention hardware
collar_bore_d = 10.0;       // Center bore through retention collar
front_cap_thickness = 4;    // Thickness of integrated front cap on monocore
bore_diameter = 7.4;        // Widened center bore for alignment margin
blast_chamber = 18;         // Open space between retention collar and first cone
baffle_count = 6;           // Number of clipped 60-degree cones
cone_wall = 2.5;            // Wall thickness of each 60-degree cone
cone_angle = 60;            // Cone overhang angle from horizontal (degrees)
clip_width = 3.5;           // Width of baffle clip notch
clip_depth = 2.5;           // Depth of baffle clip notch into cone apex

// --- Retention Hardware Parameters (M3 SHCS + M3 Hex Nut) ---
pin_d = 3.2;                // Through-hole diameter for M3 bolt
pin_x_offset = 8.0;         // X offset (clears collar bore, bottom groove, and corner radii)
pin_z_pos = thread_length + collar_length / 2;
top_pin_z_pos = length - collar_length / 2;
shcs_head_d = 6.0;          // M3 SHCS head counterbore diameter (5.5mm nominal + clearance)
shcs_head_depth = 3.1;      // Counterbore depth on +Y face (3.0mm nominal head height)
nut_af = 5.7;               // M3 hex nut across-flats width (5.5mm nominal + clearance)
nut_depth = 2.6;            // Hex nut trap depth on -Y face (2.4mm nominal nut height)

// Calculated cone geometry
cavity_max_d = sqrt(pow(width - 2 * wall_thickness, 2) + pow(height - 2 * wall_thickness, 2)) + 1.0;
cone_h = ((cavity_max_d - bore_diameter) / 2) * tan(cone_angle);
cap_taper_h = ((cavity_max_d - bore_diameter) / 2) * tan(45);

// ==========================================
// 2D Profiles
// ==========================================

module outer_profile_2d() {
    difference() {
        offset(r = corner_radius)
            square([width - 2 * corner_radius, height - 2 * corner_radius], center = true);

        translate([0, -groove_offset])
            circle(d = groove_d);
    }
}

module inner_cavity_2d() {
    offset(r = -wall_thickness)
        outer_profile_2d();
}

module monocore_outer_2d() {
    offset(r = -(wall_thickness + core_clearance))
        outer_profile_2d();
}

module monocore_inner_2d() {
    offset(r = -(wall_thickness + core_clearance + core_rail_w))
        outer_profile_2d();
}

// ==========================================
// 1/2-28 Thread Generator (Manifold Polyhedron)
// ==========================================

module thread_cutter(d_major, pitch, len, fn = 48) {
    d_minor = d_major - 1.0825 * pitch;
    r_maj = d_major / 2;
    r_min = d_minor / 2;

    steps_per_pitch = 4;
    z_steps = ceil((len / pitch) * steps_per_pitch);
    dz = len / z_steps;

    ring_verts = [
        for (j = [0 : z_steps])
            let (z = j * dz)
            for (i = [0 : fn - 1])
                let (
                    a = i * 360 / fn,
                    raw_phase = (z / pitch) - (a / 360),
                    phase = raw_phase - floor(raw_phase),
                    r = (phase < 0.5)
                        ? r_min + (r_maj - r_min) * (phase * 2)
                        : r_maj - (r_maj - r_min) * ((phase - 0.5) * 2)
                )
                [r * cos(a), r * sin(a), z]
    ];

    bot_center_idx = len(ring_verts);
    top_center_idx = bot_center_idx + 1;

    all_verts = concat(ring_verts, [[0, 0, 0], [0, 0, len]]);

    side_faces = [
        for (j = [0 : z_steps - 1])
            for (i = [0 : fn - 1])
                let (
                    i_next = (i + 1) % fn,
                    p00 = j * fn + i,
                    p10 = j * fn + i_next,
                    p01 = (j + 1) * fn + i,
                    p11 = (j + 1) * fn + i_next
                )
                each [
                    [p00, p01, p11],
                    [p00, p11, p10]
                ]
    ];

    bot_faces = [
        for (i = [0 : fn - 1])
            let (i_next = (i + 1) % fn)
            [bot_center_idx, i, i_next]
    ];

    top_offset = z_steps * fn;
    top_faces = [
        for (i = [0 : fn - 1])
            let (i_next = (i + 1) % fn)
            [top_center_idx, top_offset + i_next, top_offset + i]
    ];

    polyhedron(
        points = all_verts,
        faces = concat(side_faces, bot_faces, top_faces),
        convexity = 10
    );
}

// ==========================================
// Retention Hardware Cutouts
// ==========================================

module retention_pin_holes(z_pos, include_recesses = false) {
    nut_d = nut_af / cos(30); // Circumscribed diameter for 6-sided hex

    for (sx = [-1, 1]) {
        // M3 through-hole
        translate([sx * pin_x_offset, 0, z_pos])
            rotate([90, 0, 0])
                cylinder(d = pin_d, h = height + 4, center = true);

        if (include_recesses) {
            // Recessed M3 SHCS counterbore on top (+Y) face
            translate([sx * pin_x_offset, height / 2 - shcs_head_depth, z_pos])
                rotate([-90, 0, 0])
                    cylinder(d = shcs_head_d, h = shcs_head_depth + 1);

            // Recessed M3 hex nut trap on bottom (-Y) face (flats aligned to X)
            translate([sx * pin_x_offset, -height / 2 + nut_depth, z_pos])
                rotate([90, 0, 0])
                    rotate([0, 0, 30])
                        cylinder(d = nut_d, h = nut_depth + 1, $fn = 6);
        }
    }
}

// ==========================================
// Part 1: Outer Sleeve (Slides over monocore from front)
// ==========================================

module outer_sleeve() {
    sleeve_len = length - thread_length;

    difference() {
        linear_extrude(height = sleeve_len)
            outer_profile_2d();

        translate([0, 0, -0.5])
            linear_extrude(height = sleeve_len + 1)
                inner_cavity_2d();

        // Bottom and top pin holes with M3 SHCS counterbores (+Y) and hex nut traps (-Y)
        retention_pin_holes(z_pos = pin_z_pos - thread_length, include_recesses = true);
        retention_pin_holes(z_pos = top_pin_z_pos - thread_length, include_recesses = true);
    }
}

// ==========================================
// Part 2: Removable Monocore (Stepped Base + Clipped 60-Deg Cones)
// ==========================================

module clipped_cone(index = 0) {
    clip_angle = (index % 2 == 0) ? 0 : 180;
    cone_z_wall = cone_wall / cos(cone_angle);

    difference() {
        // Outer 60-degree cone clipped to monocore perimeter
        intersection() {
            linear_extrude(height = cone_h + cone_z_wall)
                monocore_outer_2d();

            cylinder(
                d1 = cavity_max_d,
                d2 = bore_diameter,
                h = cone_h + cone_z_wall
            );
        }

        // Inner 60-degree cone cutout
        translate([0, 0, -0.05])
            cylinder(
                d1 = cavity_max_d,
                d2 = bore_diameter,
                h = cone_h
            );

        // Central 7.4mm bore
        translate([0, 0, -0.5])
            cylinder(d = bore_diameter, h = cone_h + cone_z_wall + 1);

        // Semicircular clip notch at cone apex (alternating sides)
        rotate([0, 0, clip_angle])
            translate([bore_diameter / 2, 0, cone_h + cone_z_wall - clip_depth])
                cylinder(d = clip_width, h = clip_depth + 1);
    }
}

module monocore() {
    spine_start = thread_length + collar_length;
    baffle_start = spine_start + blast_chamber;
    baffle_end = length - front_cap_thickness - cap_taper_h;
    baffle_spacing = (baffle_end - baffle_start) / baffle_count;
    win_w = width - 2 * wall_thickness - 2 * core_rail_w - 3;
    win_h = baffle_end - spine_start - 4;

    difference() {
        union() {
            // Full-profile 20mm threaded base (maintains full wall around 1/2-28 thread)
            linear_extrude(height = thread_length)
                outer_profile_2d();

            // Retention collar directly above base
            translate([0, 0, thread_length])
                linear_extrude(height = collar_length)
                    monocore_outer_2d();

            // Monocore structural spine with centered top/bottom cleaning windows
            translate([0, 0, spine_start])
                difference() {
                    linear_extrude(height = length - spine_start - front_cap_thickness)
                        monocore_outer_2d();

                    translate([0, 0, -0.5])
                        linear_extrude(height = length - spine_start - front_cap_thickness + 1)
                            monocore_inner_2d();

                    translate([-win_w / 2, -(height + 2) / 2, 2])
                        cube([win_w, height + 2, win_h], center = false);
                }

            // Clipped 60-degree cone stack
            for (i = [0 : baffle_count - 1]) {
                translate([0, 0, baffle_start + i * baffle_spacing])
                    clipped_cone(index = i);
            }

            // Support-free front cap with 45-degree internal roof taper
            translate([0, 0, length - front_cap_thickness - cap_taper_h])
                difference() {
                    linear_extrude(height = cap_taper_h + front_cap_thickness)
                        monocore_outer_2d();

                    translate([0, 0, -0.05])
                        cylinder(
                            d1 = cavity_max_d,
                            d2 = bore_diameter,
                            h = cap_taper_h + 0.05
                        );
                }
        }

        // 1/2-28 internal threads in full-profile base (undersized for tap chasing)
        translate([0, 0, -0.5])
            thread_cutter(
                d_major = thread_major_d + thread_clearance,
                pitch = thread_pitch,
                len = thread_length + 1,
                fn = thread_fn
            );

        // Center bore through retention collar
        translate([0, 0, thread_length - 0.5])
            cylinder(d = collar_bore_d, h = collar_length + 1);

        // Central 7.4mm bore through front cap
        translate([0, 0, length - front_cap_thickness - cap_taper_h - 0.5])
            cylinder(d = bore_diameter, h = cap_taper_h + front_cap_thickness + 1);

        // Bottom and top M3 retention through-holes
        retention_pin_holes(z_pos = pin_z_pos, include_recesses = false);
        retention_pin_holes(z_pos = top_pin_z_pos, include_recesses = false);
    }
}

// ==========================================
// Render Output
// ==========================================

if (part == "assembly") {
    color("dimgray", 0.5) translate([0, 0, thread_length]) outer_sleeve();
    color("steelblue") monocore();
} else if (part == "sleeve") {
    outer_sleeve();
} else if (part == "monocore") {
    monocore();
} else if (part == "print_layout") {
    translate([-width * 0.7, 0, 0]) outer_sleeve();
    translate([width * 0.7, 0, 0]) monocore();
}
