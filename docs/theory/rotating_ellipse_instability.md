# Rotating elliptical trap: closed-form boundary of the vortex-nucleation instability

> **FROZEN 2026-11-28.** A dated derivation record. The formulas are gated by
> `test/oracles/test_rotating_ellipse_instability.jl`; the prose and the
> comparison with experiment are not maintained.

Code: `src/analysis/rotating_ellipse_instability.jl`.
Prior art record: `docs/campaign/prior_art/rotating_ellipse_instability.md`.

## 1. What is solved, and what is not

A condensate in the trap `U = ½ω̄²[(1−ε)x² + (1+ε)y²]` rotating at `Ω` has
stationary quadrupole states (Recati, Zambelli & Stringari, PRL 86, 377 (2001)).
Sinha & Castin (PRL 87, 190402 (2001)) showed that these become dynamically
unstable against polynomial perturbations of degree 3 and higher, and that the
unstable range coincides with the range in which the ENS experiment nucleates
vortices. They give the boundary numerically.

This note gives the degree-3 boundary in closed form.

Scope, stated once: Thomas–Fermi hydrodynamics (no quantum pressure), an
axially uniform cloud, `T = 0`, and the degree-3 perturbation. It does **not**
cover the non-linear stage (how many vortices enter, and when), the sudden
switch-on of `ε` (not a stationary-state problem), finite temperature, or
corrections beyond Thomas–Fermi. Whether the closed form already exists in the
literature was not searched.

Units: `ω̄ = m = 1`.

## 2. Stationary states

With velocity potential `φ = αxy` the Bernoulli and continuity equations give
a Thomas–Fermi parabola with effective frequencies

    a = 1 − ε + α² − 2αΩ,     b = 1 + ε + α² + 2αΩ,

and the condition

    α³ + α(1 − 2Ω²) − εΩ = 0.

Eliminating `ε` with this cubic, `a = (1+α²)(1 − α/Ω)` and `b = (1+α²)(1 + α/Ω)`,
so that

    t ≡ α/Ω = (b − a)/(b + a) = (R_x² − R_y²)/(R_x² + R_y²)

is the deformation of the cloud, and the cubic reads

    ε = t[1 − (2 − t²)Ω²].

For `ε > 0` the largest root is the branch connected to the non-rotating cloud
("branch I"). The other two roots exist only for `ε < ε_c(Ω)`, with the fold at

    ε_c(Ω) = (2/Ω)·[(2Ω² − 1)/3]^{3/2}.

## 3. Linear stability on degree-3 polynomials

Linearising about the stationary state in the rotating frame,

    ∂t δφ = −δρ − w·∇δφ,
    ∂t δρ = −∇·(ρ_c ∇δφ) − w·∇δρ,        w = ((α+Ω)y, (α−Ω)x).

Polynomials of degree ≤ n are an invariant subspace, and the operator is block
triangular in the degree, so the spectrum of degree n is that of the
homogeneous block, with `ρ_c → −½(ax² + by²)`. For n = 3 this is an 8×8 matrix
whose characteristic polynomial is a quartic in `s = λ²`:

    s⁴ + c₃s³ + c₂s² + c₁s + c₀ = 0,     c₃ = 20(Ω² + 1).

Two facts make a closed form possible.

1. Every boundary of the unstable region is a root crossing `s = 0`, not a
   collision of two roots. The boundary is therefore `c₀ = 0`, and

       c₀ ∝ (Ω² − α²)·F₊(α, Ω)·F₋(α, Ω),      F₋(α, Ω) = F₊(−α, Ω).

2. In the deformation `t`, `F₊/Ω` is a quadratic in `Ω²`,

       h₅(t)Ω⁴ + h₃(t)Ω² + h₁(t) = 0,
       h₅ = 3 − 3t − 25t² + 13t³ + 19t⁴ − 3t⁵,
       h₃ = −2(1+t)(3t² − 16t + 11),      h₁ = 7 − 3t,

   whose discriminant is `20(1−t)²(9t² + 24t + 20)` — a perfect square times a
   quadratic, leaving a single radical.

## 4. Result

    inner arch (0 ≤ t ≤ t₀):   Ω² = (7 − 3t) / [(1+t)(3t² − 16t + 11) + (1−t)√(5(9t² + 24t + 20))]
    outer arch (0 ≤ t ≤ 1):    the same with t → −t
    on both:                    ε  = t[1 − (2 − t²)Ω²]

The degree-3 mode is unstable between the two arches.

| feature | value |
|---|---|
| common starting point of both arches | `(Ω, ε) = (1/√3, 0)` — the ℓ = 3 surface-mode resonance `ω₃/3` |
| inner arch returns to ε = 0 at | `t₀ = −3 + (2/3)√30`, `Ω₀ = √[(183 + 36√30)/599] ≈ 0.796675` |
| outer arch returns to ε = 0 at | `Ω = 1` (centrifugal limit) |
| nose of the inner arch | `ε = 0.109407` at `Ω = 0.645872` |
| top of the outer arch | `ε = 0.154068` at `Ω = 0.701477`; no degree-3 instability above it |

Threshold when `Ω` is ramped up at fixed `ε` (upper arm of the inner arch):

    Ω_c(ε) = 0.796675 − 0.82700 ε − 1.3286 ε² − 5.78 ε³ + …

(error 1×10⁻⁵ at ε = 0.022, 3×10⁻⁴ at ε = 0.05; use the parametric form beyond).

The "very narrow interval around 0.58" and the "broader interval starting at
0.778" of Sinha & Castin are the two arms of one curve. The narrow tongue has
width ≈ 4.3 ε³.

Near the threshold the growth rate is `γ² ≈ −c₀/c₁`, i.e.
`γ ≈ 0.85·√(Ω − Ω_c)` at ε = 0.022.

## 5. Checks made (2026-11-28)

| check | result |
|---|---|
| closed form vs eigenvalues of the 8×8 block, ε = 0.001 … 0.10 | agree to 6 digits (the gated oracle repeats this to 1×10⁻⁸) |
| Sinha–Castin, ε = 0.022 | 0.777768 vs their 0.778 |
| 3D cloud, ω_z/ω̄ = 0.06 | 0.777762 (shift 6×10⁻⁶); spherical trap 0.7771 |
| degrees 4–9 below the degree-3 threshold, ε = 0.022 | one tongue, degree 6, Ω ∈ [0.7239, 0.7251], growth ≤ 0.0026 ω̄ |
| overcritical branch up to the fold, degrees 3–6 | stable |

## 6. Comparison with the ENS data

Values quoted from the arXiv HTML renderings of Madison *et al.* (PRL 86, 4443)
and Sinha & Castin; check against the published text before citing.

| observable | prediction | reported |
|---|---|---|
| Ω ramp, ε = 0.025 ± 0.005: first vortices | 0.7751 ∓ 0.0045 | 0.77 (as quoted by Sinha & Castin); 0.75 (Madison *et al.*, normalised by 195 Hz) |
| ε ramp at Ω̃ = 0.75: departure from the branch | ε_c = 0.0227 | 0.023 |
| ε ramp, ε ≤ 0.032: window with vortices | 0.707 < Ω̃ < 0.761 | 0.71 – 0.77 |

Sizes of the systematics on the threshold, largest first:

1. **Frequency normalisation.** The measured mean frequency is 195 ± 1 Hz, the
   value that fits the stationary branches is 200 Hz. That 2.5 % is about 0.02
   in Ω̃ — the size of the difference between the two reported thresholds.
2. **Anisotropy.** ±0.005 in ε is ∓0.0045 in Ω̃.
3. **Finite growth time.** An e-folding time of 13 ms is reached 0.005 above
   threshold (ω̄/2π = 200 Hz), so a ramp lasting hundreds of ms overshoots by
   less than that.
4. **Axial structure.** Below 10⁻⁵ for the ENS aspect ratio.

Not quantified here: finite temperature, and corrections beyond Thomas–Fermi.
