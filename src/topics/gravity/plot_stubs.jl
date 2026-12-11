# Plot function stubs implemented in ext/gravity_plots.jl when Makie is loaded.

"""
    plot_gravity_quadrant(player_panel; kwargs...)

Plot NBA×AWS On-Ball Perimeter Gravity vs. Off-Ball Perimeter Gravity across 2025–26 and
2026–27 regular-season players, contrasting Dual-Threat High-Gravity Hubs, Off-Ball Shooters,
4v3 Playmaking Voids (Draymond Green), and Rim-Running/Defensive Voids (Rudy Gobert)
among officially qualified NBA×AWS players.
"""
function plot_gravity_quadrant end

"""
    plot_playoff_gravity_shift(shift_df; kwargs...)

Plot 2025–26 Regular Season vs. Playoffs NBA×AWS Gravity escalation for qualified playoff
stars and rotation archetypes.
"""
function plot_playoff_gravity_shift end

"""
    plot_shot_quality_pressure(sq_res; kwargs...)

Plot NBA×AWS Defender Pressure Score vs. Expected Shot Quality and FG% Above Expected,
highlighting Stephen Curry's tough-shot resilience under elite perimeter pressure.
"""
function plot_shot_quality_pressure end

"""
    plot_lineup_gravity_paradox(lineup_res, duo_df; kwargs...)

Plot 5-man lineup Offensive Rating across Peak Gravity × Negative-Gravity Playmaking
regimes alongside key 2-man pairings (`Curry + Draymond` vs. `Draymond w/o Curry` and
`Edwards + Gobert`).
"""
function plot_lineup_gravity_paradox end

"""
    plot_game_solo_vs_pass(game_res; kwargs...)

Plot star game-level Team ORtg and Win Rate comparing high-FGA solo-scoring games
(single-coverage proxy) against high-assist pass-out games (double-team proxy) across
qualified high-gravity stars and Stephen Curry.
"""
function plot_game_solo_vs_pass end

"""
    plot_coverage_phase_diagram(phase_res, fatigue_df; kwargs...)

Plot the 2D Optimal Defensive Coverage Phase Diagram (`Single Coverage` / `Mixed` /
`Hard Double-Team`) over `(Star Single-Coverage PPP, Teammate 4v3 PPP)` with real NBA
star+lineup archetypes projected onto the plane, paired with the 48-minute fatigue ceiling curve.
"""
function plot_coverage_phase_diagram end

"""
    plot_winprob_variance_mc(mc_df; kwargs...)

Plot Monte Carlo full-game Defense Win Probability and Points-Allowed Variance across
team quality differentials (`Favorite` vs. `Underdog`), showing why favorites control
variance with single coverage while underdogs gain upset equity from extreme doubling.
"""
function plot_winprob_variance_mc end
