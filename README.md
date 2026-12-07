# Basketball.jl

A unified, topic-grouped Julia research package and bilingual (`中文 | EN`) [`Bonito.jl`](https://github.com/SimonDanisch/Bonito.jl) website for reproducible NBA data science and statistical studies.

## Repository Layout

```text
Basketball.jl/
├── src/
│   ├── Basketball.jl            # Top-level module & topic submodules
│   ├── data/                    # Shared Parquet I/O, canonical schema & NBA fetchers
│   └── topics/
│       └── shooting/            # Topic 1: Basketball.Shooting (Binomial GLMMs & diagnostics)
├── ext/
│   ├── BasketballMakieExt.jl    # Makie / CairoMakie weakdep extension & editorial theme
│   └── shooting_plots.jl        # Topic 1 publication figures
├── articles/
│   ├── Project.toml             # Reproducible study runner environment (Basketball + CairoMakie)
│   └── shooting/                # Topic 1 runner, committed results.json/SVGs & EN/中文 pages
├── site/                        # Lightweight Bonito.jl + JSON static site builder & server
├── .github/workflows/           # GitHub Pages CI deployment (renders site from committed artifacts)
└── test/                        # Automated unit, parameter-recovery, plot & Aqua tests
```

## Quick Start

### 1. Run the Package Test Suite
```julia
julia --project=. -e "using Pkg; Pkg.test()"
```

### 2. Reproduce Topic 1: *Can NBA Shooting Be Improved? (1996–2025)*
Precomputed results (`articles/shooting/artifacts/results.json`) and vector SVG figures (`articles/shooting/artifacts/figures/*.svg`) are committed to the repository so the website can be rendered directly without recomputing from scratch. To regenerate them from raw NBA data (`1996–97` through `2024–25`, 13,987 player-seasons) and refit all `MixedModels.jl` Binomial GLMMs:

```bash
julia --project=articles articles/shooting/run.jl
```

You can also point the runner at a local Basketball-Reference/Kaggle CSV (`--csv=path/to/Player_Totals.csv`) or a local Parquet file (`--parquet=path/to/seasons.parquet`).

### 3. Build, Preview, or Deploy the Bilingual (`中文 | EN`) Website
Export the standalone static HTML website to `site/dist/` using only the lightweight `site/Project.toml` (`Bonito` + `JSON`) environment (pass `--base-path=/Basketball.jl` when deploying under a GitHub Pages project subpath, or `--recompute` to re-run study scripts first):
```bash
julia --project=site site/build.jl
```

GitHub Actions (`.github/workflows/deploy-site.yml`) automatically runs `site/build.jl` on pushes to `main` touching `site/**` or `articles/**` and publishes `site/dist/` to GitHub Pages.

Or launch a local live preview server at `http://127.0.0.1:8080/` (Chinese, default) and `http://127.0.0.1:8080/en` (English):
```bash
julia --project=site site/serve.jl
```

## Adding a New Research Topic

1. Add reusable statistical code under `src/topics/<topic>/` and export the submodule from `src/Basketball.jl`.
2. Add plotting figures under `ext/<topic>_plots.jl` (included by `ext/BasketballMakieExt.jl`).
3. Create `articles/<topic>/run.jl`, `content_en.jl`, `content_zh.jl`, and `page.jl`.
4. Register a new `ArticleMeta` entry in `site/routes.jl` — both `/articles/<slug>` (Chinese) and `/en/articles/<slug>` (English) are generated automatically.
