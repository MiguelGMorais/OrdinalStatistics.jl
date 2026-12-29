# The c-index

```@meta
CurrentModule = OrdinalStatistics
```

Many constructs — education, democracy, human development, business sentiment, hospital
quality — have several facets, each measured by one ordinal question. The **c-index**
(composite index) aggregates the questions' [indices](location.md) with **endogenous
weights** given by the [codual](duality.md) (Peñaloza 2012a; Peñaloza & Macedo 2012).

## Definition

For a questionnaire ``\mathcal{Q} = \{X_1, \dots, X_n\}``:

```math
w_q = \frac{\langle\upsilon^2_q\rangle^c}{\sum_{k=1}^n \langle\upsilon^2_k\rangle^c},
\qquad
\Gamma(\mathcal{Q}) = \sum_{q=1}^n w_q\, \mathcal{I}_q .
```

A question whose answers concentrate in the upper categories has a high codual and
therefore a high weight: the weighting **rewards performance**. Questions may have
different numbers of categories, because duality reduces each of them to the same
lower/upper dichotomy.

## Example: democratic development

Political and civil rights in 48 developing countries in 1979, both on 7-point scales
(Peñaloza & Macedo 2012):

```@example ci
using OrdinalStatistics
political = [7, 13, 13, 5, 8, 2, 0]
civil     = [11, 12, 17, 3, 1, 4, 0]
democracy = [political, civil]

ordinal_index.(democracy)
```

```@example ci
endogenous_weights(democracy)
```

```@example ci
composite_index(democracy)
```

## Contribution of a question

The **contribution** of question ``q`` is the change in the c-index caused by including it,
``\Delta_q\Gamma = \Gamma - \Gamma_{-q}``, where ``\Gamma_{-q}`` is the c-index recomputed
without ``q``. It has the closed form

```math
\Delta_q\Gamma = \frac{w_q}{1 - w_q}\left(\mathcal{I}_q - \Gamma\right).
```

For a question with positive weight (``0 < w_q < 1``), the contribution is positive if and
only if its index exceeds the c-index, and its magnitude grows with the weight. A question
with zero weight has zero contribution.

```@example ci
contributions(democracy)
```

!!! note "When a contribution is `NaN`"
    If a single question carries all the weight (``w_q = 1``), removing it leaves no
    positive weight, and its contribution is `NaN`.

## Ambiguous coduals

If a question's codual is ambiguous (see [Ambiguous cases](@ref)), so is the c-index. Suppose
ten people answer two questions, and everyone picks the middle category in the first one.
The error lists every tied question:

```@example ci
survey = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2]]
try
    composite_index(survey)
catch err
    showerror(stdout, err)
end
```

Compute the index both ways with the `ambiguous` keyword:

```@example ci
composite_index(survey; ambiguous = :lower), composite_index(survey; ambiguous = :upper)
```

The gap is large because the first question has weight 0 in one case and the largest weight
in the other:

```@example ci
endogenous_weights(survey; ambiguous = :lower), endogenous_weights(survey; ambiguous = :upper)
```

The theory does not favour either value, so report both.

### Several tied questions

`:lower` and `:upper` apply the same choice to every tied question. To choose question by
question, pass one pair for each tied question. Here questions 1 and 3 are tied:

```@example ci
survey3 = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2], [1, 2, 4, 2, 1]]
composite_index(survey3; ambiguous = [1 => :lower, 3 => :upper])
```

Every combination of choices gives a valid value:

```@example ci
for q1 in (:lower, :upper), q3 in (:lower, :upper)
    Γ = composite_index(survey3; ambiguous = [1 => q1, 3 => q3])
    println("question 1: ", q1, "   question 3: ", q3, "   c-index = ", round(Γ; digits = 2))
end
```

A tied question left out of the list raises the error again, and so does listing a question
that is not tied: there the isotonia rule already determines the codual.

!!! warning "Justify the choice"
    Choosing question by question makes it possible to pick the combination with the most
    convenient result. State the reason for each choice, or report the smallest and the
    largest value over all combinations.

### Example: retail sentiment

In the retail questionnaire of Peñaloza & Macedo (2012) only the fourth question is tied,
and the gap is smaller:

```@example ci
retail = [fill(0.25, 4), [0, 1, 0, 0], [0, 0, 1, 0], [0.5, 0, 0, 0.5],
          [0, 0.2, 0.8, 0], [0, 0, 0.8, 0.2], [0.2, 0, 0.8, 0], [0.1, 0.1, 0.8, 0]]
composite_index(retail; ambiguous = :lower), composite_index(retail; ambiguous = :upper)
```

## Reference

```@docs
endogenous_weights
composite_index
contributions
composite_summary
```
