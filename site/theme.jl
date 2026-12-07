# Shared editorial CSS, layout shell, bilingual nav bar, and publication UI components for Bonito.jl

using Bonito

const SITE_TITLE = "Basketball Note"
const SITE_FAVICON_PATH = joinpath(@__DIR__, "favicon.svg")

"""
    site_app(handler; title=SITE_TITLE, favicon=Bonito.Asset(SITE_FAVICON_PATH))

Construct a `Bonito.App` configured with the site's browser tab title and basketball favicon.
"""
function site_app(
    handler;
    title::AbstractString = SITE_TITLE,
    favicon = Bonito.Asset(SITE_FAVICON_PATH),
)
    return App(handler; title = title, favicon = favicon)
end

const SITE_CSS = """
:root {
  --bg: #ffffff;
  --surface: #f8fafc;
  --surface-alt: #f1f5f9;
  --border: #e2e8f0;
  --text: #1e293b;
  --text-muted: #475569;
  --text-light: #64748b;
  --cobalt: #0072b2;
  --vermilion: #d55e00;
  --teal: #009e73;
  --radius: 10px;
}

* { box-sizing: border-box; }

html, body {
  margin: 0;
  padding: 0;
  background: var(--bg);
  color: var(--text);
  font-family: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", "Noto Sans SC", "PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", sans-serif;
  font-size: 16px;
  line-height: 1.75;
  -webkit-font-smoothing: antialiased;
}

a {
  color: var(--cobalt);
  text-decoration: none;
}
a:hover { text-decoration: underline; }

.site-header {
  position: sticky;
  top: 0;
  z-index: 50;
  background: rgba(255, 255, 255, 0.94);
  backdrop-filter: blur(8px);
  border-bottom: 1px solid var(--border);
}

.site-header-inner {
  max-width: 960px;
  margin: 0 auto;
  padding: 0.85rem 1.5rem;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
}

.site-brand {
  font-weight: 700;
  font-size: 1.05rem;
  color: var(--text);
  letter-spacing: -0.02em;
  display: flex;
  align-items: center;
  gap: 0.5rem;
}
.site-brand:hover { text-decoration: none; color: var(--cobalt); }
.brand-dot {
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: var(--vermilion);
  display: inline-block;
}

.site-nav {
  display: flex;
  align-items: center;
  gap: 1.25rem;
  font-size: 0.92rem;
}

.lang-switch {
  display: inline-flex;
  align-items: center;
  border: 1px solid var(--border);
  border-radius: 999px;
  overflow: hidden;
  font-size: 0.82rem;
  font-weight: 600;
  background: var(--surface);
}
.lang-switch a, .lang-switch span {
  padding: 0.25rem 0.68rem;
  line-height: 1.3;
}
.lang-active {
  background: var(--text);
  color: #ffffff !important;
}
.lang-inactive {
  color: var(--text-muted);
}
.lang-inactive:hover {
  background: var(--surface-alt);
  text-decoration: none;
}

.site-main {
  max-width: 860px;
  margin: 0 auto;
  padding: 2.5rem 1.5rem 4rem;
}

.hero {
  padding-bottom: 2rem;
  border-bottom: 1px solid var(--border);
  margin-bottom: 2.25rem;
}

.topic-badge {
  display: inline-block;
  font-size: 0.76rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  color: var(--cobalt);
  background: #e6f2fa;
  padding: 0.2rem 0.6rem;
  border-radius: 999px;
  margin-bottom: 0.85rem;
}

h1.article-title {
  font-family: "Georgia", "Times New Roman", "Songti SC", "Noto Serif SC", serif;
  font-size: clamp(1.85rem, 3.6vw, 2.55rem);
  line-height: 1.22;
  letter-spacing: -0.02em;
  margin: 0 0 0.85rem;
  color: #0f172a;
}

.article-subtitle {
  font-size: 1.12rem;
  color: var(--text-muted);
  margin: 0 0 1.2rem;
  line-height: 1.6;
}

.article-meta {
  font-size: 0.88rem;
  color: var(--text-light);
  display: flex;
  flex-wrap: wrap;
  gap: 1.2rem;
}

article h2 {
  font-family: "Georgia", "Songti SC", "Noto Serif SC", serif;
  font-size: 1.55rem;
  margin: 2.75rem 0 0.9rem;
  padding-bottom: 0.35rem;
  border-bottom: 1px solid var(--border);
  color: #0f172a;
}

article h3 {
  font-size: 1.14rem;
  margin: 1.75rem 0 0.6rem;
  color: #1e293b;
}

article p {
  margin: 0 0 1.1rem;
}

.kpi-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(175px, 1fr));
  gap: 0.95rem;
  margin: 1.6rem 0 2rem;
}

.kpi-card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius);
  padding: 1rem 1.1rem;
}
.kpi-label {
  font-size: 0.78rem;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.04em;
  color: var(--text-light);
  margin-bottom: 0.3rem;
}
.kpi-value {
  font-size: 1.55rem;
  font-weight: 700;
  color: #0f172a;
  font-variant-numeric: tabular-nums;
  line-height: 1.2;
}
.kpi-note {
  font-size: 0.82rem;
  color: var(--text-muted);
  margin-top: 0.3rem;
}

.callout {
  background: var(--surface);
  border-left: 4px solid var(--cobalt);
  border-radius: 0 var(--radius) var(--radius) 0;
  padding: 1.05rem 1.25rem;
  margin: 1.6rem 0;
}
.callout.verdict { border-left-color: var(--teal); background: #f0fdf8; }
.callout.caution { border-left-color: var(--vermilion); background: #fff7ed; }
.callout-title {
  font-weight: 700;
  font-size: 0.95rem;
  margin-bottom: 0.35rem;
  color: #0f172a;
}

.formula-box {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius);
  padding: 0.9rem 1.15rem;
  margin: 1.25rem 0;
  font-family: "JetBrains Mono", "Fira Code", Consolas, monospace;
  font-size: 0.88rem;
  white-space: pre-wrap;
  overflow-x: auto;
  color: #0f172a;
}

.math-display {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius);
  padding: 1.05rem 1.35rem;
  margin: 1.35rem 0;
  overflow-x: auto;
  text-align: center;
  color: #0f172a;
}
.math-display .katex-display {
  margin: 0.2rem 0;
}
.katex {
  font-size: 1.04em;
}

.figure-card {
  margin: 2rem 0;
  background: #ffffff;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  overflow: hidden;
  box-shadow: 0 1px 3px rgba(15, 23, 42, 0.04);
}
.figure-card img {
  display: block;
  width: 100%;
  height: auto;
}
.figure-caption {
  padding: 0.9rem 1.15rem;
  background: var(--surface);
  border-top: 1px solid var(--border);
  font-size: 0.88rem;
  color: var(--text-muted);
  line-height: 1.55;
}
.figure-caption strong {
  color: #0f172a;
}

.table-wrap {
  margin: 1.5rem 0;
  overflow-x: auto;
  border: 1px solid var(--border);
  border-radius: var(--radius);
}
table.pub-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.88rem;
  font-variant-numeric: tabular-nums;
}
table.pub-table thead {
  background: var(--surface);
  border-bottom: 1.5px solid var(--border);
}
table.pub-table th {
  text-align: left;
  padding: 0.65rem 0.8rem;
  font-weight: 600;
  color: #0f172a;
  white-space: nowrap;
}
table.pub-table td {
  padding: 0.55rem 0.8rem;
  border-bottom: 1px solid #f1f5f9;
  color: var(--text);
}
table.pub-table tbody tr:last-child td { border-bottom: none; }
table.pub-table tbody tr:hover { background: #f8fafc; }
.table-caption {
  font-size: 0.84rem;
  color: var(--text-light);
  padding: 0.55rem 0.85rem;
  background: var(--surface);
  border-top: 1px solid var(--border);
}

.article-grid {
  display: grid;
  grid-template-columns: 1fr;
  gap: 1.25rem;
  margin-top: 1.5rem;
}
.article-card {
  display: block;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  padding: 1.45rem 1.55rem;
  background: #ffffff;
  transition: border-color 0.15s ease, box-shadow 0.15s ease;
}
.article-card:hover {
  border-color: var(--cobalt);
  box-shadow: 0 4px 14px rgba(0, 114, 178, 0.08);
  text-decoration: none;
}
.article-card h3 {
  margin: 0.35rem 0 0.55rem;
  font-family: "Georgia", "Songti SC", "Noto Serif SC", serif;
  font-size: 1.32rem;
  color: #0f172a;
}
.article-card p {
  margin: 0 0 0.75rem;
  color: var(--text-muted);
  font-size: 0.95rem;
}
.article-card-footer {
  font-size: 0.84rem;
  font-weight: 600;
  color: var(--cobalt);
}

.site-footer {
  border-top: 1px solid var(--border);
  padding: 1.75rem 1.5rem;
  text-align: center;
  font-size: 0.84rem;
  color: var(--text-light);
}
"""

const KATEX_LOADER_JS = """
(function() {
  if (window.__basketballKatexInit) {
    if (window.__basketballRenderMath) window.__basketballRenderMath();
    return;
  }
  window.__basketballKatexInit = true;

  function renderAll() {
    if (typeof window.renderMathInElement !== 'function') return;
    window.renderMathInElement(document.body, {
      delimiters: [
        { left: '\$\$', right: '\$\$', display: true },
        { left: '\\\\(', right: '\\\\)', display: false }
      ],
      throwOnError: false,
      strict: false
    });
  }
  window.__basketballRenderMath = renderAll;

  if (!document.querySelector('link[data-katex-css]')) {
    var link = document.createElement('link');
    link.rel = 'stylesheet';
    link.href = 'https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/katex.min.css';
    link.setAttribute('data-katex-css', '1');
    document.head.appendChild(link);
  }

  function loadScript(src, onload) {
    var s = document.createElement('script');
    s.src = src;
    s.async = false;
    s.onload = onload;
    document.head.appendChild(s);
  }

  function startObserver() {
    renderAll();
    var timer = null;
    var obs = new MutationObserver(function() {
      if (timer) clearTimeout(timer);
      timer = setTimeout(renderAll, 40);
    });
    obs.observe(document.body, { childList: true, subtree: true });
  }

  if (typeof window.renderMathInElement === 'function') {
    startObserver();
  } else {
    loadScript('https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/katex.min.js', function() {
      loadScript('https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/contrib/auto-render.min.js', startObserver);
    });
  }
})();
"""

"""
    tex(expr::AbstractString) -> String

Wrap a LaTeX expression in KaTeX inline math delimiters `\\(...\\)` for clean interpolation
inside prose and table cells.
"""
tex(expr::AbstractString) = string("\\(", expr, "\\)")

"""
    tex_block(expr::AbstractString)

Render a centered display LaTeX equation block using KaTeX.
"""
tex_block(expr::AbstractString) = DOM.div(string("\$\$", expr, "\$\$"); class = "math-display")

function normalize_base_path(base_path::AbstractString)
    bp = strip(String(base_path))
    bp = strip(bp, '/')
    isempty(bp) && return ""
    return "/" * bp
end

function site_url(path::AbstractString, base_path::AbstractString = "")
    p = startswith(path, "/") ? String(path) : "/" * String(path)
    bp = normalize_base_path(base_path)
    isempty(bp) && return p
    p == "/" && return bp * "/"
    return endswith(p, "/") ? bp * p : bp * p * "/"
end

function lang_switch_widget(lang::Symbol, en_href::String, zh_href::String)
    if lang == :zh
        return DOM.div(
            DOM.span("中文"; class = "lang-active"),
            DOM.a("EN"; href = en_href, class = "lang-inactive");
            class = "lang-switch",
        )
    else
        return DOM.div(
            DOM.a("中文"; href = zh_href, class = "lang-inactive"),
            DOM.span("EN"; class = "lang-active");
            class = "lang-switch",
        )
    end
end

function page_shell(;
        lang::Symbol,
        en_href::String,
        zh_href::String,
        body_nodes,
        base_path::AbstractString = "",
    )
    home_href = site_url(lang == :zh ? "/" : "/en", base_path)
    en_url = site_url(en_href, base_path)
    zh_url = site_url(zh_href, base_path)
    brand_text = lang == :en ? "Basketball.jl Research" : "Basketball.jl 篮球量化研究"
    nav_articles = lang == :en ? "Articles" : "研究文章"
    footer_text =
        lang == :en ?
        "Built with Julia — Reproducible BasketBall Analytics." :
        "基于 Julia 构建 — 可复现的篮球数据科学研究。"

    return DOM.div(
        DOM.style(SITE_CSS),
        DOM.header(
            DOM.div(
                DOM.a(
                    DOM.span(; class = "brand-dot"),
                    brand_text;
                    href = home_href,
                    class = "site-brand",
                ),
                DOM.nav(
                    DOM.a(nav_articles; href = home_href),
                    lang_switch_widget(lang, en_url, zh_url);
                    class = "site-nav",
                );
                class = "site-header-inner",
            );
            class = "site-header",
        ),
        DOM.main(body_nodes...; class = "site-main"),
        DOM.footer(footer_text; class = "site-footer"),
        DOM.script(KATEX_LOADER_JS),
    )
end

function kpi_grid(cards::AbstractVector)
    nodes = [
        DOM.div(
                DOM.div(c.label; class = "kpi-label"),
                DOM.div(c.value; class = "kpi-value"),
                DOM.div(c.note; class = "kpi-note");
                class = "kpi-card",
            ) for c in cards
    ]
    return DOM.div(nodes...; class = "kpi-grid")
end

function callout_box(title::AbstractString, paragraphs::AbstractVector{<:AbstractString}; kind::Symbol = :insight)
    cls = kind == :verdict ? "callout verdict" : (kind == :caution ? "callout caution" : "callout")
    return DOM.div(
        DOM.div(title; class = "callout-title"),
        [DOM.p(p) for p in paragraphs]...;
        class = cls,
    )
end

function data_table(
        headers::AbstractVector{<:AbstractString},
        rows::AbstractVector;
        caption::Union{Nothing, AbstractString} = nothing,
    )
    head_row = DOM.tr([DOM.th(h) for h in headers]...)
    body_rows = [DOM.tr([DOM.td(string(cell)) for cell in row]...) for row in rows]
    tbl = DOM.table(
        DOM.thead(head_row),
        DOM.tbody(body_rows...);
        class = "pub-table",
    )
    if isnothing(caption)
        return DOM.div(tbl; class = "table-wrap")
    else
        return DOM.div(tbl, DOM.div(caption; class = "table-caption"); class = "table-wrap")
    end
end

function figure_block(
        fig_path::AbstractString;
        number::AbstractString,
        title::AbstractString,
        caption::AbstractString,
    )
    asset = Bonito.Asset(fig_path)
    return DOM.figure(
        DOM.img(; src = asset, alt = title),
        DOM.figcaption(
            DOM.strong(string(number, " — ", title, ". ")),
            caption;
            class = "figure-caption",
        );
        class = "figure-card",
    )
end
