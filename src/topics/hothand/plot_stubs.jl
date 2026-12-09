# Makie plotting stub definitions for Basketball.HotHand (implemented in ext/hothand_plots.jl)

function _require_makie_hh(fname::Symbol)
    throw(
        ErrorException(
            "$fname requires Makie / CairoMakie. Load it first via `using CairoMakie` (or `using Makie`).",
        ),
    )
end

"""
    plot_miller_sanjurjo_bias(ms_sim, streak_probs; size=(1180, 520)) -> Figure

Two-panel mathematical illustration: (A) probability of observing a 3–6 shot streak purely
by chance under an i.i.d. Bernoulli shooter, and (B) Miller & Sanjurjo (2018) finite-sample
downward selection bias of naive conditional hit rates vs. permutation debiasing.
"""
plot_miller_sanjurjo_bias(args...; kwargs...) = _require_makie_hh(:plot_miller_sanjurjo_bias)

"""
    plot_free_throw_hothand(ft_res; size=(1180, 520)) -> Figure

Two-panel free-throw experiment: (A) Shot 1 vs. Shot 2 warm-up jump across 2-shot trips,
and (B) naive pooled vs. within-player CMH paired difference alongside within-game
permutation tests.
"""
plot_free_throw_hothand(args...; kwargs...) = _require_makie_hh(:plot_free_throw_hothand)

"""
    plot_xfg_calibration_and_zones(xfg_res; size=(1180, 520)) -> Figure

Two-panel pre-shot expected FG% (`xFG`) model validation: (A) decile reliability
calibration curve (predicted `xFG` vs. observed `FG%`), and (B) shot volume share and
conversion across NBA court zones.
"""
plot_xfg_calibration_and_zones(args...; kwargs...) = _require_makie_hh(:plot_xfg_calibration_and_zones)

"""
    plot_heat_check_vs_hothand(fg_streaks; size=(1180, 540)) -> Figure

Two-panel decomposition of within-game FG streaks (`<=-3` to `>=+3`): (A) raw FG% vs.
expected shot difficulty `xFG%` (the Heat Check effect), and (B) difficulty-adjusted
excess shooting residual (`FG% - xFG%`) with conditional-Bernoulli 95% confidence bars.
"""
plot_heat_check_vs_hothand(args...; kwargs...) = _require_makie_hh(:plot_heat_check_vs_hothand)

"""
    plot_shot_type_and_decay(subgroups_df; size=(1180, 520)) -> Figure

Two-panel heterogeneity forest plot: (A) difficulty-adjusted previous-make effect (`logit`
and percentage points) by shot type (`3PT`, `Mid-Range`, `Rim`, `Pullup`), and (B) decay
across time elapsed since the previous shot (`<60s`, `60–180s`, `180–360s`, `>360s`).
"""
plot_shot_type_and_decay(args...; kwargs...) = _require_makie_hh(:plot_shot_type_and_decay)

"""
    plot_game_overdispersion_and_hmm(overdisp_all, overdisp_3p, overdisp_ft, hmm_all;
                                     size=(1180, 520)) -> Figure

Two-panel latent state summary: (A) standardized game-level shooting residuals `Z_ig`
against the exact `Normal(0, 1)` independence null, and (B) estimated game-to-game
heterogeneity `sigma_game` (95% profile CIs) and 2-state HMM Normal vs. Zone conversion.
"""
plot_game_overdispersion_and_hmm(args...; kwargs...) = _require_makie_hh(:plot_game_overdispersion_and_hmm)

"""
    plot_curry_vs_giannis_profile(curry_case, giannis_case, league_df; size=(1180, 540)) -> Figure

Two-panel star comparison: (A) Stephen Curry vs. Giannis Antetokounmpo across shot mix,
Heat Check penalty (`Delta xFG`), residual hot hand, and game volatility, and (B) league
high-volume scorers scatter of Heat Check penalty vs. game-to-game `sigma_game`.
"""
plot_curry_vs_giannis_profile(args...; kwargs...) = _require_makie_hh(:plot_curry_vs_giannis_profile)

"""
    plot_zone_game_timelines(curry_case, giannis_case; size=(1180, 540)) -> Figure

Two-panel shot-by-shot anatomical timeline of Stephen Curry's and Giannis Antetokounmpo's
hottest 2024–25 games, plotting cumulative excess makes (`sum (made - xFG)`) alongside the
2-state HMM smoothed posterior `P(Zone)`.
"""
plot_zone_game_timelines(args...; kwargs...) = _require_makie_hh(:plot_zone_game_timelines)
