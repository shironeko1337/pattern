// =====================================================================
//  v1 — MVP with two switchable models
//    MODEL 0 : gm_  Gierer–Meinhardt (nonlinear activator–inhibitor)
//    MODEL 1 : tl_  Turing's linear model (his 1952 equations)
// =====================================================================
//  Shadertoy setup
//    Buffer A : iChannel0 = Buffer A   (reads its own previous frame)
//    Image    : iChannel0 = Buffer A
//
//  Naming: the constants use descriptive names instead of the papers' letters,
//  so a name says what the value does. Each section notes the original
//  letters next to ours:
//    Turing (1952)            this shader
//      X, Y                     A, H         activator, inhibitor
//      h, k                     tl_eq_a/h    equilibrium concentrations
//      mu, nu                   tl_d_a/h     diffusion rates
//      a, b, c, d               tl_a..tl_d   reaction slopes (kept as is)
//    Gierer–Meinhardt (1972)
//      a, h                     a, h         activator, inhibitor (kept as is)
//      rho, mu (Greek letters)  gm_boost_*,  production and decay rates
//                               gm_decay_*
//      D_a, D_h                 gm_Da/Dh     diffusion rates
//  Suffix _a = activator, _h = inhibitor, in both models.
//
//  Both models use the same equation shape:
//      d(a,h)/dt = reaction(a,h) + D * Laplacian(a,h)
//  They differ only in reaction(). The tl_ coefficients are GM's slopes at
//  its equilibrium (a,h) = (1,1), so near equilibrium the two models agree
//  exactly. Far from it they don't:
//    gm_ : ripples grow, then the nonlinear terms stop them -> steady spots.
//    tl_ : ripples grow exponentially forever. Same wavelength as gm_ at the
//          start, but the amplitude never stops increasing. Watch the
//          contrast keep rising; after many minutes the values overflow.
//          Set tl_CLAMP 1 to cap concentrations to [0, tl_MAX]: the crudest
//          nonlinearity that keeps it bounded. (A floor at 0 alone is not
//          enough; the peaks still grow upward without limit.)
// =====================================================================


// ---------------------------- Buffer A -------------------------------

#define MODEL 1          // 0 = gm_ (Gierer–Meinhardt), 1 = tl_ (Turing linear)

const float dt = 0.01;   // Euler step. Stable only while (largest D)*dt < 0.25


// ---- gm_ : Gierer–Meinhardt --------------------------------------------
//   a = activator, h = inhibitor
//   The names "activator" and "inhibitor" come from Gierer and Meinhardt
//   (1972, "A theory of biological pattern formation"). Turing (1952) only
//   called his substances "morphogens" and wrote them X and Y, without roles.
//   Gierer and Meinhardt named them by what they do in the reaction: the
//   activator boosts its own production and the inhibitor's, the inhibitor
//   suppresses the activator. They used "h" for the inhibitor, from the German
//   "Hemmstoff" (inhibitor), and "a" for the activator.
//   da/dt = boost_a * a^2/h - decay_a * a   + Da * Lap(a)
//   dh/dt = boost_h * a^2   - decay_h * h   + Dh * Lap(h)

const float gm_boost_a = 1.0;               // activator boosts itself (a^2), held back by the inhibitor (/h)
const float gm_decay_a = 1.0;               // activator decays
const float gm_boost_h = 1.5;               // activator produces inhibitor (a^2)
const float gm_decay_h = 1.5;               // inhibitor decays
const float gm_Da = 1.0;                    // activator diffusion
const float gm_Dh = 20.0;                   // inhibitor diffusion
const vec2  gm_D  = vec2(gm_Da, gm_Dh);

// Equilibrium: where both reaction rates are 0. (1, 1) with the values above.
const float gm_eq_a = gm_decay_h * gm_boost_a / (gm_decay_a * gm_boost_h);
const float gm_eq_h = gm_boost_a * gm_eq_a / gm_decay_a;
const vec2  gm_equilibrium = vec2(gm_eq_a, gm_eq_h);

vec2 gm_reaction(vec2 s)
{
    float a = s.x, h = s.y;
    return vec2(gm_boost_a * a * a / h - gm_decay_a * a,   // boost - decay
                gm_boost_h * a * a     - gm_decay_h * h);  // boost - decay
}

vec2 gm_constrain(vec2 s)
{
    return vec2(max(s.x, 0.0), max(s.y, 1e-4));   // h > 0, because we divide by it
}


// ---- tl_ : Turing's linear model ----------------------------------------
//   Assumptions behind Turing's linear equations:
//     1. Two substances ("morphogens") react with each other and diffuse.
//     2. There is a uniform equilibrium (eq_a, eq_h) where the reactions balance.
//     3. The system stays close to that equilibrium, so each reaction rate can be
//        replaced by its tangent there (first-order Taylor expansion), with slopes
//        a, b, c, d. Far from equilibrium this no longer holds, which is why tl_
//        grows forever.
//     4. Diffusion is Fickian with constant rates, and the tissue is otherwise
//        uniform: same rates everywhere, no growth, no mechanics.
//     5. The pattern starts from small random disturbances of the equilibrium.
//     6. Turing used a ring of cells; here each pixel is a cell on a 2D grid.
//
//   A = activator, H = inhibitor (Turing wrote X and Y; H as in gm_)
//   F, G = reaction rates of A and H
//   dA/dt = a (A - eq_a) + b (H - eq_h)   + d_a * Lap(A)
//   dH/dt = c (A - eq_a) + d (H - eq_h)   + d_h * Lap(H)
//   a, b, c, d = reaction slopes (Turing's letters)
//   eq_a, eq_h = equilibrium (Turing wrote h and k)
//   d_a, d_h   = diffusion rates (Turing wrote mu and nu)

const float tl_eq_a = 1.0;                  // equilibrium of A (activator)
const float tl_eq_h = 1.0;                  // equilibrium of H (inhibitor)
const float tl_a  =  1.0;                   // dF/dA : A boosts itself  (2 * gm_boost_a - gm_decay_a)
const float tl_b  = -1.0;                   // dF/dH : H suppresses A   (-gm_boost_a)
const float tl_c  =  3.0;                   // dG/dA : A makes H        (2 * gm_boost_h)
const float tl_d  = -1.5;                   // dG/dH : H decays         (-gm_decay_h)
const float tl_d_a = 1.0;                   // diffusion of A  (Turing's mu)
const float tl_d_h = 20.0;                  // diffusion of H  (Turing's nu)
const vec2  tl_D  = vec2(tl_d_a, tl_d_h);
const vec2  tl_equilibrium = vec2(tl_eq_a, tl_eq_h);

#define tl_CLAMP 0       // 1 = keep concentrations inside [0, tl_MAX]
const float tl_MAX = 4.0;

vec2 tl_reaction(vec2 s)
{
    vec2 dev = s - tl_equilibrium;          // deviation from equilibrium
    return vec2(tl_a * dev.x + tl_b * dev.y,
                tl_c * dev.x + tl_d * dev.y);
}

vec2 tl_constrain(vec2 s)
{
#if tl_CLAMP
    return clamp(s, 0.0, tl_MAX);           // a floor alone is not enough: peaks still grow up
#else
    return s;                               // purely linear: no limits at all
#endif
}


// ---- model switch -------------------------------------------------------

#if MODEL == 0
    #define reaction    gm_reaction
    #define constrain   gm_constrain
    #define D           gm_D
    #define equilibrium gm_equilibrium
#else
    #define reaction    tl_reaction
    #define constrain   tl_constrain
    #define D           tl_D
    #define equilibrium tl_equilibrium
#endif


// ---- shared simulation --------------------------------------------------

// Random number in [0, 1] per pixel. Integer hash (PCG, Jarzynski & Olano 2020)
// instead of the common fract(sin(...)) one-liner: sin of large arguments loses
// precision on many GPUs, which shows up as stripes and repeating blocks.
uint pcg(uint v)
{
    uint state = v * 747796405u + 2891336453u;
    uint word  = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

float hash(vec2 p)
{
    uvec2 q = uvec2(p);                      // pixel coordinates as integers
    return float(pcg(q.x + pcg(q.y))) / 4294967295.0;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 px = 1.0 / iResolution.xy;
    vec2 uv = fragCoord * px;

    vec4 prev = texture(iChannel0, uv);      // xy = (activator, inhibitor), w = "running" flag

    // Start at equilibrium plus a little noise in the activator. Also start
    // while the buffer is still empty (w == 0): Shadertoy does not always
    // begin a newly added buffer at iFrame == 0.
    if (iFrame == 0 || prev.w == 0.0) {
        fragColor = vec4(equilibrium + vec2(0.1 * (hash(fragCoord) - 0.5), 0.0), 0.0, 1.0);
        return;
    }

    vec2 c = prev.xy;

    // 5-point Laplacian of both channels at once
    vec2 lap = texture(iChannel0, uv + vec2(px.x, 0.0)).xy
             + texture(iChannel0, uv - vec2(px.x, 0.0)).xy
             + texture(iChannel0, uv + vec2(0.0, px.y)).xy
             + texture(iChannel0, uv - vec2(0.0, px.y)).xy
             - 4.0 * c;

    vec2 rate = reaction(c) + D * lap;       // the whole model in one line
    vec2 next = constrain(c + dt * rate);    // Euler step

    fragColor = vec4(next, 0.0, 1.0);
}


// ------------------------------ Image --------------------------------

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec4 s = texture(iChannel0, fragCoord / iResolution.xy);
    if (s.w == 0.0) { fragColor = vec4(1, 0, 1, 1); return; }  // magenta: iChannel0 not set to Buffer A

    // Calculate Activator concentration shown as lightness.
    // We assume the equilibrium is 1.0 and is mapped to 0.5 lightness RGBA (255,255,255,0.5).
    // 0 is mapped to pure dark, and 2 is mapped to pure white.
    // The concentration value in stable state can't be calculated in advance,
    // and it can be greater than 2. We just clamp the value, it doesn't make
    // any visible differences if we use non linear mappings like tanh.
    float lightness = clamp(0.5 * s.x, 0.0, 1.0);
    fragColor = vec4(vec3(lightness), 1.0);
}
