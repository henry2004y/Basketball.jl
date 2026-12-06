# Export the unified bilingual Basketball.jl Bonito website as static HTML
# Run via: julia --project=site site/build.jl [--recompute]

include("routes.jl")
include(joinpath(REPO_ROOT, "articles", "shooting", "run.jl"))

function build_site(; dist_dir::AbstractString = joinpath(@__DIR__, "dist"), recompute::Bool = false)
    shooting_results = joinpath(REPO_ROOT, "articles", "shooting", "artifacts", "results.json")
    if recompute || !isfile(shooting_results)
        @info "Running Shooting study to generate artifacts before building site..."
        run_shooting_study()
    end

    routes = build_routes()
    isdir(dist_dir) && rm(dist_dir; recursive = true, force = true)
    mkpath(dist_dir)

    @info "Exporting bilingual Bonito static site to $dist_dir..."
    Bonito.export_static(dist_dir, routes)
    @info "Static site exported successfully!" dist = dist_dir
    return dist_dir
end

if abspath(PROGRAM_FILE) == @__FILE__
    recompute = "--recompute" in ARGS
    build_site(; recompute = recompute)
end
