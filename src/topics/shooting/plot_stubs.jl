# Plotting stubs dispatched by ext/BasketballMakieExt.jl when Makie / CairoMakie is loaded

function _makie_required_error(fn_name::Symbol)
    throw(
        ErrorException(
            "`$fn_name` requires a Makie backend (e.g. `using CairoMakie`). " *
            "Load `CairoMakie` or `GLMakie` to enable `BasketballMakieExt`.",
        ),
    )
end

"""
    plot_survivorship_illusion(df; metric=:ft, kwargs...)

Two-panel Makie figure contrasting the naive cross-sectional shooting curve against
career-longevity-stratified curves to visualize survivorship bias. Requires `Makie`/`CairoMakie`.
"""
function plot_survivorship_illusion(args...; kwargs...)
    _makie_required_error(:plot_survivorship_illusion)
end

"""
    plot_aging_curve(res; factor_res=nothing, baseline_probs=[0.65, 0.75, 0.85], kwargs...)

Plot the fitted longitudinal within-player shooting trajectory with 95% CI bands across
representative rookie skill tiers. Requires `Makie`/`CairoMakie`.
"""
function plot_aging_curve(args...; kwargs...)
    _makie_required_error(:plot_aging_curve)
end

"""
    plot_improvement_heterogeneity(res; highlight_players=String[], kwargs...)

Two-panel figure showing the distribution of player-specific career improvement slopes
(BLUPs) and the relationship between rookie baseline talent and career improvement.
Requires `Makie`/`CairoMakie`.
"""
function plot_improvement_heterogeneity(args...; kwargs...)
    _makie_required_error(:plot_improvement_heterogeneity)
end

"""
    plot_player_trajectories(df, res, players; metric=:ft, kwargs...)

Small-multiples figure of individual NBA player careers comparing observed seasonal shooting
percentages (sized by attempts, with binomial error bars) against the GLMM smoothed true-skill
trajectory. Requires `Makie`/`CairoMakie`.
"""
function plot_player_trajectories(args...; kwargs...)
    _makie_required_error(:plot_player_trajectories)
end

"""
    plot_position_comparison(res_ft, res_3p; kwargs...)

Side-by-side longitudinal trajectory comparison across Guards, Wings, and Bigs for FT% and 3P%.
Requires `Makie`/`CairoMakie`.
"""
function plot_position_comparison(args...; kwargs...)
    _makie_required_error(:plot_position_comparison)
end

"""
    plot_era_drift(df; kwargs...)

Plot historical NBA league-wide FT%, 3P%, and 3PAr trends over seasons.
Requires `Makie`/`CairoMakie`.
"""
function plot_era_drift(args...; kwargs...)
    _makie_required_error(:plot_era_drift)
end
