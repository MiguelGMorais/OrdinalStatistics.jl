"""
    OrdinalStatistics

Summary measures for ordinal data and a composite index of several ordinal questions, built
around the approach of R. Peñaloza.

In the formulas below, a question has `m` categories ordered from the worst to the best, and
`f_j` is the share of answers in category `j`.
"""
module OrdinalStatistics

import StatsAPI
using StatsAPI: nobs

export OrdinalDistribution, from_responses, frequencies, ncategories, nobs
export mean_charge, centrum, ordinal_index, index_thresholds
export modal_variability, quadratic_variability, tsallis_variability, renyi_variability
export normalized_entropy
export AmbiguousDualError, dual, codual
export endogenous_weights, composite_index, contributions, composite_summary

include("types.jl")
include("location.jl")
include("variability.jl")
include("duality.jl")
include("composite_index.jl")
include("summary.jl")

end
