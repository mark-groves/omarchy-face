#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float seconds;
    float result;
    float mode;
    vec4 accent;
    vec4 errorColor;
};
layout(binding = 1) uniform sampler2D volume;

float field(vec3 p) {
    vec3 v = p * vec3(80., -80., 80.) + vec3(96., 128., 95.5);
    // 8x8 tiles of 192x256. Hardware filtering in XY, manual interpolation
    // in Z. Only the blue channel needs the next tile.
    v.z = clamp(v.z, 0., 190.99);
    float tile = floor(v.z / 3.);
    float channel = floor(v.z) - tile * 3.;
    vec2 xy = clamp(v.xy, vec2(.5), vec2(191.5, 255.5));
    vec2 size = vec2(1536., 2048.);
    vec2 a = xy + vec2(mod(tile, 8.) * 192., floor(tile / 8.) * 256.);
    vec3 rgb = texture(volume, a / size).rgb;
    vec2 pair = channel < .5 ? rgb.rg : rgb.gb;
    if (channel > 1.5) {
        tile += 1.;
        vec2 b = xy + vec2(mod(tile, 8.) * 192., floor(tile / 8.) * 256.);
        pair = vec2(rgb.b, texture(volume, b / size).r);
    }
    return mix(pair.x, pair.y, fract(v.z)) * .425 - .1;
}

vec3 normalAt(vec3 p) {
    vec2 d = vec2(0.022, 0.);
    return normalize(vec3(field(p + d.xyy) - field(p - d.xyy), field(p + d.yxy) - field(p - d.yxy),
                          field(p + d.yyx) - field(p - d.yyx)));
}

mat2 rot(float a) { return mat2(cos(a), sin(a), -sin(a), cos(a)); }

const float PI = 3.14159265;
float pixel;
float beat;
float verdict;
float sweeping;
float sweepAngle;

float sat(float x) { return clamp(x, 0., 1.); }

float line(float distance, float halfWidth) { return sat(0.5 + (halfWidth - abs(distance)) / pixel); }
float trail(float distance, float size) {
    float d = distance / size;
    return 1. / (1. + d * d);
}
float hash(vec2 p) {
    vec3 p3 = fract(p.xyx * vec3(.1031, .1030, .0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float segment(vec2 p, vec2 a, vec2 b) {
    vec2 ab = b - a;
    return length(p - a - ab * sat(dot(p - a, ab) / dot(ab, ab)));
}

// Reflectance, pin lights and the scanner's intersection with the surface.
vec3 surface(vec3 p, vec3 ray, vec3 n, vec2 uv, float plane, vec3 blue, vec3 ice, float t) {
    float facing = sat(-dot(n, ray));
    float rim = pow(1. - facing, 2.);
    float key = sat(dot(n, normalize(vec3(-.52, .75, .21) - ray * .58)));
    float kick = sat(dot(n, normalize(vec3(.9, .12, -.18))));
    float bounce = sat(dot(n, normalize(vec3(.4, -.65, .7))));
    float occ = sat(field(p + n * .12) / .12);
    float top = max(.0, dot(n, vec3(0., 1., 0.)));
    float ridge = max(.0, dot(n, normalize(vec3(.55, .68, .1))));
    float light = (.065 + .54 * key * key + .28 * kick * kick + .09 * bounce * bounce + .32 * top +
                   .22 * ridge * ridge) *
                  occ;
    float features = 1. - smoothstep(.34, .83, abs(p.y + .35));
    light *= .57 + .61 * features;
    light += features * .11 * facing * occ;
    // Soft frontal fill picks up the lids and the planes of the mouth.
    float soft = max(0., dot(n, normalize(vec3(-.28, .25, .81))));
    light = mix(light, .09 + soft * soft * .71 * occ, features * .19);
    light *= .96;
    float scan = uv.y + (p.z - .42) * .18 - plane;
    if (mode == 1.) scan = sweepAngle * length(uv);

    vec2 q = vec2(p.x * (1.29 - .32 * p.z), p.y + .24 * p.z);
    vec2 grid = q * vec2(8., 9.2376);
    vec2 tri = vec2(grid.x + .5 * grid.y, grid.y);
    vec3 fc = abs(fract(vec3(tri, tri.x - tri.y) + .5) - .5);
    float aa = pixel * 14.;
    float wire = sat(.5 + (.034 - min(fc.x, min(fc.y, fc.z))) / aa) * min(1., .07 / aa);
    vec2 cell = floor(tri + .5);
    vec2 offset = tri - cell;
    offset.x -= offset.y * .5;
    float dist = length(offset);
    float seed = hash(cell);
    float gleam = .5 + .5 * sin(6.28 * seed + t * 4.);
    float node = 1. - smoothstep(.03, .106, dist);
    float big = step(.936, seed) * (.55 + .45 * gleam);
    float lightDots = node + big * (1. - smoothstep(.045, .17, dist));
    float slice = abs(fract((p.y + .17 * p.z) * 43.) - .5);
    float stripes = 1. - smoothstep(.025, .245, slice);
    float swept = smoothstep(-.18, .18, scan);
    float halo = trail(scan, .09) * sweeping;
    float band = trail(scan, .017);

    vec3 base = mix(blue, ice, sat(light * .87 + .62 * rim));
    vec3 hot = mix(ice, vec3(1.), .68);
    vec3 c = base * (.73 * light + .48 * rim + .016);
    float fine = 1. - smoothstep(.05, .37, length(fract(q * 36. + .5) - .5));
    c += ice * (.075 + .30 * light) * fine;
    c += base * (.17 + .34 * light + .29 * rim) * wire;
    c += mix(ice, hot, seed) * lightDots * (.19 + .42 * light + .36 * rim + big);
    c += blue * stripes * (.04 + .13 * light);
    c += hot * (pow(key, 14.) * .06 + .19 * pow(kick, 7.) + .26 * rim * rim);
    if (mode == 1.) {
        float ping = (1. - smoothstep(.0, 2.8, sweepAngle)) * sweeping;
        c = base * (.39 * light + .50 * rim + .22 * stripes * light) +
            ice * (.17 + .94 * light + .3 * rim) * fine;
        c += (base * wire * .19 + hot * lightDots * .64) * (.42 + .87 * ping);
        c *= .84 + .62 * ping;
    } else if (mode == 2.) {
        float isoline = abs(fract((p.y + .38 * p.z) * 27.) - .5);
        float topography = 1. - smoothstep(.05, .28, isoline);
        c = base * (.39 * light + .50 * rim + .035);
        c += mix(blue, ice, sat(light + .18)) * (.16 + light + .58 * rim) * topography;
        c += ice * (.45 + light) * lightDots;
    }
    c *= .83 + .21 * mix(.5, swept, sweeping);
    c += (ice * (.20 + .45 * stripes + .34 * wire) * halo +
          hot * (.76 * band + .85 * line(scan, .004)) * sweeping);
    // Samples in head space stay attached through yaw and pitch. Each
    // briefly resolves into a fiducial as the plane passes through it.
    vec2 face = vec2(abs(p.x), p.y);
    float d = min(length(face - vec2(.304, -.012)), length(face - vec2(.464, -.274)));
    d = min(d, min(length(face - vec2(.217, -.681)), length(face - vec2(.166, .15))));
    float track = (smoothstep(.01, .17, scan) * (1. - smoothstep(.35, .89, scan)) * sweeping +
                   .53 * trail(beat - .22, .125) * verdict) *
                  smoothstep(.48, .64, p.z);
    float marker = line(d * .61, .007) + .40 * line((d - .039) * .61, .002) + .32 * trail(d, .022);
    c += mix(ice, vec3(1.), .64) * marker * track;
    float wave = trail(length(uv) - beat * 1.36, .15) * verdict;
    c += wave * (ice * .26 + hot * wire * .40);
    if (result < 0.) {
        float lost = smoothstep(-.08, .28, beat + uv.y * .38 - .17);
        c = mix(c, c * (.60 + .32 * stripes) + ice * (.19 * wire + .25 * lightDots), lost);
    }
    return c;
}

float ticks(float angle, float count) { return abs(fract(angle * count + .5) - .5) * 2. * PI / count; }

vec3 dial(vec2 uv, float t, float plane, vec3 ice) {
    vec2 a = abs(uv);
    float r = length(uv);
    float angle = atan(uv.y, uv.x) / (2. * PI);
    float wheel = angle + .032 * t;
    vec3 c = vec3(0.);
    // A faint reference grid around the subject
    vec2 dots = abs(fract(uv * 6. + .5) - .5) / 6.;
    c += ice * (.08 * line(length(dots), .0035) + .018 * line(min(dots.x, dots.y), .002));
    // Sparse moving scatter outside the silhouette.
    vec2 pos = uv * 11. + vec2(.11, -.32) * t;
    vec2 id = floor(pos);
    float seed = hash(id);
    vec2 jitter = vec2(seed, hash(id + vec2(7., 39.)));
    float sparkle = line(length(fract(pos) - .74 * jitter - .13) / 11., .0017 + seed * .0023);
    c += ice * sparkle * (.27 + .21 * sin(24. * seed + t * 4.)) * smoothstep(0., .12, .83 - r);
    float ring = line(r - .842, .0015);
    c += ice * (.23 * ring + .11 * line(r - .693, .0015));
    // Calibrated ring with two independently moving verniers
    float major = step(ticks(wheel, 24.), .009);
    float len = .008 + .011 * major;
    float tick = line(ticks(wheel, 144.), .0017 + .0005 * major);
    c += ice * (.35 + .45 * major) * tick * line(r - .86 - len, len);
    float arc = 1. - smoothstep(.036, .037, abs(fract((angle - .061 * t) * 3. + .5) - .5));
    c += ice * arc * (.85 * line(r - .841, .0045) + .17 * trail(r - .841, .021));
    // Split sight
    float sector = abs(fract(angle + .75) - .5);
    float lock = smoothstep(0., .57, beat) * .51;
    float confirmed = verdict * (1. - smoothstep(lock - .006, lock, sector));
    if (result < 0.) confirmed *= smoothstep(.008, .012, ticks(angle, 12.));
    c += ice * confirmed * (.78 * line(r - .841, .005) + .25 * trail(r - .841, .023));
    vec2 k = a - vec2(.843 - .051 * verdict);
    float bracket = min(segment(k, vec2(-.126, 0.), vec2(0.)), segment(k, vec2(0., -.126), vec2(0.)));
    c += ice * (.83 * line(bracket, .005) + .18 * trail(bracket, .014));
    c += ice * .40 * line(length(k + vec2(.053)), .008);
    // Range marks on each side
    float scale = abs(fract(uv.y * 29. + .5) - .5) / 29.;
    float large = step(abs(fract(uv.y * 5.8 + .5) - .5), .04);
    c += ice * line(scale, .002) * line(a.x - .924 + .009 * large, .009 + .009 * large) * step(a.y, .56) *
         (.25 + .34 * large);
    c += ice * line(a.x - .92, .015) * line(uv.y - plane, .005) * sweeping;
    if (mode == 1.) {
        float fan = (1. - smoothstep(.0, 1.4, sweepAngle)) * sweeping;
        c += ice * .16 * fan * step(r, .84);
        c += ice * .12 * line(r - .53, .0015);
        c += ice * .19 * line(r - .78, .002);
    }
    return c;
}

// The verdict grows out of the bottom of the reticle. Shape carries the
// result even when the two phosphors have the same perceived hue.
vec3 badge(vec3 c, vec2 uv, vec3 ink) {
    vec2 b = uv + vec2(0., .805);
    float r = length(b);
    float appear = smoothstep(.025, .21, beat);
    float radius = .119 * appear;
    c *= 1. - .94 * smoothstep(-.02, .005, radius - r);
    c += ink * (line(r - radius, .004) + .27 * trail(r - radius, .017)) * appear;
    float path = smoothstep(.11, .35, beat);
    if (path > 0.) {
        vec2 a = vec2(-.055, .003);
        vec2 pivot = vec2(-.016, -.037);
        vec2 z = vec2(.057, .041);
        float mark = segment(b, a, mix(a, pivot, sat(path * 3.)));
        if (path > .3334) mark = min(mark, segment(b, pivot, mix(pivot, z, sat((path - .3333) * 1.5))));
        if (result < 0.) {
            mark = segment(vec2(abs(b.x), b.y), vec2(0.), vec2(.045, .045) * path);
            mark = min(mark, segment(vec2(abs(b.x), b.y), vec2(0.), vec2(.045, -.045) * path));
        }
        c += mix(ink, vec3(1.), .56) * (line(mark, .011) + .3 * trail(mark, .018));
    }
    return c;
}

void main() {
    vec2 uv = (qt_TexCoord0 - 0.5) * vec2(2., -2.);
    pixel = fwidth(uv.x);
    // Negative time settles into the unlit standby pose before a scan.
    float t = seconds;
    float power = seconds < 0. ? 0. : .32 + .68 * smoothstep(0., .14, t);
    beat = abs(result);
    verdict = smoothstep(.0, .23, beat);
    sweeping = power * (1. - smoothstep(.0, .17, beat));
    vec3 tint = accent.rgb / max(.15, max(max(accent.r, accent.g), accent.b));
    vec3 blue = mix(vec3(.11, .26, 1.), tint, .55);
    vec3 ice = mix(vec3(.35, .985, 1.), tint, .20);
    if (mode == 1.) {
        blue = mix(vec3(.04, .64, .52), tint, .20);
        ice = vec3(.46, 1., .81);
    } else if (mode == 2.) {
        blue = mix(vec3(.54, .20, 1.), tint, .32);
        ice = vec3(.62, .82, 1.);
    }
    vec3 red = mix(vec3(1., .13, .16), errorColor.rgb, .45);
    blue = mix(blue, result < 0. ? red : vec3(.022, .43, .56), verdict);
    ice = mix(ice, result < 0. ? vec3(1., .39, .36) : vec3(.32, 1., .74), verdict);
    blue = mix(vec3(.15, .29, .48), blue, power);
    ice = mix(vec3(.48, .72, .90), ice, power);
    sweepAngle = mod(atan(uv.y, uv.x) + t * 4. - 1.53, 2. * PI);
    float plane = .71 * cos(3.9 * t + .96 * (1. - exp(-3.7 * max(t,0.)))) + .063;
    float r = length(uv);
    vec3 col = vec3(.013, .028, .063) + blue * (.10 * exp(-r * r * 2.) + .072 * trail(r - .55, .23));

    col += dial(uv, t, plane, ice);
    vec2 screen = (uv - vec2(0., .075)) / .61;
    // Both clocks advance together after a verdict. Their difference
    // holds the scan pose at that instant, even on a late frame.
    float pose = t - beat;
    float pan = mode == 2. ? .36 : (mode == 1. ? .18 : .26);
    float phase = (pose - .525) * 1.12;
    float yaw = pan * sin(phase);
    float pitch = .045 + .016 * cos(pose * 1.65);
    if (beat > 0.) {
        // Glide to centre before the ring closes. Preserve inward motion
        // only, limiting the tangent so a near-front match cannot overshoot.
        float duration = .26 + .28 * smoothstep(0., .36, abs(yaw));
        float u = min(beat / duration, 1.);
        float velocity = 1.12 * pan * cos(phase);
        float inward = clamp(-sign(yaw) * velocity * duration, 0., 2. * abs(yaw));
        // Quintic Hermite interpolation ends at rest with zero acceleration.
        float tail = (1. - u) * (1. - u) * (1. - u);
        float weight = tail * (1. + 3. * u + 6. * u * u);
        yaw = yaw * weight - sign(yaw) * inward * u * (1. + 3. * u) * tail;
        pitch = mix(.045, pitch, weight);
    }
    if (result < 0.) {
        float row = hash(vec2(floor(uv.y * 34.), .5));
        screen.x += (row - .5) * step(.79, row) * .14 * sin(beat * 24.) * trail(beat - .17, .12);
    }
    // An orthographic ray in head space. Enter the enclosing box before
    // sampling, then march by the signed distance to the nearest surface.
    vec3 p = vec3(screen, 1.16);
    vec3 ray = vec3(0., 0., -1.);
    p.yz = rot(pitch) * p.yz;
    ray.yz = rot(pitch) * ray.yz;
    p.xz = rot(yaw) * p.xz;
    ray.xz = rot(yaw) * ray.xz;
    vec3 edge = max((abs(p) - vec3(1.15, 1.54, 1.16)), 0.);
    p += ray * max(edge.x / max(abs(ray.x), .01), edge.z / (-ray.z));
    float h = 1.;
    for (int i = 0; i < 28; ++i) {
        if (p.z < -.65 || abs(p.x) > 1.18 || p.y > 1.32) break;
        h = field(p);
        p += ray * h * .94;
        if (h < .001) break;
    }
    if (h < .005 && p.z > -.61) {
        vec3 n = normalAt(p);
        vec3 color = surface(p, ray, n, uv, plane, blue, ice, t);
        float neck = smoothstep(-.77, -.50, uv.y) * smoothstep(-1.30, -.70, p.y + .88 * (p.z - .62));
        col = mix(col, color * (.63 + .37 * power), neck);
    }
    float beam = uv.y - plane;
    float lens = length(vec2(abs(uv.x) - .832, beam));
    if (mode == 1.) {
        col += ice * (line(sweepAngle * r, .005) + .23 * trail(sweepAngle * r, .04)) * step(r, .84) *
               sweeping;
    } else {
        col += sweeping * ice * (trail(beam, .033) * .19 + .46 * line(beam, .002)) *
               (1. - smoothstep(.83, .90, abs(uv.x)));
        col += sweeping * ice *
               (trail(lens, .024) + 1.3 * trail(lens, .009) + trail(beam, .009) * trail(lens, .14) * .95);
    }
    if (beat > 0.) col = badge(col, uv, ice);
    vec2 corner = max(abs(uv) - .875, vec2(0.));
    float edgeDist = length(corner) - .116;
    col += blue * .40 * line(edgeDist, .003);
    fragColor = vec4(col, 1.) * qt_Opacity * sat(.5 + (.008 - edgeDist) / pixel);
}
