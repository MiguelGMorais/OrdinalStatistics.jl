"""
    AmbiguousDualError(d)
    AmbiguousDualError(ds, questions)

Thrown when the answers are perfectly balanced around the middle of the scale, so that the
[`codual`](@ref) has two possible values. For a questionnaire, the field `questions` holds
the positions of all unresolved tied questions.

Use the keyword `ambiguous` to choose; see [`endogenous_weights`](@ref).
"""
struct AmbiguousDualError <: Exception
    distributions::Vector{OrdinalDistribution}
    questions::Vector{Int}   # positions in the questionnaire; empty for a single distribution
end
AmbiguousDualError(d::OrdinalDistribution) = AmbiguousDualError([d], Int[])

function Base.showerror(io::IO, e::AmbiguousDualError)
    print(io, "AmbiguousDualError: the isotonia rule cannot choose the codual, because the ",
          "answers are tied around the centrum:")
    for (i, d) in enumerate(e.distributions)
        lo, hi = round.(_fundamental_roots(d); digits = 4)
        label = isempty(e.questions) ? "" : "question $(e.questions[i]): "
        print(io, "\n  ", label, "the codual can be ", lo, " or ", hi, ", for ", d)
    end
    print(io, "\nBoth values are valid. Compute the result with `ambiguous = :lower` ",
          "(smaller codual) and with `ambiguous = :upper` (larger codual), and report both.")
    isempty(e.questions) || print(io, "\nTo choose question by question, pass one pair for ",
          "each tied question, e.g. `ambiguous = [", first(e.questions), " => :lower, ...]`.")
end

# Roots d₋ ≤ d₊ of the fundamental equation d² − d + υ²/4 = 0.
function _fundamental_roots(d::OrdinalDistribution)
    s = sqrt(max(zero(eltype(frequencies(d))), 1 - quadratic_variability(d)))
    return (1 - s) / 2, (1 + s) / 2
end

# Isotonia rule. Returns :lower if the lower dual category is the heavier one (dual = d₊),
# :upper if the upper one is (dual = d₋), or :ambiguous.
#
# With centrum c:c′ (c′ = c, or c′ = c + 1 for a pair centrum), compare the mass
# Σ_{j≤c} fⱼ with Σ_{j≥c′} fⱼ; on a tie, compare the number of categories c with m − c′ + 1.
function _isotonia(d::OrdinalDistribution, atol::Real)
    f = frequencies(d)
    m = length(f)
    cr = centrum(d; atol)
    c, c′ = first(cr), last(cr)
    below = sum(@view f[1:c])
    above = sum(@view f[c′:m])
    below > above + atol && return :lower
    above > below + atol && return :upper
    nbelow, nabove = c, m - c′ + 1
    nabove > nbelow && return :lower   # the centrum is in the lower part of the scale
    nbelow > nabove && return :upper
    return :ambiguous
end

# With υ² = 1 both roots equal ½, so a tie leaves nothing to choose.
function _is_ambiguous(d::OrdinalDistribution; atol::Real = _default_atol(d))
    d₋, d₊ = _fundamental_roots(d)
    return d₊ - d₋ > atol && _isotonia(d, atol) === :ambiguous
end

"""
    dual(d; ambiguous = :error, atol = √eps)

Reduce the answers to two groups, "low" and "high", with the same
[`quadratic_variability`](@ref) `υ²` as the original answers. The *dual* is the share of the
"low" group, and the [`codual`](@ref) is the share of the "high" group.

The two shares are the roots of `d² - d + υ²/4 = 0`:

```math
d_\\pm = \\frac{1 \\pm \\sqrt{1-\\upsilon^2}}{2} .
```

The larger share goes to the side of the [`centrum`](@ref) with more answers, counting the
centrum on both sides (*isotonia* rule). If the sides tie, it goes to the side with fewer
categories: when everyone picks the 4th of 5 categories, the "high" group gets everything.

If that also ties, both assignments are possible. Then `ambiguous = :error` throws an
[`AmbiguousDualError`](@ref), `:lower` takes the smaller codual and `:upper` the larger one.
`atol` is the tolerance for ties.

# Examples
```jldoctest
julia> round(dual([0.1, 0.5, 0.1, 0.2, 0.1]), digits = 4)
0.6936
```
"""
function dual(d::OrdinalDistribution; ambiguous::Symbol = :error, atol::Real = _default_atol(d))
    ambiguous in (:error, :lower, :upper) ||
        throw(ArgumentError("`ambiguous` must be :error, :lower or :upper, got :$ambiguous"))
    dm, dp = _fundamental_roots(d)
    side = _isotonia(d, atol)
    if side === :ambiguous
        _is_ambiguous(d; atol) || return dp
        ambiguous === :error && throw(AmbiguousDualError(d))
        side = ambiguous
    end
    return side === :lower ? dp : dm
end
dual(x::AbstractVector{<:Real}; kw...) = dual(OrdinalDistribution(x); kw...)

"""
    codual(d; ambiguous = :error, atol = √eps)

Share of the "high" group when the answers are reduced to "low" and "high": `1 - dual(d)`.
See [`dual`](@ref) for the definition and the keywords.

# Examples
```jldoctest
julia> round(codual([0.25, 0, 0, 0, 0.75]), digits = 4)
0.8644

julia> round(codual([0.5, 0, 0, 0.5]; ambiguous = :upper), digits = 4)
0.7887
```
"""
codual(d::OrdinalDistribution; kw...) = 1 - dual(d; kw...)
codual(x::AbstractVector{<:Real}; kw...) = codual(OrdinalDistribution(x); kw...)
