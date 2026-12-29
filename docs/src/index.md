# OrdinalStatistics.jl

*Summary measures for ordinal data, such as satisfaction surveys and rating scales.*

Answers like "bad", "fair" and "good" have an order, but the distance between them is
unknown. This package describes such answers and combines several questions into a single
index from 0 to 100, with weights computed from the answers themselves.

## Installation

The package is not registered yet. Install it from GitHub (Julia 1.10 or later):

```julia
using Pkg
Pkg.add(url = "https://github.com/MiguelGMorais/OrdinalStatistics.jl")
```

## Quick start

Count the answers in each category, **from the worst to the best**, one vector per question:

```@example home
using OrdinalStatistics

speed   = [5, 10, 20, 40, 25]     # very bad, bad, fair, good, very good
price   = [30, 35, 20, 10, 5]
support = [2, 8, 30, 40, 20]

composite_summary([speed, price, support]; names = ["Speed", "Price", "Support"])
```

The [Guide](@ref) explains each column.

## Background

The package grew out of classes of the course *Pobreza e Desigualdade* (Poverty and
Inequality) at the Universidade de Brasília, and is built around the approach of
R. Peñaloza. See [Origin of the measures](@ref) for who proposed what.
