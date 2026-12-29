# Guide

## The data

Every function accepts a vector with the count (or share) of answers in each category,
ordered **from the worst to the best**:

```@example guide
using OrdinalStatistics
speed = [5, 10, 20, 40, 25]     # very bad, bad, fair, good, very good
nothing # hide
```

If you have one answer per person, coded `1, 2, …, m`, use [`from_responses`](@ref):

```@example guide
from_responses([4, 5, 3, 4, 2], 5)
```

Missing answers must be dropped explicitly, with `skipmissing(answers)`. Labelled answers
also work, as an ordered `CategoricalArray` from CategoricalArrays.jl.

## One question

```@example guide
ordinal_index(speed), centrum(speed), quadratic_variability(speed)
```

- The **index** says how good the answers are, from 0 (all in the worst category) to 100
  (all in the best).
- The **centrum** is the central category, here the 4th ("good"). It is a range because it
  can be a pair of neighbouring categories.
- The **variability** says how divided people are, from 0 (everyone agrees) to 1 (answers
  spread evenly).

## Several questions

The **composite index**, or *c-index*, is a weighted average of the indices. The weights
come from the answers, not from the researcher:

1. Each question is reduced to two groups, "low" and "high", that are as divided as the
   original answers. The share of the "high" group is the **codual**.
2. The weight of a question is its codual divided by the sum of all coduals.

```@example guide
price   = [30, 35, 20, 10, 5]
support = [2, 8, 30, 40, 20]
composite_summary([speed, price, support]; names = ["Speed", "Price", "Support"])
```

The **contribution** is how much the c-index changes because the question is included: a
positive value pulls it up, a negative one pulls it down.

!!! note "A large weight does not mean good answers"
    The codual depends on how the answers are spread around the question's own centrum, not
    on how high the index is. Here "Price" has the lowest index and the largest weight: its
    centrum is the 2nd category, and slightly more answers are at or above it (70 %) than at
    or below it (65 %).

## Ties

When the answers are perfectly balanced around the middle of the scale, for example when
everyone picks the middle category, the codual has two possible values and the package does
not choose for you:

```@example guide
survey = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2]]
try
    composite_index(survey)
catch err
    showerror(stdout, err)
end
```

Compute both values and report them:

```@example guide
composite_index(survey; ambiguous = :lower), composite_index(survey; ambiguous = :upper)
```

With several tied questions, you can also choose one by one, e.g.
`ambiguous = [1 => :lower, 3 => :upper]`. In that case, explain the choice.
