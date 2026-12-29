# Result of `composite_summary`; its fields are documented there.
struct CompositeSummary{T<:Real,Q<:NamedTuple}
    index::T
    questions::Vector{Q}
end

"""
    composite_summary(qs; names = 1:length(qs), ambiguous = :error, atol = √eps)

Table with the [`composite_index`](@ref) and, for each question, its [`ordinal_index`](@ref),
[`centrum`](@ref), [`codual`](@ref), weight ([`endogenous_weights`](@ref)) and contribution
([`contributions`](@ref)).

`names` labels the questions. The other arguments are those of [`endogenous_weights`](@ref).
Tied questions are marked with `*`, and a note states which codual was used.

The table shows rounded values. The returned object `r` holds the unrounded ones:

- `r.index`: the composite index;
- `r.questions`: a vector with one named tuple per question, with the fields `question`
  (its name), `index`, `centrum`, `codual`, `weight`, `contribution` and `tied`. With
  DataFrames.jl loaded, `DataFrame(r.questions)` turns it into a data frame.

# Examples
```jldoctest
julia> qs = [[7, 13, 13, 5, 8, 2, 0], [11, 12, 17, 3, 1, 4, 0]];  # democracy, 1979

julia> r = composite_summary(qs; names = ["Political", "Civil"])
Composite index (c-index): 30.55

 Question    Index   Centrum   Codual   Weight   Contribution
 Political   33.33         3   0.3618   0.5293          +3.12
 Civil       27.43         3   0.3218   0.4707          -2.78

julia> round(r.questions[1].weight, digits = 4)
0.5293
```
"""
function composite_summary(qs; names = nothing, ambiguous = :error, kw...)
    _check_questionnaire(qs)
    ds = _questionnaire(qs)
    labels = names === nothing ? collect(eachindex(ds)) : collect(names)
    length(labels) == length(ds) || throw(DimensionMismatch(
        "got $(length(labels)) names for $(length(ds)) questions"))
    coduals, ties = _resolved_coduals(ds; ambiguous, kw...)
    w = endogenous_weights(ds; ambiguous, kw...)
    Δ = contributions(ds; ambiguous, kw...)
    questions = [(question = labels[q], index = ordinal_index(ds[q]),
                  centrum = centrum(ds[q]; kw...), codual = coduals[q], weight = w[q],
                  contribution = Δ[q], tied = q in ties) for q in eachindex(ds)]
    return CompositeSummary(composite_index(ds; ambiguous, kw...), questions)
end

# Fixed number of decimals, without depending on Printf.
function _fixed(x::Real, digits::Int; plus::Bool = false)
    isnan(x) && return "NaN"
    n = round(Int, abs(x) * 10^digits)
    whole, decimals = divrem(n, 10^digits)
    sign = n == 0 ? "" : x < 0 ? "-" : plus ? "+" : ""
    return string(sign, whole, '.', lpad(decimals, digits, '0'))
end

function Base.show(io::IO, r::CompositeSummary)
    n = length(r.questions)
    print(io, "CompositeSummary(index = ", _fixed(r.index, 2), ", ", n,
          n == 1 ? " question)" : " questions)")
end

function Base.show(io::IO, ::MIME"text/plain", r::CompositeSummary)
    ties = filter(q -> q.tied, r.questions)
    mark(q) = isempty(ties) ? "" : q.tied ? "*" : " "
    category(c) = length(c) == 1 ? string(first(c)) : string(first(c), "-", last(c))
    rows = [["Question", "Index", "Centrum", "Codual" * (isempty(ties) ? "" : " "), "Weight",
             "Contribution"]]
    for q in r.questions
        push!(rows, [string(q.question), _fixed(q.index, 2), category(q.centrum),
                     _fixed(q.codual, 4) * mark(q), _fixed(q.weight, 4),
                     _fixed(q.contribution, 2; plus = true)])
    end
    widths = [maximum(row -> textwidth(row[j]), rows) for j in 1:6]
    print(io, "Composite index (c-index): ", _fixed(r.index, 2), "\n")
    for row in rows
        print(io, "\n ", rpad(row[1], widths[1]))
        for j in 2:6
            print(io, "   ", lpad(row[j], widths[j]))
        end
    end
    isempty(ties) || print(io, "\n")
    for q in ties
        lo, hi = minmax(q.codual, 1 - q.codual)
        print(io, "\n * Question ", q.question, " is tied: its codual can be ", _fixed(lo, 4),
              " or ", _fixed(hi, 4), "; ", _fixed(q.codual, 4), " was used.")
    end
end
