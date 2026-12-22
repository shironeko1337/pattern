// =====================================================================
//  v3 — Final: shared Common code, 4 sub-steps per frame,
//       anti-aliased rendering (bicubic reconstruction + analytic edge AA)
// =====================================================================
//  Shadertoy setup
//    Common   : (no channels) — paste the Common section into the Common tab
//    Buffer A : iChannel0 = Buffer D
//    Buffer B : iChannel0 = Buffer A
//    Buffer C : iChannel0 = Buffer B
//    Buffer D : iChannel0 = Buffer C
//    Image    : iChannel0 = Buffer D
//  Within one frame Shadertoy runs A, B, C, D in order, and each one sees the
//  result its predecessor wrote moments earlier. The chain A->B->C->D->(next
//  frame) A therefore advances the simulation 4 steps per frame instead of 1.
//
//  What changed from v2, and why:
//   1. Common tab        -> parameters and the step function live in one
//                           place; the four buffers are one-liners.
//   2. 4 sub-steps/frame -> the pattern forms 4x faster in wall-clock time
//                           with no change to the physics or its stability.
//   3. Bicubic sampling  -> with ZOOM > 1 each simulation cell covers several
//                           screen pixels; Catmull-Rom interpolation hides
//                           the blocky cells that plain sampling would show.
//   4. Analytic edge AA  -> spots drawn with a hard threshold would have
//                           jagged edges. smoothstep over fwidth() blends
//                           across exactly one screen pixel at any zoom.
//   5. Optional supersampling (SS) for the specular highlights, and gamma.
// =====================================================================


// ----------------------------- Common --------------------------------

const float Da    = 1.0;    // activator diffusion
const float Dh    = 20.0;   // inhibitor diffusion
const float mu    = 1.5;    // inhibitor rate
const float kappa = 0.0;    // saturation: 0 = spots, ~0.1 = stripes, >0.2 = nothing
const float sigma = 0.02;   // basal activator production
const float dt    = 0.015;  // per sub-step; Dh*dt must stay < 0.375

const float A_PEAK = 3.5;   // typical spot height, used to normalise the display

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec4 rdInit(vec2 fragCoord)
{
    return vec4(1.0 + 0.1 * (hash(fragCoord) - 0.5), 1.0, 0.0, 0.0);
}

// One explicit Euler step of Gierer–Meinhardt at cell p, periodic edges.
vec4 rdStep(sampler2D ch, ivec2 p, ivec2 res)
{
    #define CELL(o) texelFetch(ch, (p + (o) + res) % res, 0).xy
    vec2 c       = CELL(ivec2(0, 0));
    vec2 edges   = CELL(ivec2(1, 0)) + CELL(ivec2(-1, 0)) + CELL(ivec2(0, 1)) + CELL(ivec2(0, -1));
    vec2 corners = CELL(ivec2(1, 1)) + CELL(ivec2(-1, 1)) + CELL(ivec2(1, -1)) + CELL(ivec2(-1, -1));
    #undef CELL
    // laplacian(u) = d2u/dx2 + d2u/dy2 ~ (4 * edges + corners - 20 * centre) / (6 d^2), d = 1 pixel
    vec2 lap = (4.0 * edges + corners - 20.0 * c) / 6.0;

    float a = c.x, h = c.y;
    float production = a * a / (h * (1.0 + kappa * a * a));
    float da = Da * lap.x + production - a + sigma;
    float dh = Dh * lap.y + mu * (a * a - h);     // uses the old a: update both together
    return vec4(max(a + dt * da, 0.0), max(h + dt * dh, 1e-4), 0.0, 0.0);
}


// ---------------------------- Buffer A -------------------------------
// iChannel0 = Buffer D. Also handles initialisation and mouse input.

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    if (iFrame == 0) { fragColor = rdInit(fragCoord); return; }

    fragColor = rdStep(iChannel0, ivec2(fragCoord), ivec2(iResolution.xy));

    if (iMouse.z > 0.0) {
        float d = length(fragCoord - iMouse.xy);
        fragColor.x += 0.5 * exp(-d * d / 50.0);
    }
}


// ---------------------------- Buffer B -------------------------------
// iChannel0 = Buffer A

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    fragColor = rdStep(iChannel0, ivec2(fragCoord), ivec2(iResolution.xy));
}


// ---------------------------- Buffer C -------------------------------
// iChannel0 = Buffer B

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    fragColor = rdStep(iChannel0, ivec2(fragCoord), ivec2(iResolution.xy));
}


// ---------------------------- Buffer D -------------------------------
// iChannel0 = Buffer C

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    fragColor = rdStep(iChannel0, ivec2(fragCoord), ivec2(iResolution.xy));
}


// ------------------------------ Image --------------------------------
// iChannel0 = Buffer D

#define ZOOM 1.0    // > 1 magnifies the centre of the simulation (try 4.0)
#define SS   1      // supersamples per axis: 1 = off, 2 = 4 samples per pixel
#define INK  1      // 1 = crisp anti-aliased spots, 0 = smooth colour map

// Activator value at a continuous position q (in simulation cells),
// reconstructed with a Catmull-Rom bicubic filter over a 4x4 neighbourhood.
float field(vec2 q)
{
    ivec2 res = ivec2(iResolution.xy);
    q -= 0.5;                                  // texel centres sit at +0.5
    vec2 i = floor(q), f = q - i;

    vec2 w[4];
    w[0] = f * (-0.5 + f * (1.0 - 0.5 * f));
    w[1] = 1.0 + f * f * (-2.5 + 1.5 * f);
    w[2] = f * ( 0.5 + f * (2.0 - 1.5 * f));
    w[3] = f * f * (-0.5 + 0.5 * f);

    ivec2 base = ivec2(i) - 1 + res * 4;       // + res*4 keeps the modulo positive
    float r = 0.0;
    for (int y = 0; y < 4; y++)
    for (int x = 0; x < 4; x++)
        r += w[x].x * w[y].y * texelFetch(iChannel0, (base + ivec2(x, y)) % res, 0).x;
    return r;
}

vec3 shade(vec2 q)
{
    float t  = field(q) / A_PEAK;
    float tx = (field(q + vec2(1, 0)) - field(q - vec2(1, 0))) / (2.0 * A_PEAK);
    float ty = (field(q + vec2(0, 1)) - field(q - vec2(0, 1))) / (2.0 * A_PEAK);

    // Treat the activator as a height map and light it.
    vec3 n    = normalize(vec3(-3.0 * tx, -3.0 * ty, 1.0));
    vec3 l    = normalize(vec3(-0.5, 0.6, 0.8));
    float dif = max(dot(n, l), 0.0);
    float spc = pow(max(dot(reflect(-l, n), vec3(0, 0, 1)), 0.0), 24.0);

    vec3 bg = vec3(0.03, 0.05, 0.12), fg = vec3(1.0, 0.78, 0.45);
#if INK
    // Threshold at the spot "rim". fwidth(t) is how much t changes across one
    // screen pixel, so the blend is always one pixel wide: analytic AA.
    float w = max(fwidth(t), 1e-4);
    float m = smoothstep(0.35 - w, 0.35 + w, t);
#else
    float m = smoothstep(0.0, 1.0, t);
#endif
    vec3 col = mix(bg, fg, m) * (0.35 + 0.8 * dif) + 0.35 * spc * m;
    return col;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 centre = 0.5 * iResolution.xy;
    vec3 col = vec3(0.0);

    for (int j = 0; j < SS; j++)
    for (int i = 0; i < SS; i++) {
        vec2 o = (vec2(i, j) + 0.5) / float(SS) - 0.5;          // sub-pixel offset
        vec2 q = (fragCoord + o - centre) / ZOOM + centre;      // screen -> simulation
        col += shade(q);
    }
    col /= float(SS * SS);

    fragColor = vec4(pow(col, vec3(1.0 / 2.2)), 1.0);           // gamma
}
