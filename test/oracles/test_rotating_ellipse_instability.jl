# test/oracles/test_rotating_ellipse_instability.jl
#
# Oracle for the closed-form degree-3 instability boundary of the stationary
# quadrupole state in a rotating elliptical trap
# (`src/analysis/rotating_ellipse_instability.jl`).
#
# The closed form is the FAST statement. The REFERENCE statement below is
# deliberately dumb and shares nothing with it: it builds the linearised
# Thomas–Fermi hydrodynamic operator on homogeneous polynomials of degree n by
# brute-force polynomial algebra, and reads stability off its eigenvalues.
#
#     ∂t δφ = −δρ − w·∇δφ
#     ∂t δρ =  ∇·(Q ∇δφ) − w·∇δρ
#     w = ((α+Ω) y, (α−Ω) x),   Q = ½(a x² + b y²),
#     a = 1−ε+α²−2αΩ,  b = 1+ε+α²+2αΩ.
#
# Evidence type: A (the closed form agrees with the linear operator it was
# derived from) plus two external anchors — Stringari's ω_ℓ = √ℓ surface mode
# (the 1/√3 endpoint) and the Sinha–Castin threshold 0.778 at ε = 0.022.
# It is NOT a statement about the GP propagator.

using Test
using LinearAlgebra
using SpinorBEC

# ---- reference: polynomials in (x, y) as Dict{(i,j) => coeff} ---------------
const _Poly = Dict{Tuple{Int, Int}, Float64}
_padd!(p::_Poly, k, v) = (p[k]=get(p, k, 0.0) + v; p)
function _pmul(p::_Poly, q::_Poly)
    r = _Poly()
    for (k1, v1) in p, (k2, v2) in q
        _padd!(r, (k1[1] + k2[1], k1[2] + k2[2]), v1 * v2)
    end
    r
end
function _pdiff(p::_Poly, axis::Int)
    r = _Poly()
    for ((i, j), v) in p
        e = axis == 1 ? i : j
        e == 0 && continue
        _padd!(r, axis == 1 ? (i - 1, j) : (i, j - 1), v * e)
    end
    r
end
function _psum(ps::_Poly...)
    r = _Poly()
    for p in ps, (k, v) in p
        _padd!(r, k, v)
    end
    r
end
_pscale(p::_Poly, c) = _Poly(k => c * v for (k, v) in p)

"Linearised operator on (δφ, δρ) ∈ homogeneous degree-n polynomials."
function _reference_operator(n::Int, Ω, ε, α; qscale=1.0)
    a = 1 - ε + α^2 - 2α * Ω
    b = 1 + ε + α^2 + 2α * Ω
    basis = [(n - j, j) for j in 0:n]
    idx = Dict(k => i for (i, k) in enumerate(basis))
    N = n + 1
    wx = _Poly((0, 1) => α + Ω)
    wy = _Poly((1, 0) => α - Ω)
    Q = _Poly((2, 0) => qscale * a / 2, (0, 2) => qscale * b / 2)
    adv(f) = _psum(_pmul(wx, _pdiff(f, 1)), _pmul(wy, _pdiff(f, 2)))
    lap(f) = _psum(_pdiff(_pmul(Q, _pdiff(f, 1)), 1), _pdiff(_pmul(Q, _pdiff(f, 2)), 2))
    M = zeros(2N, 2N)
    put!(rowoff, col, p) =
        for (k, v) in p
            M[rowoff + idx[k], col] += v
        end
    for (j, k) in enumerate(basis)
        m = _Poly(k => 1.0)
        put!(0, j, _pscale(adv(m), -1.0))       # δφ = m → ∂t δφ
        put!(N, j, lap(m))                      # δφ = m → ∂t δρ
        put!(0, N + j, _pscale(m, -1.0))        # δρ = m → ∂t δφ
        put!(N, N + j, _pscale(adv(m), -1.0))   # δρ = m → ∂t δρ
    end
    M
end

_reference_growth(n, Ω, ε, α; kw...) =
    maximum(real, eigvals(_reference_operator(n, Ω, ε, α; kw...)))

"First Ω in (lo, hi) at which the reference operator on the connected branch goes unstable."
function _reference_threshold(ε; lo, hi, n=3)
    unstable(Ω) = _reference_growth(n, Ω, ε, rotating_ellipse_stationary_alphas(Ω, ε)[end]) > 1e-7
    @assert !unstable(lo) && unstable(hi)
    for _ in 1:60
        mid = (lo + hi) / 2
        unstable(mid) ? (hi = mid) : (lo = mid)
    end
    (lo + hi) / 2
end

@testset "rotating ellipse: closed-form instability boundary" begin
    @testset "stationary states solve the cubic" begin
        for (Ω, ε) in ((0.3, 0.02), (0.75, 0.01), (0.9, 0.05))
            for α in rotating_ellipse_stationary_alphas(Ω, ε)
                @test abs(α^3 + α * (1 - 2Ω^2) - ε * Ω) < 1e-12
            end
        end
        @test length(rotating_ellipse_stationary_alphas(0.60, 0.02)) == 1
        @test length(rotating_ellipse_stationary_alphas(0.80, 0.02)) == 3
        # the fold is where three roots become one
        Ω = 0.75
        εc = rotating_ellipse_fold_anisotropy(Ω)
        @test length(rotating_ellipse_stationary_alphas(Ω, 0.99εc)) == 3
        @test length(rotating_ellipse_stationary_alphas(Ω, 1.01εc)) == 1
        @test rotating_ellipse_fold_anisotropy(0.70) == 0.0
    end

    @testset "reference operator is alive: quadrupole of the isotropic cloud" begin
        # Stringari: surface mode ℓ has ω = √ℓ; in the frame rotating at Ω the
        # degree-n block carries ±√n − mΩ … only the lab-frame value is pinned
        # here, at Ω = 0, where the degree-2 block must contain ±i√2.
        ev = eigvals(_reference_operator(2, 0.0, 0.0, 0.0))
        @test minimum(abs.(abs.(imag.(ev)) .- sqrt(2))) < 1e-10
        @test maximum(abs.(real.(ev))) < 1e-10
    end

    @testset "closed form ≡ reference eigenproblem (threshold of the broad region)" begin
        for ε in (0.005, 0.022, 0.05, 0.10)
            fast = rotating_ellipse_instability_threshold(ε)
            ref = _reference_threshold(ε; lo=fast - 0.03, hi=fast + 0.03)
            @test fast ≈ ref atol = 1e-8
        end
    end

    @testset "both arches bound the unstable region" begin
        # A point just inside the region is unstable in the reference, a point
        # just outside is not — on both arches and both sides.
        probe(Ω, ε) = _reference_growth(3, Ω, ε, rotating_ellipse_stationary_alphas(Ω, ε)[end])
        for (arch, t, inward) in ((:inner, 0.62, +1), (:outer, 0.95, -1), (:outer, 0.30, +1))
            Ω, ε = rotating_ellipse_instability_boundary(t; arch)
            @test probe(Ω + inward * 2e-3, ε) > 1e-3
            @test probe(Ω - inward * 2e-3, ε) < 1e-9
        end
        # above the outer arch's top (ε ≈ 0.154) the degree-3 block is stable everywhere
        @test all(probe(Ω, 0.18) < 1e-9 for Ω in 0.45:0.01:0.80)
    end

    @testset "external anchors" begin
        # Both arches leave ε = 0 at the ℓ = 3 Landau resonance Ω = ω_3/3 = 1/√3.
        @test rotating_ellipse_instability_boundary(0.0; arch=:inner)[1] ≈ 1 / sqrt(3)
        @test rotating_ellipse_instability_boundary(0.0; arch=:outer)[1] ≈ 1 / sqrt(3)
        # … and return to it at Ω₀ (inner) and at the centrifugal limit Ω = 1 (outer).
        Ω0, ε0 = rotating_ellipse_instability_boundary(ROTATING_ELLIPSE_T0; arch=:inner)
        @test Ω0 ≈ ROTATING_ELLIPSE_OMEGA0 atol = 1e-12
        @test abs(ε0) < 1e-12
        @test ROTATING_ELLIPSE_OMEGA0 ≈ 0.79667518690 atol = 1e-10
        Ω1, ε1 = rotating_ellipse_instability_boundary(1.0; arch=:outer)
        @test Ω1 ≈ 1.0 && abs(ε1) < 1e-12
        # Sinha & Castin, PRL 87, 190402: instability "starting at Ω = 0.778 ω⊥" for ε = 0.022.
        @test rotating_ellipse_instability_threshold(0.022) ≈ 0.778 atol = 5e-4
        # Madison et al., PRL 86, 4443: the ε ramp at Ω̃ = 0.75 leaves the branch at ε_c = 0.023.
        @test rotating_ellipse_fold_anisotropy(0.75) ≈ 0.023 atol = 1e-3
        # no threshold above the nose of the inner arch
        @test isnan(rotating_ellipse_instability_threshold(0.12))
        @test_throws DomainError rotating_ellipse_instability_boundary(0.7; arch=:inner)
    end

    @testset "mutation: the gate can fail" begin
        # A wrong coefficient in the closed form must be caught by the reference.
        # (7 − 3t) → (7 − 2t) in the numerator of the inner arch:
        mutant(t) = begin
            W = (7 - 2t) / ((1 + t) * (3t^2 - 16t + 11) + (1 - t) * sqrt(5 * (9t^2 + 24t + 20)))
            (sqrt(W), t * (1 - (2 - t^2) * W))
        end
        Ωm, εm = mutant(0.62)
        g_lo = _reference_growth(
            3, Ωm - 2e-3, εm, rotating_ellipse_stationary_alphas(Ωm - 2e-3, εm)[end]
        )
        g_hi = _reference_growth(
            3, Ωm + 2e-3, εm, rotating_ellipse_stationary_alphas(Ωm + 2e-3, εm)[end]
        )
        # a true boundary point separates stable from unstable; the mutant does not
        @test !(g_lo < 1e-9 && g_hi > 1e-3)
        # … and the reference is not inert either: doubling the density-gradient
        # factor in ∇·(Q∇δφ) removes the instability the closed form predicts.
        Ωt = rotating_ellipse_instability_threshold(0.022)
        αt = rotating_ellipse_stationary_alphas(Ωt + 0.01, 0.022)[end]
        @test _reference_growth(3, Ωt + 0.01, 0.022, αt) > 1e-3
        @test _reference_growth(3, Ωt + 0.01, 0.022, αt; qscale=2.0) < 1e-9
    end
end
