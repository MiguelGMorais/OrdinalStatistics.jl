using OrdinalStatistics
using Test
using CategoricalArrays

# Example data; the expected results below were checked by hand.
const EDUCATION = [
    [0, 0, 0, 1, 0],             # literacy
    [0, 1, 0, 0, 0],             # numeracy
    [0.5, 0, 0.5, 0, 0],         # sociality
    [0.25, 0, 0, 0, 0.75],       # learning
    [0.1, 0.5, 0.1, 0.2, 0.1],   # physical activities
    [0.1, 0.6, 0.3, 0, 0],       # science
    [0.3, 0.5, 0.1, 0.1, 0],     # practical reason
]
const POLITICAL = [7, 13, 13, 5, 8, 2, 0]
const CIVIL = [11, 12, 17, 3, 1, 4, 0]

@testset "OrdinalStatistics.jl" begin
    @testset "OrdinalDistribution" begin
        d = OrdinalDistribution(POLITICAL)
        @test ncategories(d) == 7
        @test nobs(d) == 48
        # `nobs` is StatsAPI's shared function, so it cannot clash with StatsBase's
        @test nobs === OrdinalStatistics.StatsAPI.nobs
        @test sum(frequencies(d)) ≈ 1
        @test frequencies(d) ≈ POLITICAL ./ 48
        r = OrdinalDistribution([0.2, 0.3, 0.5])
        @test nobs(r) === nothing
        @test frequencies(OrdinalDistribution([2.0, 3.0, 5.0])) ≈ frequencies(r)
        @test OrdinalDistribution(d) === d
        @test_throws ArgumentError OrdinalDistribution([1.0])
        @test_throws ArgumentError OrdinalDistribution([0, 0, 0])
        @test_throws ArgumentError OrdinalDistribution([0.5, -0.1, 0.6])
        @test_throws ArgumentError OrdinalDistribution([0.5, NaN])
    end

    @testset "from_responses" begin
        answers = [4, 5, 5, 1, 4, 5, 3, 5]
        d = from_responses(answers, 5)
        @test d == OrdinalDistribution([1, 0, 1, 2, 4])
        @test nobs(d) == 8
        @test ncategories(d) == 5
        @test ordinal_index(d) ≈ ordinal_index([count(==(k), answers) for k in 1:5])
        # empty top categories still count towards m
        @test ncategories(from_responses([1, 2, 1], 4)) == 4
        # the democracy series rebuilt from individual country scores
        political = reduce(vcat, [fill(k, n) for (k, n) in enumerate(POLITICAL)])
        @test from_responses(political, 7) == OrdinalDistribution(POLITICAL)
        # any iterable works; missing values are dropped only explicitly
        @test from_responses((k for k in (1, 2, 2)), 3) == OrdinalDistribution([1, 2, 0])
        @test nobs(from_responses(skipmissing([2, missing, 3]), 3)) == 2
        @test_throws ArgumentError from_responses([2, missing, 3], 3)
        @test_throws ArgumentError from_responses([1, 2, 6], 5)
        @test_throws ArgumentError from_responses([0, 1], 5)
        @test_throws ArgumentError from_responses([1.0, 2.0], 5)
        @test_throws ArgumentError from_responses(Int[], 5)
        @test_throws ArgumentError from_responses([1, 1], 1)
    end

    @testset "CategoricalArrays extension" begin
        scale = ["none", "low", "some", "high", "full"]
        raw = ["high", "full", "full", "none", "high", "full", "some", "full"]
        x = categorical(raw; levels = scale, ordered = true)
        d = from_responses(x)
        # same as coding the answers by hand
        @test d == from_responses([4, 5, 5, 1, 4, 5, 3, 5], 5)
        @test nobs(d) == 8
        # unused levels ("low") keep m = 5
        @test ncategories(d) == 5
        @test frequencies(d)[2] == 0
        # level order, not alphabetical order, defines the categories
        @test ordinal_index(d) ≈ ordinal_index([1, 0, 1, 2, 4])
        # unordered arrays are rejected: the order would be arbitrary
        @test_throws ArgumentError from_responses(categorical(raw; levels = scale))
        # missing values: error unless dropped explicitly
        xm = categorical([raw; missing]; levels = scale, ordered = true)
        @test_throws ArgumentError from_responses(xm)
        @test from_responses(skipmissing(xm)) == d
        # measures accept the result directly
        @test codual(from_responses(categorical(["low", "low"]; levels = scale, ordered = true))) ≈ 0
    end

    @testset "location" begin
        @test mean_charge([0.5, 0, 0, 0, 0.5]) ≈ 0.6
        @test mean_charge([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 0.54
        @test mean_charge([5, 5, 50, 60, 80]) ≈ 0.805
        @test mean_charge([0, 0, 1, 0, 0]) ≈ 3 / 5

        @test centrum([0.5, 0, 0, 0, 0.5]) == 3:3
        @test centrum([0.5, 0, 0.5, 0, 0]) == 2:2
        @test centrum(fill(0.2, 5)) == 3:3
        @test centrum([0.1, 0.5, 0.1, 0.2, 0.1]) == 3:3
        @test centrum([5, 5, 50, 60, 80]) == 4:4
        @test centrum([0.5, 0, 0, 0.5]) == 2:3
        @test centrum(POLITICAL) == 3:3
        @test centrum(CIVIL) == 3:3

        @test ordinal_index([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 42.5
        @test ordinal_index([0.55, 0.45, 0, 0]) ≈ 15
        @test ordinal_index(POLITICAL) ≈ 33.333333 atol = 1e-5
        @test ordinal_index(CIVIL) ≈ 27.43 atol = 5e-3
        @test ordinal_index([0, 0, 0, 1]) ≈ 100
        @test ordinal_index([1, 0, 0, 0]) ≈ 0
        # symmetric distributions have index 50
        @test ordinal_index([0.1, 0.2, 0.4, 0.2, 0.1]) ≈ 50
        # mean charge and index are linked: m S̄ = (m − 1) ℐ / 100 + 1
        f = [0.1, 0.6, 0.3, 0, 0]
        @test 5 * mean_charge(f) ≈ 4 * ordinal_index(f) / 100 + 1

        @test index_thresholds(3) ≈ [25, 75]
        @test index_thresholds(5) ≈ [12.5, 37.5, 62.5, 87.5]
        @test index_thresholds(7) ≈ [100 / 12, 25, 500 / 12, 700 / 12, 75, 1100 / 12]
        @test_throws ArgumentError index_thresholds(1)
    end

    @testset "variability" begin
        x = [0.02, 0.10, 0.70, 0.18]
        y = [0.01, 0.28, 0.70, 0.01]
        @test modal_variability(x) ≈ 0.4
        @test modal_variability(y) ≈ 0.4
        @test quadratic_variability(x) ≈ 0.6229 atol = 1e-4
        @test quadratic_variability(y) ≈ 0.5752 atol = 1e-4
        @test normalized_entropy(x) ≈ 0.6253 atol = 1e-4
        @test normalized_entropy(y) ≈ 0.5036 atol = 1e-4
        @test quadratic_variability(POLITICAL) ≈ 0.9236 atol = 1e-4
        @test quadratic_variability(CIVIL) ≈ 0.8730 atol = 1e-4
        @test quadratic_variability([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 0.85

        for v in (modal_variability, quadratic_variability, normalized_entropy,
                  q -> tsallis_variability(q, 3), q -> renyi_variability(q, 3))
            @test v([0, 0, 1, 0]) ≈ 0 atol = 1e-12
            @test v(fill(0.25, 4)) ≈ 1
        end
        @test tsallis_variability(x, 2) ≈ quadratic_variability(x)
        @test renyi_variability(x, 2) ≈ -log(0.5328) / log(4)
        for v in (tsallis_variability, renyi_variability)
            # both approach the normalized entropy as θ → 1
            @test v(x, 1 + 1e-6) ≈ normalized_entropy(x) atol = 1e-5
            @test v(x, 3) > v(reverse([0.01, 0.02, 0.95, 0.02]), 3)
            @test_throws DomainError v(x, 1)
            @test_throws DomainError v(x, Inf)
        end
        # ordering υ² ≥ υ^∞
        @test quadratic_variability(x) ≥ modal_variability(x)
    end

    @testset "dual and codual" begin
        coduals = [1.0, 0.0, 0.1938, 0.8644, 0.3064, 0.7850, 0.2764]
        for (f, c) in zip(EDUCATION, coduals)
            @test codual(f) ≈ c atol = 1e-4
            @test dual(f) + codual(f) ≈ 1
        end
        @test dual(POLITICAL) ≈ 0.6382 atol = 1e-4
        @test dual(CIVIL) ≈ 0.6782 atol = 1e-4
        @test codual(POLITICAL) ≈ 0.3618 atol = 1e-4
        @test codual(CIVIL) ≈ 0.3218 atol = 1e-4
        @test dual([0.1, 0.5, 0.1, 0.2, 0.1]) ≈ 0.6936 atol = 1e-4
        @test dual([5, 5, 50, 60, 80]) ≈ 0.3115 atol = 1e-4
        # concentrated distributions, m = 5
        @test codual([0, 0, 0, 1, 0]) ≈ 1
        @test codual([0, 1, 0, 0, 0]) ≈ 0 atol = 1e-12
        # answers on one side or at both ends of the scale
        @test codual([0, 0, 0.8, 0.2]) ≈ 0.8786 atol = 1e-4
        @test codual([0.2, 0, 0, 0, 0.8]) ≈ 0.8873 atol = 1e-4
        @test codual([0.8, 0, 0, 0, 0.2]) ≈ 0.1127 atol = 1e-4
        # fundamental equation: d² − d + υ²/4 = 0
        for f in EDUCATION
            d = dual(f)
            @test d^2 - d + quadratic_variability(f) / 4 ≈ 0 atol = 1e-12
        end

        # retail Q4: ambiguous dualization
        q4 = [0.5, 0, 0, 0.5]
        @test_throws AmbiguousDualError codual(q4)
        @test_throws AmbiguousDualError dual(q4)
        @test codual(q4; ambiguous = :upper) ≈ 0.7887 atol = 1e-4
        @test codual(q4; ambiguous = :lower) ≈ 0.2113 atol = 1e-4
        @test_throws ArgumentError codual(q4; ambiguous = :foo)
        msg = sprint(showerror, AmbiguousDualError(OrdinalDistribution(q4)))
        @test occursin("0.2113 or 0.7887", msg)
        @test !occursin("question", msg)
        # unanimous middle answer: the roots are 0 and 1
        middle = [0, 0, 10, 0, 0]
        @test_throws AmbiguousDualError codual(middle)
        @test codual(middle; ambiguous = :lower) == 0
        @test codual(middle; ambiguous = :upper) == 1
        # a tie does not require symmetry; one more answer resolves it
        @test_throws AmbiguousDualError codual([2, 1, 4, 0, 3])
        @test codual([1, 2, 4, 2, 2]) ≈ 0.6113 atol = 1e-4
        # uniform: both roots equal ½, no ambiguity to resolve
        @test codual(fill(0.25, 4)) ≈ 0.5
        @test codual(fill(0.2, 5)) ≈ 0.5
    end

    @testset "c-index" begin
        @test composite_index(EDUCATION) ≈ 54.92 atol = 5e-3
        @test all(isapprox.(endogenous_weights(EDUCATION),
                            [0.292, 0.0, 0.057, 0.252, 0.089, 0.229, 0.081]; atol = 1e-3))
        @test sum(endogenous_weights(EDUCATION)) ≈ 1
        Δ = contributions(EDUCATION)
        @test all(isapprox.(Δ, [8.28, 0.0, -1.79, 6.78, -1.22, -7.41, -2.63]; atol = 5e-3))
        # Σ (1 − w_q) Δ_q = 0
        w = endogenous_weights(EDUCATION)
        @test sum((1 .- w) .* Δ) ≈ 0 atol = 1e-10
        # definition: Δ_q = Γ − Γ_{−q}
        Γ = composite_index(EDUCATION)
        for q in (1, 3, 5)
            @test Δ[q] ≈ Γ - composite_index(EDUCATION[setdiff(1:7, q)])
        end

        dem = [POLITICAL, CIVIL]
        @test all(isapprox.(endogenous_weights(dem), [0.5293, 0.4707]; atol = 1e-4))
        @test composite_index(dem) ≈ 30.55 atol = 5e-3

        # questions with different numbers of categories
        @test composite_index([[0, 0, 1], [0, 0, 0, 1]]) ≈ 100

        # retail: Q4 makes the c-index ambiguous
        retail = [fill(0.25, 4), [0, 1, 0, 0], [0, 0, 1, 0], [0.5, 0, 0, 0.5],
                  [0, 0.2, 0.8, 0], [0, 0, 0.8, 0.2], [0.2, 0, 0.8, 0], [0.1, 0.1, 0.8, 0]]
        @test ordinal_index.(retail) ≈ [50, 100 / 3, 200 / 3, 50, 60, 220 / 3, 160 / 3, 170 / 3]
        @test_throws AmbiguousDualError composite_index(retail)
        @test composite_index(retail; ambiguous = :upper) ≈ 61.20 atol = 5e-3
        @test composite_index(retail; ambiguous = :lower) ≈ 63.38 atol = 5e-3
        @test_throws ArgumentError composite_index(retail; ambiguous = :foo)

        # the error names every tied question (retail Q1 is uniform, hence not tied)
        caught(f, qs) = try
            f(qs)
            nothing
        catch e
            e
        end
        for f in (endogenous_weights, composite_index, contributions)
            @test caught(f, retail).questions == [4]
        end
        survey = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2], [1, 2, 4, 2, 1]]
        err = caught(composite_index, survey)
        @test err.questions == [1, 3]
        msg = sprint(showerror, err)
        @test occursin("question 1: the codual can be 0.0 or 1.0", msg)
        @test occursin("question 3: the codual can be 0.3631 or 0.6369", msg)
        @test !occursin("question 2", msg)
        # the root matters: a unanimous middle answer has weight 0 or the largest weight
        @test composite_index(survey[1:2]; ambiguous = :lower) ≈ 67.5
        @test composite_index(survey[1:2]; ambiguous = :upper) ≈ 54.27 atol = 5e-3

        # choosing question by question
        resolved(a) = composite_index(survey; ambiguous = a)
        @test resolved([1 => :lower, 3 => :lower]) == resolved(:lower)
        @test resolved([1 => :upper, 3 => :upper]) == resolved(:upper)
        for (s1, s3) in ((:lower, :upper), (:upper, :lower))
            c = [codual(survey[1]; ambiguous = s1), codual(survey[2]),
                 codual(survey[3]; ambiguous = s3)]
            choice = [1 => s1, 3 => s3]
            @test endogenous_weights(survey; ambiguous = choice) ≈ c ./ sum(c)
            @test resolved(choice) ≈ sum(c .* ordinal_index.(survey)) / sum(c)
            @test resolved(Dict(choice)) == resolved(choice)
            @test length(contributions(survey; ambiguous = choice)) == 3
        end
        # a tied question left out is reported; untied ones cannot be overridden
        @test caught(qs -> composite_index(qs; ambiguous = [1 => :lower]), survey).questions == [3]
        @test_throws ArgumentError resolved([1 => :lower, 2 => :lower, 3 => :upper])
        @test_throws ArgumentError resolved([1 => :lower, 3 => :upper, 4 => :upper])
        @test_throws ArgumentError resolved([1 => :lower, 1 => :upper, 3 => :upper])
        @test_throws ArgumentError resolved([1 => :foo, 3 => :upper])
        @test_throws ArgumentError resolved([:lower, :upper])

        # degenerate questionnaires
        @test_throws ArgumentError composite_index(Vector{Float64}[])
        @test_throws DomainError composite_index([[1, 0, 0], [0, 1, 0, 0, 0]])
        @test isnan(only(contributions([[0, 0, 1]])))

        # equal coduals ⇒ arithmetic mean of the indices
        @test composite_index([[0, 0, 1, 0], [0, 0, 0, 1]]) ≈ (200 / 3 + 100) / 2
    end

    @testset "composite_summary" begin
        table(r) = sprint(show, MIME("text/plain"), r)
        column(r, field) = [getfield(q, field) for q in r.questions]

        # the summary only gathers the results of the other functions
        r = composite_summary(EDUCATION)
        @test r.index == composite_index(EDUCATION)
        @test column(r, :question) == 1:7
        @test column(r, :index) == ordinal_index.(EDUCATION)
        @test column(r, :centrum) == centrum.(EDUCATION)
        @test column(r, :codual) == codual.(EDUCATION)
        @test column(r, :weight) == endogenous_weights(EDUCATION)
        @test column(r, :contribution) == contributions(EDUCATION)
        @test !any(column(r, :tied))
        @test !occursin("*", table(r))

        # names and printed table
        r = composite_summary([POLITICAL, CIVIL]; names = ["Political", "Civil"])
        @test table(r) == """
            Composite index (c-index): 30.55

             Question    Index   Centrum   Codual   Weight   Contribution
             Political   33.33         3   0.3618   0.5293          +3.12
             Civil       27.43         3   0.3218   0.4707          -2.78"""
        @test sprint(show, r) == "CompositeSummary(index = 30.55, 2 questions)"
        @test_throws DimensionMismatch composite_summary([POLITICAL, CIVIL]; names = ["Political"])

        # tied questions are marked, and the note states the codual used
        survey = [[0, 0, 10, 0, 0], [0, 1, 3, 4, 2], [1, 2, 4, 2, 1]]
        @test_throws AmbiguousDualError composite_summary(survey)
        choice = [1 => :lower, 3 => :upper]
        r = composite_summary(survey; ambiguous = choice)
        @test r.index == composite_index(survey; ambiguous = choice)
        @test column(r, :tied) == [true, false, true]
        @test column(r, :weight) == endogenous_weights(survey; ambiguous = choice)
        @test occursin("Question 1 is tied: its codual can be 0.0000 or 1.0000; 0.0000 was used", table(r))
        @test occursin("Question 3 is tied: its codual can be 0.3631 or 0.6369; 0.6369 was used", table(r))
        @test !occursin("Question 2 is tied", table(r))

        # pair centrum, undefined contribution, empty questionnaire
        @test occursin("2-3", table(composite_summary([fill(0.25, 4), [0, 0, 0, 1]])))
        r = composite_summary([[0, 0, 1]])
        @test isnan(only(r.questions).contribution)
        @test occursin("NaN", table(r))
        @test sprint(show, r) == "CompositeSummary(index = 100.00, 1 question)"
        @test_throws ArgumentError composite_summary(Vector{Float64}[])
    end
end
