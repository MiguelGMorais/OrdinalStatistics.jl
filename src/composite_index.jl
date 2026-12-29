_questionnaire(qs) = [OrdinalDistribution(q) for q in qs]

function _check_questionnaire(qs)
    isempty(qs) && throw(ArgumentError("the questionnaire must contain at least one question"))
    return nothing
end

# Value of `ambiguous` for each question, given the positions `ties` of the tied ones.
function _root_choices(ambiguous::Symbol, ds, ties)
    ambiguous === :error && !isempty(ties) && throw(AmbiguousDualError(ds[ties], ties))
    return fill(ambiguous, length(ds))
end

function _root_choices(ambiguous, ds, ties)
    choices = fill(:error, length(ds))
    for p in ambiguous
        p isa Pair{<:Integer,Symbol} && last(p) in (:lower, :upper) || throw(ArgumentError(
            "`ambiguous` must be a symbol or a collection of pairs " *
            "`question => :lower` or `question => :upper`, got the entry $(repr(p))"))
        q, side = p
        q in eachindex(ds) ||
            throw(ArgumentError("there is no question $q; the questionnaire has $(length(ds))"))
        q in ties || throw(ArgumentError(
            "question $q is not tied: the isotonia rule already determines its codual"))
        choices[q] === :error || throw(ArgumentError("question $q appears twice in `ambiguous`"))
        choices[q] = side
    end
    missed = filter(q -> choices[q] === :error, ties)
    isempty(missed) || throw(AmbiguousDualError(ds[missed], missed))
    return choices
end

# Codual of each question, and the positions of the tied ones.
function _resolved_coduals(ds; ambiguous = :error, kw...)
    ties = findall(d -> _is_ambiguous(d; kw...), ds)
    choices = _root_choices(ambiguous, ds, ties)
    return [codual(d; ambiguous = side, kw...) for (d, side) in zip(ds, choices)], ties
end

"""
    endogenous_weights(qs; ambiguous = :error, atol = √eps)

Weight of each question in the [`composite_index`](@ref): its [`codual`](@ref) divided by the
sum of all coduals.

`qs` is a collection of frequency vectors or [`OrdinalDistribution`](@ref)s, one per question.
The questions may have different numbers of categories. If every codual is zero, the weights
are undefined and a `DomainError` is thrown.

`ambiguous` says what to do with questions whose [`codual`](@ref) is ambiguous (tied):

- `:error` throws an [`AmbiguousDualError`](@ref) listing every tied question;
- `:lower` or `:upper` takes the smaller or the larger codual for **all** tied questions;
- pairs such as `[1 => :lower, 3 => :upper]` (or a `Dict`) choose **question by question**.
  Every tied question must be listed, and only tied questions may be.

`atol` is the tolerance for ties, as in [`codual`](@ref).

# Examples
```jldoctest
julia> qs = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2], [1, 2, 4, 2, 1]];  # questions 1 and 3 tie

julia> round.(endogenous_weights(qs; ambiguous = [1 => :lower, 3 => :upper]), digits = 4)
3-element Vector{Float64}:
 0.0
 0.3366
 0.6634
```
"""
function endogenous_weights(qs; kw...)
    _check_questionnaire(qs)
    c, _ = _resolved_coduals(_questionnaire(qs); kw...)
    s = sum(c)
    s > 0 || throw(DomainError(c, "all coduals are zero; the endogenous weights are undefined"))
    return c ./ s
end

"""
    composite_index(qs; ambiguous = :error, atol = √eps)

Composite index (*c-index*) of several ordinal questions, from 0 to 100: the average of their
[`ordinal_index`](@ref)es `ℐ_q`, weighted by their [`endogenous_weights`](@ref) `w_q`:

```math
\\Gamma = \\sum_q w_q\\,\\mathcal{I}_q .
```

The arguments are those of [`endogenous_weights`](@ref).

# Examples
```jldoctest
julia> qs = [[7, 13, 13, 5, 8, 2, 0], [11, 12, 17, 3, 1, 4, 0]];  # democracy, 1979

julia> round(composite_index(qs), digits = 2)
30.55
```
"""
function composite_index(qs; kw...)
    ds = _questionnaire(qs)
    w = endogenous_weights(ds; kw...)
    return sum(w .* ordinal_index.(ds))
end

"""
    contributions(qs; ambiguous = :error, atol = √eps)

Contribution of each question to the [`composite_index`](@ref) `Γ`: the c-index with the
question minus the c-index without it.

```math
\\Delta_q = \\frac{w_q}{1 - w_q}\\bigl(\\mathcal{I}_q - \\Gamma\\bigr).
```

An entry is `NaN` when a single question has all the weight. The arguments are those of
[`endogenous_weights`](@ref).
"""
function contributions(qs; kw...)
    ds = _questionnaire(qs)
    w = endogenous_weights(ds; kw...)
    idx = ordinal_index.(ds)
    Γ = sum(w .* idx)
    return [wq == 1 ? oftype(Γ, NaN) : wq / (1 - wq) * (iq - Γ) for (wq, iq) in zip(w, idx)]
end
