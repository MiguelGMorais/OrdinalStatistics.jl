"""
    mean_charge(d)

Mean charge: the average category position, divided by the number of categories `m`:

```math
\\bar S = \\frac{1}{m}\\sum_{j=1}^m j\\, f_j .
```

[`ordinal_index`](@ref) gives the same information on a 0–100 scale.

# Examples
```jldoctest
julia> mean_charge([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 0.54
true
```
"""
function mean_charge(d::OrdinalDistribution)
    f = frequencies(d)
    m = length(f)
    return sum(j * f[j] for j in 1:m) / m
end
mean_charge(x::AbstractVector{<:Real}) = mean_charge(OrdinalDistribution(x))

"""
    centrum(d; atol = √eps)

*Centrum*: the category nearest to `m·S̄`, where `S̄` is the [`mean_charge`](@ref).

The result is a range of positions: `c:c` for one category, or `c:c+1` when `m·S̄` is
halfway between two of them (within `atol`).

# Examples
```jldoctest
julia> centrum([0.5, 0, 0, 0, 0.5])
3:3

julia> centrum([0.5, 0, 0, 0.5])
2:3
```
"""
function centrum(d::OrdinalDistribution; atol::Real = _default_atol(d))
    y = ncategories(d) * mean_charge(d)
    fl = floor(Int, y)
    r = y - fl
    # handle y within atol of an integer from below (e.g. 2.9999999999)
    if r > 1 - atol
        return (fl + 1):(fl + 1)
    elseif abs(r - 0.5) ≤ atol
        return fl:(fl + 1)
    elseif r < 0.5
        return fl:fl
    else
        return (fl + 1):(fl + 1)
    end
end
centrum(x::AbstractVector{<:Real}; kw...) = centrum(OrdinalDistribution(x); kw...)

"""
    ordinal_index(d)

The *index* of an ordinal question: 0 if every answer is in the worst category, 100 if every
answer is in the best.

```math
\\mathcal{I} = 100\\sum_{j=1}^m \\frac{j-1}{m-1} f_j .
```

# Examples
```jldoctest
julia> ordinal_index([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 42.5
true
```
"""
function ordinal_index(d::OrdinalDistribution)
    f = frequencies(d)
    m = length(f)
    return 100 * sum((j - 1) * f[j] for j in 1:m) / (m - 1)
end
ordinal_index(x::AbstractVector{<:Real}) = ordinal_index(OrdinalDistribution(x))

"""
    index_thresholds(m::Integer)

Cut points that translate an [`ordinal_index`](@ref) back into one of the `m` categories:

```math
t_h = \\frac{100}{m-1}\\Bigl(h - \\frac12\\Bigr),\\qquad h = 1,\\dots,m-1 .
```

An index between `t_{h-1}` and `t_h` corresponds to category `h`, its [`centrum`](@ref).

# Examples
```jldoctest
julia> index_thresholds(5)
4-element Vector{Float64}:
 12.5
 37.5
 62.5
 87.5
```
"""
function index_thresholds(m::Integer)
    m ≥ 2 || throw(ArgumentError("an ordinal variable needs at least 2 categories, got $m"))
    return [100 * (h - 0.5) / (m - 1) for h in 1:(m - 1)]
end
