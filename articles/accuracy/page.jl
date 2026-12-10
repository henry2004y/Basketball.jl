# Bilingual Bonito.App builder for Topic 4: Shooting Accuracy Inference & Prediction

function _acc_fmt_pct(v; digits::Int = 1)
    isnothing(v) && return "—"
    return string(round(100.0 * Float64(v); digits = digits), "%")
end

function _acc_fmt_pp(v; digits::Int = 1, signed::Bool = true)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = digits)
    prefix = signed && x > 0 ? "+" : ""
    return string(prefix, x, "%")
end

function _acc_fmt_num(v; digits::Int = 2, signed::Bool = false)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = digits)
    prefix = signed && x > 0 ? "+" : ""
    return string(prefix, x)
end

function _acc_fmt_int(v)
    isnothing(v) && return "—"
    s = string(round(Int, Float64(v)))
    parts = String[]
    while length(s) > 3
        pushfirst!(parts, s[(end - 2):end])
        s = s[1:(end - 3)]
    end
    pushfirst!(parts, s)
    return join(parts, ",")
end

function _acc_fmt_ci(lo, hi; digits::Int = 1)
    (isnothing(lo) || isnothing(hi)) && return "—"
    return string(round(100.0 * Float64(lo); digits = digits), "% – ", round(100.0 * Float64(hi); digits = digits), "%")
end

function _acc_find_by(rows, key::AbstractString, val)
    for r in rows
        if get(r, key, nothing) == val
            return r
        end
    end
    return nothing
end

function _acc_find_by2(rows, k1::AbstractString, v1, k2::AbstractString, v2)
    for r in rows
        if get(r, k1, nothing) == v1 && get(r, k2, nothing) == v2
            return r
        end
    end
    return nothing
end

include("content_en.jl")
include("content_zh.jl")

function accuracy_page(;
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
                "Accuracy study artifacts not found at $json_path. Run `julia --project=articles articles/accuracy/run.jl` first.",
            ),
        )
        res = JSON.parsefile(json_path)
        body_nodes = lang == :en ? accuracy_content_en(res, fig_dir) : accuracy_content_zh(res, fig_dir)

        return page_shell(;
            lang = lang,
            en_href = "/en/articles/accuracy",
            zh_href = "/articles/accuracy",
            base_path = base_path,
            body_nodes = body_nodes,
        )
    end
end
