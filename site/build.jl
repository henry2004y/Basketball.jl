# Export the unified bilingual Basketball.jl Bonito website as static HTML
# Run via: julia --project=site site/build.jl [--recompute] [--base-path=/Basketball.jl] [--dist=site/dist]

include("routes.jl")

function _validate_article_artifacts(articles::AbstractVector)
    for art in articles
        art_dir = joinpath(REPO_ROOT, "articles", art.slug, "artifacts")
        results_path = joinpath(art_dir, "results.json")
        if !isfile(results_path)
            throw(
                ErrorException(
                    "Missing precomputed results for article '$(art.slug)' at $results_path. " *
                    "Run `julia --project=articles articles/$(art.slug)/run.jl` locally and commit the outputs (or pass `--recompute`).",
                ),
            )
        end

        res = JSON.parsefile(results_path)
        fig_dir = joinpath(art_dir, "figures")
        figures = get(res, "figures", Dict())
        for (fig_key, fig_name) in pairs(figures)
            fig_path = joinpath(fig_dir, String(fig_name))
            if !isfile(fig_path)
                throw(
                    ErrorException(
                        "Missing precomputed figure '$fig_key' for article '$(art.slug)' at $fig_path. " *
                        "Run `julia --project=articles articles/$(art.slug)/run.jl` locally and commit the outputs (or pass `--recompute`).",
                    ),
                )
            end
        end
    end
    return nothing
end

function build_site(;
    dist_dir::AbstractString = joinpath(@__DIR__, "dist"),
    recompute::Bool = false,
    base_path::AbstractString = get(ENV, "SITE_BASE_PATH", ""),
)
    articles = registered_articles()

    if recompute
        articles_env = joinpath(REPO_ROOT, "articles")
        for art in articles
            runner = joinpath(REPO_ROOT, "articles", art.slug, "run.jl")
            if isfile(runner)
                @info "Recomputing artifacts for '$(art.slug)'..." runner = runner
                run(`$(Base.julia_cmd()) --project=$articles_env $runner`)
            end
        end
    end

    _validate_article_artifacts(articles)

    routes = build_routes(; articles = articles, base_path = base_path)
    isdir(dist_dir) && rm(dist_dir; recursive = true, force = true)
    mkpath(dist_dir)

    @info "Exporting bilingual Bonito static site to $dist_dir..." base_path = normalize_base_path(base_path)
    Bonito.export_static(dist_dir, routes)

    for r in keys(routes.routes)
        rel = lstrip(r, '/')
        html_path = normpath(joinpath(dist_dir, rel, "index.html"))
        if !isfile(html_path) || filesize(html_path) == 0
            throw(ErrorException("Bonito.export_static failed to generate HTML for route '$r' at $html_path."))
        end
    end

    touch(joinpath(dist_dir, ".nojekyll"))
    @info "Static site exported successfully!" dist = dist_dir
    return dist_dir
end

if abspath(PROGRAM_FILE) == @__FILE__
    let recompute = false, base_path = get(ENV, "SITE_BASE_PATH", ""), dist_dir = joinpath(@__DIR__, "dist")
        for arg in ARGS
            if arg == "--recompute"
                recompute = true
            elseif startswith(arg, "--base-path=")
                base_path = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--dist=")
                dist_dir = split(arg, "="; limit = 2)[2]
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        build_site(; dist_dir = dist_dir, recompute = recompute, base_path = base_path)
    end
end
