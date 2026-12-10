module NationalTeam

using Basketball:
    normalize_position,
    position_to_group,
    fetch_cba_seasons,
    fetch_cba_player_bios,
    fetch_fiba_china_games
using DataFrames
using Distributions
using GLM
using LinearAlgebra
using MixedModels
using Random
using Statistics
using StatsBase
using StatsModels

export normalize_pinyin_key,
    canonical_team_slug,
    is_powerhouse_club,
    opponent_info,
    map_game_to_cba_season,
    competition_coach,
    lookup_crosswalk,
    is_prc_domestic_player,
    check_unavailability_note,
    POWERHOUSE_CLUB_SLUGS,
    NON_PRC_PLAYER_SLUGS,
    OPPONENT_META,
    COMPETITION_META,
    PLAYER_CROSSWALK,
    UNAVAILABILITY_NOTES,
    compute_cba_metrics,
    compute_fiba_metrics,
    build_selection_panel,
    build_translation_panel,
    audit_selection_coverage,
    fit_selection_models,
    fit_translation_models,
    compute_counterfactual_rosters,
    build_player_case_studies,
    plot_selection_rank_distribution,
    plot_selection_probability_curves,
    plot_selection_bias_forest,
    plot_snubs_and_reaches_quadrant,
    plot_cba_fiba_translation,
    plot_skill_translation_heatmap,
    plot_counterfactual_roster_gap,
    plot_coach_era_timeline

include("crosswalk.jl")
include("metrics.jl")
include("models.jl")
include("plot_stubs.jl")

end # module NationalTeam
