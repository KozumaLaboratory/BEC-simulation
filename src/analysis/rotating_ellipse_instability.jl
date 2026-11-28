# --- Rotating elliptical trap: stationary quadrupole state and its dynamic instability ---
#
# Closed-form Thomas–Fermi hydrodynamics of a condensate in a trap
#
#     U = ½ ω̄² [(1−ε) x² + (1+ε) y²]            (units ω̄ = m = 1 below)
#
# rotating at Ω. Derivation, checks and scope: `docs/theory/rotating_ellipse_instability.md`.
#
# The stationary states are the irrotational quadrupole flows φ = α x y
# (Recati, Zambelli & Stringari, PRL 86, 377 (2001)); their dynamic instability
# against polynomial perturbations is the vortex-nucleation mechanism of
# Sinha & Castin, PRL 87, 190402 (2001). The degree-3 instability boundary is
# expressed here in closed form in the cloud deformation t = α/Ω.
#
# Scope: Thomas–Fermi hydrodynamics, axially uniform (2D) cloud, T = 0, and the
# degree-3 perturbation only. Higher degrees have narrow, slowly growing tongues
# that this file does not describe.

export rotating_ellipse_stationary_alphas, rotating_ellipse_fold_anisotropy,
    rotating_ellipse_instability_boundary, rotating_ellipse_instability_threshold,
    ROTATING_ELLIPSE_T0, ROTATING_ELLIPSE_OMEGA0

"""
    rotating_ellipse_stationary_alphas(Ω, ε) → Vector{Float64}

Real roots α (ascending) of the stationary-state condition

    α³ + α(1 − 2Ω²) − εΩ = 0

for the quadrupole velocity potential `φ = α x y` in the trap
`U = ½[(1−ε)x² + (1+ε)y²]` rotating at `Ω` (units of the mean transverse
frequency). For `ε > 0` the largest root is the branch connected to the
non-rotating cloud (`α → εΩ` as `Ω → 0`); the two smaller roots exist only
above the fold [`rotating_ellipse_fold_anisotropy`](@ref).
"""
function rotating_ellipse_stationary_alphas(Ω::Real, ε::Real)
    p = 1 - 2 * Ω^2
    q = -ε * Ω
    disc = -(4 * p^3 + 27 * q^2)
    if disc > 0
        m = 2 * sqrt(-p / 3)
        θ = acos(clamp(3 * q / (p * m), -1.0, 1.0)) / 3
        return sort!([m * cos(θ - 2π * k / 3) for k in 0:2])
    end
    s = sqrt(q^2 / 4 + p^3 / 27)
    return [cbrt(-q / 2 + s) + cbrt(-q / 2 - s)]
end

"""
    rotating_ellipse_fold_anisotropy(Ω) → Float64

Anisotropy `ε_c(Ω) = (2/Ω)·[(2Ω² − 1)/3]^{3/2}` at which the two overcritical
stationary roots merge (zero for `Ω ≤ 1/√2`). Ramping `ε` up at fixed `Ω`
follows a stationary state only while `ε < ε_c(Ω)`.
"""
function rotating_ellipse_fold_anisotropy(Ω::Real)
    x = (2 * Ω^2 - 1) / 3
    return x <= 0 ? 0.0 : (2 / Ω) * x^1.5
end

# Shared radical of both boundary arches: the Ω²-quadratic's discriminant is
# 20(1−t)²(9t²+24t+20), a perfect square times this.
_rotating_ellipse_radical(t) = sqrt(5 * (9 * t^2 + 24 * t + 20))

"""
    rotating_ellipse_instability_boundary(t; arch=:inner) → (Ω, ε)

Point of the degree-3 dynamic-instability boundary of the stationary quadrupole
state, parametrised by the cloud deformation `t = α/Ω = (R_x² − R_y²)/(R_x² + R_y²)`:

    inner arch (0 ≤ t ≤ t₀):  Ω² = (7 − 3t) / [(1+t)(3t² − 16t + 11) + (1−t)·√(5(9t² + 24t + 20))]
    outer arch (0 ≤ t ≤ 1):   the same expression with t → −t
    both:                     ε  = t·[1 − (2 − t²)Ω²]

The unstable region lies between the two arches. Both start at `(1/√3, 0)`; the
inner arch returns to `ε = 0` at [`ROTATING_ELLIPSE_OMEGA0`](@ref) and the outer
one at `Ω = 1`.
"""
function rotating_ellipse_instability_boundary(t::Real; arch::Symbol=:inner)
    s = if arch === :inner
        1.0
    elseif arch === :outer
        -1.0
    else
        throw(ArgumentError("arch must be :inner or :outer, got $(repr(arch))"))
    end
    tmax = arch === :inner ? ROTATING_ELLIPSE_T0 : 1.0
    0 <= t <= tmax + 1e-12 ||
        throw(DomainError(t, "deformation outside the $(arch) arch, 0 ≤ t ≤ $(tmax)"))
    u = s * t
    W = (7 - 3u) / ((1 + u) * (3u^2 - 16u + 11) + (1 - u) * _rotating_ellipse_radical(u))
    return (sqrt(W), t * (1 - (2 - t^2) * W))
end

"Deformation at which the inner arch returns to ε = 0: the root of 3t² + 18t − 13."
const ROTATING_ELLIPSE_T0 = -3 + 2 * sqrt(30) / 3

"ε → 0 limit of the upper instability threshold, √[(183 + 36√30)/599] ≈ 0.79668."
const ROTATING_ELLIPSE_OMEGA0 = sqrt((183 + 36 * sqrt(30)) / 599)

"""
    rotating_ellipse_instability_threshold(ε) → Float64

Rotation frequency at which the branch connected to the non-rotating cloud
first meets the broad degree-3 instability when `Ω` is ramped up at fixed
anisotropy `ε` (the upper arm of the inner arch). Solved from the closed-form
parametrisation by bisection in the deformation.

Returns `NaN` above the arch's nose (`ε ≳ 0.1094`), where the narrow tongue
from `1/√3` and the broad region have merged and no such threshold exists.
"""
function rotating_ellipse_instability_threshold(ε::Real)
    ε >= 0 || throw(DomainError(ε, "anisotropy must be non-negative"))
    eps_of(t) = rotating_ellipse_instability_boundary(t; arch=:inner)[2]
    # Nose of the arch by golden-section search: ε(t) is unimodal on [0, t₀].
    a, b = 0.0, ROTATING_ELLIPSE_T0
    g = (sqrt(5) - 1) / 2
    for _ in 1:200
        c, d = b - g * (b - a), a + g * (b - a)
        eps_of(c) > eps_of(d) ? (b = d) : (a = c)
    end
    tnose = (a + b) / 2
    ε > eps_of(tnose) && return NaN
    lo, hi = tnose, ROTATING_ELLIPSE_T0          # ε decreases from the nose to t₀
    for _ in 1:200
        mid = (lo + hi) / 2
        eps_of(mid) > ε ? (lo = mid) : (hi = mid)
    end
    return rotating_ellipse_instability_boundary((lo + hi) / 2; arch=:inner)[1]
end
