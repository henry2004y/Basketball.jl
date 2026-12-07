# Bilingual Bonito.App builder for Topic 1: Shooting Improvement Study

include("content_en.jl")
include("content_zh.jl")

function shooting_page(;
    lang::Symbol = :zh,
    artifacts_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    base_path::AbstractString = "",
)
    lang in (:en, :zh) || throw(ArgumentError("Unsupported lang :$lang; expected :en or :zh."))
    json_path = joinpath(artifacts_dir, "results.json")
    fig_dir = joinpath(artifacts_dir, "figures")

    return site_app() do session
        isfile(json_path) || throw(
            ErrorException(
                "Shooting study artifacts not found at $json_path. Run `julia --project=articles articles/shooting/run.jl` first.",
            ),
        )
        res = JSON.parsefile(json_path)
        body_nodes = lang == :en ? shooting_content_en(res, fig_dir) : shooting_content_zh(res, fig_dir)

        return page_shell(;
            lang = lang,
            en_href = "/en/articles/shooting",
            zh_href = "/articles/shooting",
            base_path = base_path,
            body_nodes = body_nodes,
        )
    end
end
