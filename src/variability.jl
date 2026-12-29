"""
    modal_variability(d)

Share of answers outside the most frequent category, rescaled to `[0, 1]`:

```math
\\upsilon^\\infty = \\frac{m}{m-1}\\Bigl(1 - \\max_j f_j\\Bigr).
```

It ignores how the other answers are spread; prefer [`quadratic_variability`](@ref).

# Examples
```jldoctest
julia> modal_variability([0.02, 0.10, 0.70, 0.18]) ≈ 0.4
true
```
"""
function modal_variability(d::OrdinalDistribution)
    f = frequencies(d)
    m = length(f)
    return m / (m - 1) * (1 - maximum(f))
end
modal_variability(x::AbstractVector{<:Real}) = modal_variability(OrdinalDistribution(x))

"""
    quadratic_variability(d)

Normalized Gini–Simpson index, also known as the index of qualitative variation:

```math
\\upsilon^2 = \\frac{m}{m-1}\\Bigl(1 - \\sum_{j=1}^m f_j^2\\Bigr).
```

It is 0 when everyone gives the same answer and 1 when the answers are spread evenly.

# Examples
```jldoctest
julia> round(quadratic_variability([0.02, 0.10, 0.70, 0.18]), digits = 4)
0.6229
```
"""
function quadratic_variability(d::OrdinalDistribution)
    f = frequencies(d)
    m = length(f)
    return m / (m - 1) * (1 - sum(abs2, f))
end
quadratic_variability(x::AbstractVector{<:Real}) = quadratic_variability(OrdinalDistribution(x))

"""
    tsallis_variability(d, θ::Real)

Tsallis (Havrda–Charvát) entropy of order `θ > 1`, divided by its maximum:

```math
\\upsilon^\\theta = \\frac{1 - \\sum_{j=1}^m f_j^\\theta}{1 - m^{1-\\theta}} .
```

`θ = 2` gives [`quadratic_variability`](@ref). See also [`renyi_variability`](@ref).

# Examples
```jldoctest
julia> d = OrdinalDistribution([0.1, 0.5, 0.1, 0.2, 0.1]);

julia> tsallis_variability(d, 2) ≈ quadratic_variability(d)
true
```
"""
function tsallis_variability(d::OrdinalDistribution, θ::Real)
    (θ > 1 && isfinite(θ)) || throw(DomainError(θ, "the order θ must be finite and greater than 1"))
    f = frequencies(d)
    m = length(f)
    return (1 - sum(fj^θ for fj in f)) / (1 - float(m)^(1 - θ))
end
tsallis_variability(x::AbstractVector{<:Real}, θ::Real) = tsallis_variability(OrdinalDistribution(x), θ)

"""
    renyi_variability(d, θ::Real)

Rényi entropy of order `θ > 1`, divided by its maximum:

```math
\\frac{\\ln \\sum_{j=1}^m f_j^\\theta}{(1-\\theta)\\ln m} .
```

It approaches [`normalized_entropy`](@ref) as `θ` approaches 1. It ranks distributions with
the same `m` as [`tsallis_variability`](@ref) does, but with different values.

# Examples
```jldoctest
julia> round(renyi_variability([0.02, 0.10, 0.70, 0.18], 2), digits = 4)
0.4542
```
"""
function renyi_variability(d::OrdinalDistribution, θ::Real)
    (θ > 1 && isfinite(θ)) || throw(DomainError(θ, "the order θ must be finite and greater than 1"))
    f = frequencies(d)
    # log(1/s) rather than -log(s), so that a unanimous answer gives 0.0 and not -0.0
    return log(1 / sum(fj^θ for fj in f)) / ((θ - 1) * log(length(f)))
end
renyi_variability(x::AbstractVector{<:Real}, θ::Real) = renyi_variability(OrdinalDistribution(x), θ)

"""
    normalized_entropy(d)

Shannon entropy divided by its maximum, with `0 ln 0 = 0`:

```math
\\varepsilon = -\\frac{1}{\\ln m}\\sum_{j=1}^m f_j \\ln f_j .
```

# Examples
```jldoctest
julia> round(normalized_entropy([0.02, 0.10, 0.70, 0.18]), digits = 4)
0.6253
```
"""
function normalized_entropy(d::OrdinalDistribution)
    f = frequencies(d)
    E = -sum(fj > 0 ? fj * log(fj) : zero(fj) for fj in f)
    return E / log(length(f))
end
normalized_entropy(x::AbstractVector{<:Real}) = normalized_entropy(OrdinalDistribution(x))
