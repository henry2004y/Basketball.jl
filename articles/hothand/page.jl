# Bilingual Bonito.App builder for Topic 3: The Hot Hand & Shooting Streaks (2024–25 NBA Season)

function _hh_fmt_pct(v; digits::Int = 1)
    isnothing(v) && return "—"
    return string(round(100.0 * Float64(v); digits = digits), "%")
end

function _hh_fmt_pp(v; digits::Int = 2, signed::Bool = true)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = digits)
    prefix = signed && x > 0 ? "+" : ""
    return string(prefix, x, "%")
end

function _hh_fmt_num(v; digits::Int = 2, signed::Bool = false)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = digits)
    prefix = signed && x > 0 ? "+" : ""
    return string(prefix, x)
end

function _hh_fmt_int(v)
    isnothing(v) && return "—"
    s = string(round(Int, v))
    parts = String[]
    while length(s) > 3
        pushfirst!(parts, s[(end - 2):end])
        s = s[1:(end - 3)]
    end
    pushfirst!(parts, s)
    return join(parts, ",")
end

function _hh_fmt_pval(v)
    isnothing(v) && return "—"
    p = Float64(v)
    return p < 1e-4 ? "< 0.0001" : string(round(p; digits = 4))
end

function _hh_fmt_pval_eq(v)
    isnothing(v) && return "= \\text{—}"
    p = Float64(v)
    return p < 1e-4 ? "< 0.0001" : "= $(round(p; digits = 4))"
end

function _hh_find_by(rows, key::AbstractString, val)
    for r in rows
        if get(r, key, nothing) == val
            return r
        end
    end
    return nothing
end

function _hh_find_by2(rows, k1::AbstractString, v1, k2::AbstractString, v2)
    for r in rows
        if get(r, k1, nothing) == v1 && get(r, k2, nothing) == v2
            return r
        end
    end
    return nothing
end

include("content_en.jl")
include("content_zh.jl")

function hothand_page(;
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
                "Hot Hand study artifacts not found at $json_path. Run `julia --project=articles articles/hothand/run.jl` first.",
            ),
        )
        res = JSON.parsefile(json_path)
        body_nodes = lang == :en ? hothand_content_en(res, fig_dir) : hothand_content_zh(res, fig_dir)

        return page_shell(;
            lang = lang,
            en_href = "/en/articles/hothand",
            zh_href = "/articles/hothand",
            base_path = base_path,
            body_nodes = body_nodes,
        )
    end
end
