# Makie plotting stub definitions for Basketball.Possession (implemented in ext/possession_plots.jl)

function _require_makie(fname::Symbol)
    throw(
        ErrorException(
            "$fname requires Makie / CairoMakie. Load it first via `using CairoMakie` (or `using Makie`).",
        ),
    )
end

"""
    plot_era_possession_trends(rs_panel; size=(1060, 440)) -> Figure

Two-panel figure showing 2013–14 to 2025–26 NBA evolution of primary ball-handler
possession time (`top1_top_pg`, mean & max) alongside league-wide ball movement
(`team_passes_pg` and `team_avg_speed_off`).
"""
plot_era_possession_trends(args...; kwargs...) = _require_makie(:plot_era_possession_trends)

"""
    plot_dominance_vs_offense(rs_panel, quad_res; linear_res=nothing, size=(1060, 460)) -> Figure

Two-panel figure comparing the naive relationship between primary ball-handler possession
time (`top1_top_pg`) and relative offensive rating (`r_ortg`) against the marginal curve
after controlling for star talent and ball movement, highlighting the inverted-U peak.
"""
plot_dominance_vs_offense(args...; kwargs...) = _require_makie(:plot_dominance_vs_offense)

"""
    plot_style_quadrant(rs_panel; paired_panel=nothing, size=(920, 620)) -> Figure

2x2 offensive style quadrant scatter (`top1_top_pg` vs. `team_passes_pg`) colored by
relative offensive rating (`r_ortg`), annotating NBA Champions and iconic offensive
teams across the 2014–2026 tracking era.
"""
plot_style_quadrant(args...; kwargs...) = _require_makie(:plot_style_quadrant)

"""
    plot_hub_vs_heliocentric(player_panel, rs_panel; min_touches_pg=65.0, size=(1040, 460)) -> Figure

Two-panel figure comparing high-touch offensive engines (`touches_pg >= min_touches_pg`)
by seconds per touch (`avg_sec_per_touch`), separating Quick-Touch Hubs (Jokic, Sabonis)
from Balanced Creators (Curry, LeBron) and Heliocentric Stars (Harden, Doncic) on team
offense (`r_ortg`) and winning (`w_pct`).
"""
plot_hub_vs_heliocentric(args...; kwargs...) = _require_makie(:plot_hub_vs_heliocentric)

"""
    plot_four_factors_forest(ff_table; size=(980, 560)) -> Figure

Multi-outcome standardized coefficient forest plot showing how primary handler possession
time (`z_top1_top_pg`), touch duration (`z_top1_sec_per_touch`), team passing
(`z_team_passes_pg`), and offensive distance (`z_team_dist_off_pg`) relate to `r_ortg`,
`r_efg`, `r_tov`, `r_fta_rate`, `r_oreb`, `r_ast_pct`, and `w_pct_100` (with 95% CIs)
after controlling for star talent.
"""
plot_four_factors_forest(args...; kwargs...) = _require_makie(:plot_four_factors_forest)

"""
    plot_playoff_translation(paired_panel; size=(1060, 460)) -> Figure

Two-panel figure examining playoff translation: (A) Regular Season `top1_top_pg` vs.
Playoff relative offensive retention (`po_r_ortg_delta`), and (B) Playoff round &
championship profiles comparing Champions against non-champion playoff tiers.
"""
plot_playoff_translation(args...; kwargs...) = _require_makie(:plot_playoff_translation)

"""
    plot_within_star_trajectories(player_panel, rs_panel, within_res;
                                  size=(1060, 460)) -> Figure

Two-panel longitudinal decomposition: (A) franchise/star style transition trajectories
(Warriors 2014–2019, Mavericks 2020–2026, Harden's teams) and (B) within-player Mundlak
slope (`top_within`) showing how year-to-year shifts in the same star's possession time
relate to team `r_ortg`.
"""
plot_within_star_trajectories(args...; kwargs...) = _require_makie(:plot_within_star_trajectories)

"""
    plot_concentration_vs_winning(rs_panel, paired_panel; size=(1040, 460)) -> Figure

Two-panel figure comparing team-wide Herfindahl possession concentration (`top_hhi`) and
effective number of ball-handlers (`eff_handlers`) against Regular Season winning
(`w_pct`) and Playoff advancement (`po_w`).
"""
plot_concentration_vs_winning(args...; kwargs...) = _require_makie(:plot_concentration_vs_winning)
