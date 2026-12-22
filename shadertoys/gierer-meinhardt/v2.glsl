// =====================================================================
//  v2 — Detailed: Gierer–Meinhardt with saturation, basal source,
//       isotropic Laplacian, periodic boundaries, mouse, better display
// =====================================================================
//  Shadertoy setup (same as v1)
//    Buffer A : iChannel0 = Buffer A
//    Image    : iChannel0 = Buffer A
//  Press the rewind button (|<) under the canvas to restart from noise.
//
//  What changed from v1, and why:
//   1. texelFetch + integer wrap  -> exact pixels, periodic edges, and no
//      dependence on the channel's filter or wrap settings.
//   2. 9-point Laplacian          -> rounder spots (the 5-point stencil
//      favours the grid axes) and a larger stable step (Dh*dt < 0.375).
//   3. sigma (basal production)   -> the activator can never die out
//      completely, so emptied regions can grow new peaks.
//   4. kappa (saturation)         -> a^2 / (h (1 + kappa a^2)). Peaks stop
//      growing, so the activator spreads into ridges: spots -> stripes.
//   5. Mouse painting, colour map, inhibitor view.
//
//  Linear stability (Da = 1, Dh = 20, mu = 1.5, sigma = 0.02):
//      kappa   predicted wavelength   result
//      0.00    ~11.6 px               spots
//      0.10    ~11.4 px               stripes / labyrinth
//      0.20    —                      no pattern: below the Turing threshold
//   Try lowering Dh towards ~9 to watch the pattern disappear the same way.
// =====================================================================


// ---------------------------- Buffer A -------------------------------

const float Da    = 1.0;    // activator diffusion
const float Dh    = 20.0;   // inhibitor diffusion (Turing needs Dh/Da > ~8.7 here)
const float mu    = 1.5;    // inhibitor rate; must stay > ~1 or the uniform state oscillates
const float kappa = 0.0;    // saturation: 0 = spots, ~0.1 = stripes, >0.2 = nothing
const float sigma = 0.02;   // basal activator production
const float dt    = 0.015;  // Dh*dt = 0.3 < 0.375 (stability limit of this stencil)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Read one cell with periodic (torus) boundaries.
vec2 cell(ivec2 p, ivec2 res) { return texelFetch(iChannel0, (p + res) % res, 0).xy; }

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    ivec2 res = ivec2(iResolution.xy);
    ivec2 p   = ivec2(fragCoord);

    if (iFrame == 0) {
        fragColor = vec4(1.0 + 0.1 * (hash(fragCoord) - 0.5), 1.0, 0.0, 0.0);
        return;
    }

    vec2 c = cell(p, res);

    // laplacian(u) = d2u/dx2 + d2u/dy2, with grid spacing d = 1 pixel
    //   ~ (4 * edges + corners - 20 * centre) / (6 d^2)
    // 9-point isotropic Laplacian: weights  1  4  1
    //                                       4 -20 4   (all divided by 6)
    //                                       1  4  1
    vec2 edges   = cell(p + ivec2( 1, 0), res) + cell(p + ivec2(-1, 0), res)
                 + cell(p + ivec2( 0, 1), res) + cell(p + ivec2( 0,-1), res);
    vec2 corners = cell(p + ivec2( 1, 1), res) + cell(p + ivec2(-1, 1), res)
                 + cell(p + ivec2( 1,-1), res) + cell(p + ivec2(-1,-1), res);
    vec2 lap = (4.0 * edges + corners - 20.0 * c) / 6.0;

    float a = c.x, h = c.y;

    float production = a * a / (h * (1.0 + kappa * a * a));  // saturating autocatalysis
    float da = Da * lap.x + production - a + sigma;
    float dh = Dh * lap.y + mu * (a * a - h);

    a += dt * da;
    h += dt * dh;

    // Mouse: hold the button to add activator in a soft disc.
    if (iMouse.z > 0.0) {
        float d = length(fragCoord - iMouse.xy);
        a += 0.5 * exp(-d * d / 50.0);
    }

    fragColor = vec4(max(a, 0.0), max(h, 1e-4), 0.0, 0.0);
}


// ------------------------------ Image --------------------------------

#define VIEW 0   // 0 = activator, 1 = inhibitor, 2 = split screen (left a, right h)

vec3 palette(float t)   // dark blue -> teal -> warm white
{
    t = clamp(t, 0.0, 1.0);
    return mix(mix(vec3(0.02, 0.03, 0.10), vec3(0.05, 0.55, 0.60), smoothstep(0.0, 0.5, t)),
               vec3(1.00, 0.93, 0.80), smoothstep(0.45, 1.0, t));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 s = texelFetch(iChannel0, ivec2(fragCoord), 0).xy;
    float a = s.x / 3.5;          // spots peak near a ~ 3.5 (kappa = 0)
    float h = s.y / 2.5;          // inhibitor peaks near h ~ 2.5

    bool showH = (VIEW == 1) || (VIEW == 2 && fragCoord.x > 0.5 * iResolution.x);
    vec3 col = palette(showH ? h : a);

    if (VIEW == 2 && abs(fragCoord.x - 0.5 * iResolution.x) < 1.0) col = vec3(1.0);
    fragColor = vec4(col, 1.0);
}
