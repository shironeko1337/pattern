# Q

# A

- in GM and TL, which represents the wave length

No single constant does: the wavelength comes out of the diffusion rates
(`gm_Da`/`gm_Dh`, `tl_d_a`/`tl_d_h`) together with the reaction slopes, and the
diffusion rates are the knob you'd use to change it.

A spatial wave with wavenumber `k` grows at the largest eigenvalue of
`J - k^2 * D`, where `J` holds the reaction slopes (`tl_a, tl_b, tl_c, tl_d`
for TL); the wave you see is the `k` that grows fastest, with wavelength
`λ = 2π / k`. With the current v1 values (`a = 1, b = -1, c = 3, d = -1.5,
D = (1, 20)`) that is about `11.5` px (the Laplacian uses a 1-pixel step), and
only waves between about `6.9` and `20.9` px grow at all. GM gives about the
same number near equilibrium, since the TL coefficients are GM's slopes at
`(1, 1)`; its nonlinear terms then adjust the final spacing a little.

To change the spacing: multiplying both diffusion rates by `s` (same ratio)
scales the wavelength by `√s`, the cleanest knob (keep `20 * s * dt < 0.25`
for Euler stability); changing only `Dh/Da` mostly decides whether a pattern
forms at all and shifts the wavelength only a little; scaling all of `J` by
`r` scales the wavelength by `1/√r`.

- L explain reaction slope, wavenumber, and what is the wave I end up seeing?
  can you describe the wave in either GM or TL simulation results, and why I
  can only see the fastest growing wave?

Reaction slope: the reaction terms say how fast A and H change at a pixel,
ignoring neighbours. Near equilibrium (`A = H = 1`) they act like four slopes:

- `tl_a = ∂F/∂A = +1`: extra A speeds up A's own growth (A boosts itself).
- `tl_b = ∂F/∂H = -1`: extra H slows A down (H suppresses A).
- `tl_c = ∂G/∂A = +3`: extra A makes H.
- `tl_d = ∂G/∂H = -1.5`: extra H decays.

For example, a pixel with `0.1` more A than equilibrium has A rising at an
extra `0.1` per time unit because `tl_a = 1`. TL uses only these four numbers;
GM uses the full curved formulas, which look the same near `(1, 1)`.

Wavenumber: think of the deviation from equilibrium as a wave across the
screen, `cos(k * x)`. `k = 2π / λ`, in radians per pixel, says how fast it
wiggles: large `k` means fine ripples, small `k` means broad swells. Diffusion
acts on such a wave simply, because the Laplacian of `cos(kx)` is
`-k^2 * cos(kx)`: diffusion flattens each wave at a rate of `D * k^2`, so short
waves are smoothed much faster than long ones.

Why a middle-sized wave grows: the growth rates for the current TL values,
from `J - k^2 * D`, are

- `λ = 4` px: `-1.53`
- `λ = 7` px: `+0.02`
- `λ = 9` px: `+0.25`
- `λ = 11.5` px: `+0.32` (fastest)
- `λ = 15` px: `+0.26`
- `λ = 21` px: `0.00`
- `λ = 40` px: `-0.51`
- flat (`λ = ∞`): `-0.25`

Very long waves and flat changes barely feel diffusion, and the reaction on
its own is stable (trace < 0, det > 0), so they die out; that's why the
equilibrium is stable without space. Very short waves die because both
substances diffuse away faster than the reaction can build them. In between
(about `7`-`21` px) a bump of A is narrow enough that A, diffusing slowly,
stays piled up and keeps boosting itself, while the H it makes diffuses `20`
times faster, leaks out of the bump and suppresses A around it instead: "local
activation, lateral inhibition". How far H spreads compared with A sets the
best size, about `11.5` px.

Why the fastest wave takes over: the starting noise contains every wavelength
at about the same tiny strength, and each grows or shrinks as
`e^(growth * t)`, so small rate differences snowball. `11.5` px vs `7` px
differ by `e^(0.29 * t)`, about `6000` times at `t = 30`, but `11.5` px vs `9`
or `15` px differ only by `e^(0.06 * t)`, a much slower race. So you see a
narrow band around the fastest wavelength (roughly `9`-`15` px), not one
perfect wavelength, while decaying wavelengths vanish completely. In v1
(`dt = 0.01`, one step per frame) `t = 30` is `3000` frames, about `50` s at
60 fps.

What you see in TL: at first a faint, blurry, maze-like texture with a typical
spacing of about `11.5` px; the noise lays the waves in random directions, so
they overlap into irregular blobs and worms rather than neat stripes. It never
settles: a linear model has no brake, so the contrast keeps growing
exponentially until the values blow up (or hit `0` / `tl_MAX` with
`tl_CLAMP = 1`), while the spacing stays the same.

What you see in GM: the start looks the same, since near equilibrium GM is TL.
Then the nonlinear terms take over: with `kappa = 0` the high points sharpen
into isolated round activator spots (peaks around `3.5`), each in a halo of
inhibitor. Spots compete, so one too close to another is suppressed and a new
one can appear in an open area, ending in a stable, roughly hexagonal scatter
of spots about one wavelength apart (around `10`-`12` px; the nonlinearity
shifts the linear prediction a little). Raising `kappa` to about `0.1`
saturates A's self-boost and turns the spots into stripes or labyrinths with
about the same spacing.

In short, the linear analysis predicts the spacing and the early look, and
GM's nonlinearity decides the final shape (spots or stripes) and stops the
growth.

- i see, so the reaction terms are partial derivatives and all that matter is
  the formula itself where tl is linear and gm is polynomial.

  and for wavenumber, is that simply frequency?
  why did turing assume there is a wave that forms around equilibrium?
  when describing the wave using `J - k^2 * D`, are we using scalars from a NxN matrix (N is #substances) and are we
  describing the wave of a certain point?

Partly: the slopes are the partial derivatives of the reaction terms at
equilibrium; TL's terms are linear, so they equal their slopes everywhere, but
GM's are rational (`a^2 / h`), not polynomial, so its slopes hold only near
`(1, 1)`.

Wavenumber is spatial frequency in radians per pixel (`k = 2π / λ`); the
ordinary spatial frequency, cycles per pixel, is `1 / λ = k / 2π`.

Turing didn't assume a wave: he assumed the tissue starts at a uniform
equilibrium with small random disturbances, and any disturbance can be written
as a sum of sine waves, each evolving independently in the linear equations.
Waves are just the tool for asking which disturbances grow.

`J - k^2 * D` is an `N x N` matrix (`2 x 2` here) of scalars, but it describes
one whole wave across the entire tissue, not a point: its largest eigenvalue is
that wave's growth rate everywhere, and its eigenvector is the A-to-H ratio
inside the wave.

- any disturbance can be written as a sum of sine waves -> looks like it's
  derived from a more general conclusion. for the math background part, turing
  said "What is chiefly required is an understanding of the solution of linear
  differential equations with constant coefficients", and which is the linear
  differential equation that have the solution as the formula presented below
  (Sum of Ae^bt). is that an assumption in biology that the growth rate is
  proportional to the amount where it translates to math being 'a function
  having its first order differential to be itself' which is Ae^x (for small
  number of colony)

Yes, it's Fourier analysis: any reasonable function on a ring is a Fourier
series (a sum of sines and cosines), and those waves are useful here because
the Laplacian only rescales each one (by `-k^2`), so diffusion never mixes
them.

The equation is a linear system with constant coefficients, `dx/dt = M x`
(here `x` = deviations of A and H, `M = J - k^2 * D` for one wave), and its
solution is `x(t) = Σ A_i v_i e^(λ_i t)` with `λ_i, v_i` the eigenvalues and
eigenvectors of `M`; with one variable it's just `dx/dt = λx`, so
`x = A e^(λt)`.

No, it's not a biological assumption but a mathematical consequence: near
equilibrium, the first-order Taylor term makes every rate proportional to the
deviation (rate ≈ slope × deviation), which is why exponentials appear. It
looks like a small colony's growth, but here the quantity is a deviation that
can be negative, and `λ` can be negative (decay) or complex (oscillation).

---

- > With a large random start, the linear model behaves the same, only sooner,
  > since the same wavelength wins.

  how to understand 'the same wavelength wins'

Any start, random noise included, is a sum of waves of different wavelengths,
and in a linear model each wave grows or shrinks on its own by `e^(rate * t)`,
where the rate depends only on the wavelength (set by `a, b, c, d` and the
diffusion rates), not on the wave's size: very short waves are smoothed away by
diffusion, very long ones are held down by the inhibitor, and one wavelength in
between (about `11.5` px in v1) grows fastest. Because the gaps grow
exponentially (two equal waves with rates `0.2` and `0.1` differ by `e^5 ≈ 150`
times at `t = 50`), that fastest wave soon dominates the picture, so it "wins",
and a larger random start only scales all waves up by roughly the same factor:
the same winner appears, just sooner.

---

- how should the result differ for tl_CLAMP = 0 and tl_CLAMP = 1

For the first minutes they look almost the same: the fastest wave (about `11.5`
px) grows by `e^0.32` per time unit, so after about `16` s at 60 fps the
activator already goes past the display's `0`-`2` range and both show sharp
black-and-white spots, because the Image pass clamps at `2` and `tl_CLAMP 1`
only caps at `tl_MAX = 4`. The difference shows up later: with `tl_CLAMP 0` the
values keep growing until they overflow float32 after about `8` minutes
(infinity, then NaN, which usually turns the screen black or garbled), while
with `tl_CLAMP 1` they stay inside `[0, 4]` and the black-and-white pattern
stays on screen indefinitely.

- i changed the hash to fragColor = vec4(equilibrium + vec2(2.0 \*
  (hash(fragCoord) \- 0.5), 0.0), 0.0, 1.0); and the starting state doesn't seem
  to be completely random can we use a more random hash?

Done: `hash` in `shadertoys/gierer-meinhardt/v1.glsl` is now an integer PCG
hash, because the `fract(sin(...))` one-liner loses precision on many GPUs and
can show stripes or repeating blocks. Even with a perfect hash, though, the
start won't look random for long: diffusion smooths pixel-sized noise within a
few frames (the shortest waves decay fastest), so to see the raw noise, pause
right after a rewind.

- in turing's paper, how would the concept of 'ring' in 'ring of cells' map to
  this simulation? e.g. for one pixel is the ring only the 4 neighbouring
  pixels?

No, the ring is the shape of the whole tissue, not a pixel's neighbourhood:
Turing put his cells in a closed loop where each cell exchanges substances with
its 2 neighbours, so it maps to one row of pixels whose ends wrap around, and
the 2D shader is the same idea on a grid where each pixel (cell) exchanges with
its 4 neighbours through the Laplacian. If the channel's wrap is set to repeat,
the whole grid also closes on itself like his ring (a torus).

- in GM we have notation for inhibitor 'h' instead of 'i', is that also a
  convention? if so we just use the same notation in tl.

Yes, `h` is Gierer and Meinhardt's own letter, from the German "Hemmstoff"
(inhibitor). I switched `tl_` in `shadertoys/gierer-meinhardt/v1.glsl` to it:
comments use `A`/`H`, `tl_d_i` is now `tl_d_h`, and Turing's equilibrium letters
`tl_h`/`tl_k` became `tl_eq_a`/`tl_eq_h` so they don't clash with `H`.

- also in GM, can we use similar terms for linear model in turing? e.g. use four
  variables for decay and boost for activator and inhibitor

Done: `gm_mu` is replaced by four constants, `gm_boost_a`, `gm_decay_a`,
`gm_boost_h` and `gm_decay_h`, in `da/dt = boost_a * a^2/h - decay_a * a` and
`dh/dt = boost_h * a^2 - decay_h * h` (the form Gierer and Meinhardt used), and
`gm_equilibrium` is now computed from them, so it stays right when you change
them. With the current values (`1, 1, 1.5, 1.5`) the results are identical, and
the `tl_a`-`tl_d` comments now show how each slope comes from these four.

- in turing's paper, there are many assumptions before the equation using four
  marginal reaction states a,b,c,d. e.g. this system is not very far from the
  equilibrium, so we should list these assumptions before parameters in turing's
  linear model. Also I am wondering what is the case when the starting state for
  this system is completely random (not a small noise, but random noice added to
  equilibrium)

Done: the `tl_` section now starts with the assumptions: two reacting, diffusing
substances; a uniform equilibrium; staying close to it so the rates can be
replaced by their slopes `a, b, c, d`; constant diffusion in otherwise uniform
tissue; small random disturbances as the start; and pixels standing in for his
ring of cells. With a large random start, the linear model behaves the same,
only sooner, since the same wavelength wins, but the assumptions are broken from
the first frame, and GM's nonlinear terms act at once, so it usually still forms
spots of similar spacing, only more irregular, with more defects.

- in local activation, long-range inhibition why do we call it 'local' and
  'long-range'?

They describe how far each substance spreads before it decays, which is about
`sqrt(D / decay rate)`: in v1 that is `sqrt(1 / 1) = 1` pixel for the activator
but `sqrt(20 / 1.5) ≈ 3.7` pixels for the inhibitor. So the activator boosts
itself only where it is (local), while the inhibitor it makes spreads out and
suppresses the activator in a wider ring around it (long-range), which keeps
neighbouring peaks apart.

- in your previous answer: Because the inhibitor is produced by the activator on
  the spot how to understand this in a mathmatical way, specifically, how to
  understand 'produce', e.g. which operation represents 'produce'?

"Produce" is a positive term in the inhibitor's rate of change that grows with
the activator: `+ gm_mu * a^2` in GM's `dh/dt = gm_mu * (a^2 - h)`, or
`+ c * (A - h)` with `c = 3 > 0` in the linear model, so more activator makes
the inhibitor increase faster. "On the spot" means that term uses the activator
at the same pixel only (no Laplacian, no neighbours), so the inhibitor is made
exactly where the activator is and only spreads afterwards through its own
diffusion term.

- > activator-inhibitor names only came later with Gierer and Meinhardt (1972)

  so turing noticed only substances with high difference in diffusion rate
  produces the instability pattern, but didn't give names such as activator
  inhibitor, instead, only use X,Y for the general representations?

Yes: Turing called them "morphogens", kept them general as `X` and `Y`, and
showed that the instability needs sufficiently unequal diffusion rates, while
the "local activation, long-range inhibition" reading with the names activator
and inhibitor came from Gierer and Meinhardt in 1972.

- we are using X,Y in comments for representing activator and inhibitor, and
  tl_mu, tl_nu for the diffusions, that is not very semantic to me, can we
  change it to tl_d_a, tl_d_i to represent the turing linear model diffusion
  rates, and also can you explain why the letter h,k is used in turing's paper
  for representing the equilibrium of X and Y? maybe this is the same question
  as the previous one since X and Y doesn't well indicate X must be the
  activator.

Done: in `shadertoys/gierer-meinhardt/v1.glsl`, `tl_mu`/`tl_nu` are now
`tl_d_a`/`tl_d_i`, and the `tl_` comments use `A` (activator) and `I`
(inhibitor) instead of `X`/`Y`, with a note of Turing's original letters. Yes,
it is the same answer: `h, k` are just the conventional letters for a fixed
point (as in the centre `(h, k)` of a circle), and `X, Y` are generic because
Turing gave his two substances no roles; which one acts as the activator follows
from the signs of `a, b, c, d`, and the activator-inhibitor names only came
later with Gierer and Meinhardt (1972).

- for lightness in mainImage it says Activator concentration shown as lightness
  I adjusted the comment and tried to use s.y where it should be the the
  inhibitor. but the result is barly different, since activator and inhibitor
  has different diffusion rates, why the result look similar?

Because the inhibitor is produced by the activator on the spot, it piles up
wherever the activator is high, so both form the same pattern with peaks in the
same places; the faster diffusion only makes the inhibitor's pattern smoother
and lower in contrast, not shifted or differently spaced. In the linear model
(`MODEL 1`, the current setting) it is almost exact: once the fastest-growing
wavelength takes over, the pattern keeps a fixed ratio between the inhibitor's
and the activator's deviations everywhere, so the `s.y` image is the `s.x` image
with different contrast, and once both go past the clamp range they look the
same.

- then we can use fragColor = vec4(vec3(s.x)\*0.5, 1.0); together with `clamp`
  with comment that values are clamped for concentrations outside of the range,
  for those values within range, lightness is linear to the concentration value.

Done: the Image pass of `shadertoys/gierer-meinhardt/v1.glsl` now uses
`float lightness = clamp(0.5 * s.x, 0.0, 1.0);`, replacing the `tanh` mapping,
with a comment saying that concentrations `0` to `2` map linearly to
black-grey-white (grey = equilibrium `1`) and that values outside are clamped.
"Linear" there means linear in pixel value, which, as discussed earlier, is not
exactly linear in perceived brightness.

- so do we dont know the maximum and minimum value at equilibrium for different
  models before running the shaders? I assume what you proposed is the color
  should still have in theory difference for large values, and the visual
  difference is perceived when the value is around 0 and 2, is it correct?

The equilibrium itself is known in advance (`1.0` in both models), but the
minimum and maximum of the finished pattern aren't: for GM there is no simple
formula, so `0` to `3.5` comes from running it and depends on the parameters,
and the linear model has no maximum at all. Partly: with `tanh`, larger values
are still different in theory, but the visible differences are strongest near
equilibrium (`s.x = 1`, grey) and fade out toward `0` and `2` (`dev = ±1`
already gives `0.02` and `0.98`), and every value beyond about `±1.4` lands
within one 8-bit colour step of pure white or black, so it can't be told apart
at all.

- yeah you can percevie the model of how human quantify the color as the power
  of a torch, say 254,254,254 is a torch with maximized power, then we half the
  power the color become dimmed but it's still white. And it's experimental
  since we dont hold a definition of what the maximum power of a torch should
  be. the higher the value is, the less the difference will be between full and
  half. so I will use smoothstep to map the value of concentration to a range of
  its mimumum and maximum to [0,1], how does this sound?

It works well with a fixed range, for example `smoothstep(0.0, 3.5, s.x)` for
GM, whose values stay roughly between `0` and `3.5`, and it gives the same
S-shaped curve as `tanh` (strongest contrast in the middle, flattened ends). The
catch is that the true minimum and maximum aren't known: a pixel only sees its
own value, so tracking the whole image's range needs an extra pass, and the
linear model's range grows forever, so any fixed range clips it in the end,
while `tanh` accepts any value.

- when you say `and it has half the contrast near equilibrium`, how do you
  define the contrast, and which value is halved, what kind of thing is
  perceived that can not be halved? e.g. for two colors, one (254, 254, 254),
  one (127,127,127), i dont think the latter one is a half of previous one,
  because the previous one is nearly fully white, so half of it should
  conceptually nearly white as well.

I meant contrast as the brightness difference between the light and dark parts
of a ripple, not the brightness itself: for a ripple of `dev = ±0.05` around
grey, `tanh` gives pixel values `0.45` and `0.55` (a difference of `0.10`),
while `0.5 * s.x` gives `0.475` and `0.525` (a difference of `0.05`), so both
stay mid-grey and only that gap is halved. You're right that halving a colour
like `(254, 254, 254)` to `(127, 127, 127)` doesn't look half as bright, because
perceived brightness isn't proportional to pixel values, so "half" here means
half the pixel-value difference, which near the same grey level looks roughly
half as visible, not exactly half.

- what about fragColor = vec4(vec3(s.x)\*0.5, 1.0);

That is the straight-line version of the `tanh` mapping, because
`0.5 * s.x = 0.5 + 0.5 * dev`: grey is still the equilibrium and both signs are
visible, so for GM it works fine. The difference is that it shows only `s.x`
between `0` and `2` and clips everything else (GM peaks reach about `3.5`, and
the linear model grows without limit), and it has half the contrast near
equilibrium (`tanh(2 * dev)` starts out as `2 * dev`), so the early ripples are
fainter.

- can I understand two substances as one activator and one inhibitor and it's
  relative since we can simply call vice versa?

No, the names are fixed by the equations, not by convention: the activator
boosts both itself and the other substance, the inhibitor suppresses the
activator, and the inhibitor must diffuse much faster (`Dh = 20` vs `Da = 1`);
if you swap the names you also have to swap those reaction terms and diffusion
rates, or no pattern forms.

- if we do only fragColor = vec4(vec3(dev), 1.0); the result is similar, what is
  the need to do calc like tanh

`vec3(dev)` clips: every negative deviation becomes black and everything above
`+1` becomes white, so once the spots are fully formed it looks similar, but the
early ripples (around `±0.05`) are almost invisible and the half of the pattern
below equilibrium is lost. `0.5 + 0.5 * tanh(2.0 * dev)` maps any value smoothly
into `(0, 1)` with grey as the equilibrium, so you can see both signs and watch
the growth from the start to the end, even in the unbounded linear model.

- in `float dev = s.x - 1.0;`, is 1.0 in theory should be replaced to switchable
  equilibrium concentration in both models, we use 1.0 just for simplicity? also
  why only s.x is inverted?

Yes, in theory it should be the activator's equilibrium of the chosen model;
`1.0` is hard-coded only because the Image pass is a separate shader that can't
see Buffer A's `equilibrium`, and both models happen to use `1.0` (the `tl_`
coefficients are GM's slopes at `(1, 1)`), so moving the constants into
Shadertoy's Common tab would make it switchable for real. Nothing is inverted:
`s.x` is just the only channel shown, because the inhibitor forms the same
pattern (higher where the activator is high, only blurrier), so displaying it
adds little.

- i refactored v1 to another version that include turing's linear model, apply
  the prev fix to this version

Done: in `shadertoys/gierer-meinhardt/v1.glsl` I reapplied the earlier v1 fixes
without changing the math: the descriptive names (`c`/`s` → `concentration`,
`lap` → `laplacian`, `a`/`h` in `gm_reaction` → `activator`/`inhibitor`, `dev` →
`deviation`, and `s` in Image → `state`) and the Laplacian formula comment. The
FitzHugh–Nagumo abbreviation fix no longer applies, since this version doesn't
mention that model, and I kept Turing's own letters in `tl_` (`a`, `b`, `c`,
`d`, `h`, `k`, `mu`, `nu`), because they match his 1952 paper.

- what is the reasoning behind replacing activator and inhibitor of
  FitzHugh–Nagumo? why is it the new one fits gierer-meinhardt?

Both models share the same skeleton (two diffusing substances, a self-amplifying
activator and an inhibitor that it triggers), so only the reaction formulas had
to change to turn one into the other. The new ones fit because they are the 1972
Gierer–Meinhardt equations in rescaled form: the activator boosts its own
production (`a^2`), the inhibitor suppresses that production (`/h`) and is
itself made by the activator (`a^2`), and both decay (`-a`, `-h`).

- also is there a reasoning behind setting FitzHugh–Nagumo activator-inhibitor?
  is it close to the chemical reaction turing proposed?

FitzHugh–Nagumo wasn't designed as chemistry: it is a simplified model of a
nerve impulse, where `a` is the membrane voltage that excites itself and `b` is
a slower recovery that pulls it back, which happens to be an activator-inhibitor
pair. It is close to Turing's 1952 proposal in structure rather than in
chemistry: near the steady state both reduce to the same kind of linear
two-substance system, and FitzHugh–Nagumo adds the `-a^3` term that stops the
growth, but its values can go negative, so they aren't literal concentrations.

- expand FHN GM FHN GM in comment

Done: in the header comment of `shadertoys/gierer-meinhardt/v1.glsl`, `FHN` is
now written as FitzHugh–Nagumo and `GM` as Gierer–Meinhardt. I also grouped the
four equations under "Activator" and "Inhibitor", so each pair compares the two
models for the same substance.

- for v1, is the activatorRate and inhibitorRate calculated within one
  substance? I am not sure if it's related to the FitzHugh–Nagumo shader
  kinetics, because turing instability requires at least 2 substances, is this a
  simulation?

No, they are the rates of two different substances, coupled through the reaction
terms: the growth term in `activatorRate` is divided by `inhibitor`, and
`inhibitorRate` grows with `activator * activator`, while each substance
diffuses only by its own Laplacian (`laplacian.x` or `laplacian.y`). So yes, v1
is a real two-substance Turing simulation; it uses Gierer-Meinhardt kinetics,
but FitzHugh-Nagumo has the same structure (two coupled substances `a` and `b`)
with different reaction formulas.

- for laplacian calculation, can we comment with the differential formula?

Done: the Laplacian code in `v1.glsl`, `v2.glsl` and `v3.glsl` (under
`shadertoys/gierer-meinhardt/`) now has the formula `∇²u = ∂²u/∂x² + ∂²u/∂y²` in
its comment, next to its discrete form. In v1 the comment also shows each second
derivative, `∂²u/∂x² ≈ (u(x+d) - 2u(x) + u(x-d)) / d²` with `d = 1` pixel, and
how the two add up to "4 neighbours - 4 \* centre".

- is the simulation of getting second order differntial from discrete labyrinth
  values the same way as for the laplacian value? why this kind of simulation
  use only four corners instead of 8.

Yes, the Laplacian is just the second-order differences along x and y added
together, and since each one needs only the two neighbours on its own axis, four
neighbours (the edge-sharing ones, not the corners) are enough. Using all 8 is
optional: it costs more texture reads but makes the error nearly the same in
every direction, giving rounder patterns, which is why v2 and v3 do it.

- for v1 turing, do we need a noise for reach turing instability or we can just
  start from an instable state?

You need some spatial variation, because the uniform state `a = h = 1` is
already unstable with these parameters but is still an exact equilibrium: if
every pixel is identical, the Laplacian and reactions are zero and nothing ever
grows. It doesn't have to be random noise, though: any non-uniform start that
contains unstable wavelengths, such as one small bump in the center, also works.

- does FitzHugh-Nagumo shader enfore to use the euler method where in this
  shader we use iChannel0 to get the previous state and derive the growth?

No, neither the FitzHugh-Nagumo equations nor reading the previous state from
`iChannel0` forces Euler; they only give you the current rate of change, and
Euler (`state += dt * rate`) is the simplest way to step it forward. You could
use Heun/RK4 (more texture samples or extra buffers for the intermediate stages)
or a semi-implicit scheme instead, at the cost of more code.

- I don't see words like 'concentration'/'substance' in this shader, do we
  siumulate the diffusion with one substance in v1? can we make the code more
  semantic e.g. for `vec2 c = texture(iChannel0, uv).xy;`, 'c' is not very
  meaningful to me.

No, v1 simulates two substances, the activator (`x` channel) and the inhibitor
(`y` channel), each with its own diffusion rate (`Da`, `Dh`). I renamed the
variables in `shadertoys/gierer-meinhardt/v1.glsl` without changing the math:
`c`/`s` → `concentration`, `lap` → `laplacian`, `a`/`h` →
`activator`/`inhibitor`, and `da`/`dh` → `activatorRate`/`inhibitorRate`.
