# Basketball.jl

A unified, topic-grouped Julia research package and bilingual (`中文 | EN`) [`Bonito.jl`](https://github.com/SimonDanisch/Bonito.jl) website for reproducible basketball data science and statistical studies.

## Available Studies

| Topic | Study | Submodule | Runner |
|---|---|---|---|
| **1. Shooting Development** | Can NBA Shooting Really Be Improved? A Longitudinal Mixed-Effects Study (1996–2025) | `Basketball.Shooting` | `julia --project=articles articles/shooting/run.jl` |
| **2. Possession & Ball Movement** | Ball-Dominant Stars vs. Multi-Player Synergy: Which Style Wins Games? (2013–2026) | `Basketball.Possession` | `julia --project=articles articles/possession/run.jl` |
| **3. The Hot Hand & Shooting Streaks** | Is the Shooting "Hot Hand" Real, or Just Randomness? A 2024–25 NBA Play-by-Play Study | `Basketball.HotHand` | `julia --project=articles articles/hothand/run.jl` |
| **4. Accuracy Inference & Prediction** | 10 Free Throws in a Row & 5 Straight Threes: Inferring True Shooting Accuracy From Small Samples | `Basketball.Accuracy` | `julia --project=articles articles/accuracy/run.jl` |
| **5. National Team Selection & Translation** | Did Team China Pick the Best Domestic CBA Players? Selection Audit & FIBA Translation (2019–2026) | `Basketball.NationalTeam` | `julia --project=articles articles/nationalteam/run.jl` |
| **6. Offensive Gravity & Defensive Game Theory** | Curry's Gravity, Negative-Gravity Voids & Coverage Game Theory (2025–2027) | `Basketball.Gravity` | `julia --project=articles articles/gravity/run.jl` |
| **7. Player Fit & Market Valuation** | Changed Soil or Changed Role? Auditing Jonathan Kuminga's Timberwolves Surge & Fair NBA Salary (2021–2027) | `Basketball.Kuminga` | `julia --project=articles articles/kuminga/run.jl` |

Precomputed results (`articles/<topic>/artifacts/results.json`) and vector SVG figures (`articles/<topic>/artifacts/figures/*.svg`) are committed to the repository so the website can be rendered directly without recomputing from scratch. Run any study's runner command above to regenerate its results and figures from raw data (runners also accept local data overrides such as `--parquet=` or `--csv=` where applicable).

## Data Sources

All empirical studies download mirrored Parquet datasets from [`sportsdataverse/sportsdataverse-data`](https://github.com/sportsdataverse/sportsdataverse-data/releases) and cache them locally via `Scratch.jl`:

| Dataset | Source / Release | Coverage | Used In |
|---|---|---|---|
| **NBA Player Season Totals & Rosters** | [SportsDataverse](https://github.com/sportsdataverse/sportsdataverse-data/releases) (`nba_stats_player_season_stats`, `nba_stats_rosters`; mirrors [NBA Stats](https://www.nba.com/stats)) | 1996–97 – 2024–25 Regular Season | Topics 1, 4 |
| **NBA Optical Tracking & Team/Player Advanced Stats** | [SportsDataverse](https://github.com/sportsdataverse/sportsdataverse-data/releases) (`nba_stats_leaguedash`; mirrors [NBA Stats](https://www.nba.com/stats) tracking & Four Factors) | 2013–14 – 2025–26 Regular Season & Playoffs | Topic 2 |
| **NBA Play-by-Play Shot Logs** | [SportsDataverse](https://github.com/sportsdataverse/sportsdataverse-data/releases) (`espn_nba_pbp`; mirrors ESPN play-by-play) | 2024–25 Regular Season | Topics 3, 4 |
| **CBA Season Totals & Official Registry** | [Basketball-Reference International](https://www.basketball-reference.com/international/china-cba/) + Official CBA Registry (`cbaleague.com`) | 2018–19 – 2025–26 CBA Seasons | Topic 5 |
| **FIBA Senior Men's Competition Box Scores** | Official [FIBA](https://www.fiba.basketball/) competition game logs & rosters (9 competitions) | 2019–2026 FIBA World Cups, Asia Cups & Qualifiers | Topic 5 |
| **NBA×AWS Gravity, Shot Quality & Synergy** | [SportsDataverse](https://github.com/sportsdataverse/sportsdataverse-data/releases) (`nba_stats_gravity`, `nba_stats_shot_quality`, `nba_stats_synergy`, `nba_stats_hustle`) | 2021–22 – 2026–27 Regular Season & Playoffs | Topics 6, 7 |
| **NBA Player Contracts** | [Basketball-Reference Contracts](https://www.basketball-reference.com/contracts/players.html) | 2026–27 Active NBA Contracts | Topic 7 |

Optional alternatives supported by the data loaders include querying the live [NBA Stats](https://www.nba.com/stats) API directly (`source = :nba_stats` in `fetch_nba_seasons`) and importing local Basketball-Reference/Kaggle CSVs or Parquet files.

## Quick Start

### 1. Run the Package Test Suite
```bash
julia --project=. -e "using Pkg; Pkg.test()"
```

### 2. Build, Preview, or Deploy the Bilingual (`中文 | EN`) Website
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

## License

This project is licensed under the [MIT License](LICENSE).
