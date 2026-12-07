# Bilingual landing page for Basketball.jl Research Website

function index_page(articles::AbstractVector; lang::Symbol = :zh, base_path::AbstractString = "")
    return site_app() do session
        if lang == :en
            hero = DOM.section(
                DOM.span("Sports Data Science Research Repository"; class = "topic-badge"),
                DOM.h1("Basketball.jl Research Notes"; class = "article-title"),
                DOM.p(
                    "Systematic, reproducible statistical studies of professional basketball built in Julia. " *
                        "Each topic combines standard Parquet data pipelines, statistical models, and data visualizations.";
                    class = "article-subtitle",
                );
                class = "hero",
            )
            section_heading = DOM.h2("Topics & Articles")
        else
            hero = DOM.section(
                DOM.span("运动数据科学研究仓库"; class = "topic-badge"),
                DOM.h1("Basketball.jl 篮球研究笔记"; class = "article-title"),
                DOM.p(
                    "基于 Julia 构建的系统化、可复现职业篮球统计研究合集。" *
                    "每个专题均包含标准 Parquet 数据流水线、统计模型以及可视化图表。";
                    class = "article-subtitle",
                );
                class = "hero",
            )
            section_heading = DOM.h2("专题与文章")
        end

        card_nodes = []
        for art in articles
            href = site_url(lang == :zh ? "/articles/$(art.slug)" : "/en/articles/$(art.slug)", base_path)
            badge = lang == :en ? art.topic_en : art.topic_zh
            title = lang == :en ? art.title_en : art.title_zh
            summary = lang == :en ? art.summary_en : art.summary_zh
            cta = lang == :en ? "Read Study →" : "阅读全文 →"

            push!(
                card_nodes,
                DOM.a(
                    DOM.span(badge; class = "topic-badge"),
                    DOM.h3(title),
                    DOM.p(summary),
                    DOM.div(cta; class = "article-card-footer");
                    href = href,
                    class = "article-card",
                ),
            )
        end

        about = if lang == :en
            callout_box(
                "Architecture & Reproducibility",
                [
                    "All research code is grouped by topic inside Basketball.jl (src/data/ for shared Parquet ingestion, src/topics/<topic>/ for statistical models, and articles/<topic>/ for reproducible study scripts and bilingual web pages).",
                    "Articles in this series are primarily authored and maintained in Chinese, while the English editions are machine-translated copies of the Chinese originals. Both editions read from the exact same computed results and figures so all data and findings stay permanently synchronized.",
                ];
                kind = :insight,
            )
        else
            callout_box(
                "仓库架构与可复现性",
                [
                    "全部研究代码均在 Basketball.jl 中按专题组织：src/data/ 负责通用 Parquet 数据获取与清洗，src/topics/<topic>/ 封装统计模型，articles/<topic>/ 负责可复现运行脚本与双语网页。",
                    "本系列文章以中文版本作为主要写作与维护版本，英文版本由中文版本经机器翻译生成。中英文版本共享同一套计算结果与图表文件，确保数据更新时双语内容始终严格同步。",
                ];
                kind = :insight,
            )
        end

        return page_shell(;
            lang = lang,
            en_href = "/en",
            zh_href = "/",
            base_path = base_path,
            body_nodes = [hero, section_heading, DOM.div(card_nodes...; class = "article-grid"), about],
        )
    end
end
