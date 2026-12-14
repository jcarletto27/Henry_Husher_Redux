// Parametric Rounded Rectangular Hollow Tube with 1/2-28 Internal Thread & Support-Free K-Baffles
// Intended for vertical FDM printing in PA6-CF (rimfire)
// All dimensions in millimeters

$fn = 64;

// --- Outer Dimensions ---
width = 30;                 // Lower/upper flat side width (X)
height = 23;                // Side height (Y)
length = 180;               // Total tube length (Z)
corner_radius = 4;          // Outer corner rounding radius
wall_thickness = 4;         // Hollow tube wall thickness

// --- 1/2-28 UNEF Thread Parameters (Undersized for Tapping) ---
thread_major_d = 12.7;      // 1/2 inch = 12.7 mm
thread_pitch = 25.4 / 28;   // 28 TPI (~0.9071 mm)
thread_clearance = -0.25;   // Negative clearance to print undersized for tap chasing
thread_length = 20;         // Depth of threaded section at base
thread_fn = 48;             // Angular resolution for thread mesh

// --- Semicircular Impression ---
groove_d = 13;              // Diameter of semicircular cutout
groove_offset = 16;         // Distance from threaded hole center to groove center

// --- Internal Structure & Support-Free K-Baffles ---
front_cap_thickness = 4;    // Thickness of flat front cap above roof taper
bore_diameter = 7.4;        // Widened center bore for alignment margin
blast_chamber = 25;         // Open space between threaded base and first baffle
baffle_count = 5;           // Number of K-baffles
baffle_wall = 3.0;          // Solid throat thickness between underside taper and upper cup
baffle_cone_h = 8.0;        // Height of the upper conical cup
baffle_cone_top_d = 16;     // Top diameter of upper conical cup
overhang_angle = 45;        // Internal overhang angle from horizontal (degrees)

// Calculated geometry for 45-degree self-supporting internal tapers
cavity_max_d = sqrt(pow(width - 2 * wall_thickness, 2) + pow(height - 2 * wall_thickness, 2)) + 1.5;
taper_h = ((cavity_max_d - bore_diameter) / 2) * tan(overhang_angle);

// ==========================================
// 2D Profiles
// ==========================================

module outer_profile_2d() {
    difference() {
        // 30x23 rounded rectangle centered at (0, 0)
        offset(r = corner_radius)
            square([width - 2 * corner_radius, height - 2 * corner_radius], center = true);

        // Semicircular impression along lower 30mm side
        translate([0, -groove_offset])
            circle(d = groove_d);
    }
}

module inner_cavity_2d() {
    // Uniform 4mm wall offset from the outer profile
    offset(r = -wall_thickness)
        outer_profile_2d();
}

module baffle_clip_2d() {
    // Slightly larger than inner cavity to fuse cleanly into outer walls with no voids
    offset(r = -wall_thickness + 0.5)
        outer_profile_2d();
}

// ==========================================
// Support-Free K-Baffle & Roof Taper Modules
// ==========================================

module k_baffle() {
    total_h = taper_h + baffle_wall + baffle_cone_h;

    difference() {
        // Solid baffle block filling the cross-section
        linear_extrude(height = total_h)
            baffle_clip_2d();

        // 45-degree self-supporting underside taper
        translate([0, 0, -0.05])
            cylinder(
                d1 = cavity_max_d,
                d2 = bore_diameter,
                h = taper_h + 0.05
            );

        // Upper conical cup cutout constrained to the inner cavity
        intersection() {
            translate([0, 0, taper_h + baffle_wall])
                linear_extrude(height = baffle_cone_h + 1)
                    inner_cavity_2d();

            translate([0, 0, taper_h + baffle_wall])
                cylinder(
                    d1 = bore_diameter,
                    d2 = baffle_cone_top_d,
                    h = baffle_cone_h + 0.05
                );
        }

        // Central 7.4mm bore through the baffle
        translate([0, 0, -0.5])
            cylinder(d = bore_diameter, h = total_h + 1);
    }
}

module front_cap_taper() {
    difference() {
        // Solid block fused into walls and front cap
        linear_extrude(height = taper_h + 0.5)
            baffle_clip_2d();

        // 45-degree self-supporting roof taper
        translate([0, 0, -0.05])
            cylinder(
                d1 = cavity_max_d,
                d2 = bore_diameter,
                h = taper_h + 0.05
            );

        // Central 7.4mm bore
        translate([0, 0, -0.5])
            cylinder(d = bore_diameter, h = taper_h + 1.5);
    }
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
// Main Assembly
// ==========================================

cavity_start = thread_length;
cavity_end = length - front_cap_thickness;
baffle_zone_start = cavity_start + blast_chamber;
baffle_zone_end = cavity_end - taper_h;
baffle_spacing = (baffle_zone_end - baffle_zone_start) / baffle_count;

union() {
    // Outer tube, threaded base, and front cap
    difference() {
        linear_extrude(height = length)
            outer_profile_2d();

        // Hollow interior cavity
        translate([0, 0, cavity_start])
            linear_extrude(height = cavity_end - cavity_start + 0.01)
                inner_cavity_2d();

        // 1/2-28 internal threads (20mm depth, undersized for tap chasing)
        translate([0, 0, -0.5])
            thread_cutter(
                d_major = thread_major_d + thread_clearance,
                pitch = thread_pitch,
                len = thread_length + 1,
                fn = thread_fn
            );

        // Front cap center bore
        if (front_cap_thickness > 0) {
            translate([0, 0, cavity_end - 0.5])
                cylinder(d = bore_diameter, h = front_cap_thickness + 1);
        }
    }

    // Interior support-free K-baffle stack
    for (i = [0 : baffle_count - 1]) {
        translate([0, 0, baffle_zone_start + i * baffle_spacing])
            k_baffle();
    }

    // Support-free front cap roof taper
    if (front_cap_thickness > 0) {
        translate([0, 0, cavity_end - taper_h])
            front_cap_taper();
    }
}
