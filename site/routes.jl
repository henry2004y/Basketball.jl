# Central bilingual article registry & Bonito.Routes builder

using Bonito
using JSON

const REPO_ROOT = normpath(joinpath(@__DIR__, ".."))

include("theme.jl")
include("index.jl")
include(joinpath(REPO_ROOT, "articles", "shooting", "page.jl"))

struct ArticleMeta
    slug::String
    topic_en::String
    topic_zh::String
    title_en::String
    title_zh::String
    summary_en::String
    summary_zh::String
    builder::Function
end

function registered_articles()
    return [
        ArticleMeta(
            "shooting",
            "Topic 1 · Shooting Development",
            "专题一 · 投篮技术演进",
            "Can NBA Shooting Really Be Improved? A Longitudinal Mixed-Effects Study (1996–2025)",
            "NBA 投篮真的能练出来吗？基于 1996–2025 纵向混合效应模型的科学复盘",
            "Revisiting a decade-old HoopChina question with 29 seasons of NBA data, Binomial GLMMs, survivorship-bias decomposition, Age vs. Experience modeling, and Empirical Bayes career improver rankings.",
            "用近 30 年 NBA 完整赛季数据与二项广义线性混合效应模型（Binomial GLMM），重新检验十年前在虎扑提出的问题：排除幸存者偏差与时代漂移后，职业球员的罚球与三分究竟能否练出来？",
            shooting_page,
        ),
    ]
end

function build_routes(; articles = registered_articles(), base_path::AbstractString = "")
    routes = Bonito.Routes()
    routes["/"] = index_page(articles; lang = :zh, base_path = base_path)
    routes["/en"] = index_page(articles; lang = :en, base_path = base_path)

    for art in articles
        routes["/articles/$(art.slug)"] = art.builder(; lang = :zh, base_path = base_path)
        routes["/en/articles/$(art.slug)"] = art.builder(; lang = :en, base_path = base_path)
    end
    return routes
end
