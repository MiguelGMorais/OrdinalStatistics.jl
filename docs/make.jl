using OrdinalStatistics
using Documenter

DocMeta.setdocmeta!(OrdinalStatistics, :DocTestSetup, :(using OrdinalStatistics); recursive=true)

makedocs(;
    modules=[OrdinalStatistics],
    authors="Miguel Morais",
    sitename="OrdinalStatistics.jl",
    format=Documenter.HTML(;
        canonical="https://MiguelGMorais.github.io/OrdinalStatistics.jl",
        edit_link="main",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
        "Guide" => "guide.md",
        "Functions" => "api.md",
        "Origin of the measures" => "references.md",
    ],
)

deploydocs(;
    repo="github.com/MiguelGMorais/OrdinalStatistics.jl",
    devbranch="main",
)
