module Basketball

using CSV
using DataFrames
using Dates
using Distributions
using Downloads
using JSON
using LogExpFunctions
using Parquet2
using Random
using Scratch
using Statistics

# Shared data infrastructure
export canonical_schema,
    normalize_position,
    position_to_group,
    season_era,
    season_string,
    enrich_career_columns!,
    validate_seasons,
    save_seasons,
    load_seasons,
    import_bref_csv,
    default_cache_dir,
    fetch_nba_seasons,
    simulate_shooting_careers,
    fetch_nba_tracking_data,
    save_tracking_data,
    load_tracking_data,
    validate_tracking_data,
    simulate_possession_seasons,
    fetch_nba_pbp_shots,
    validate_pbp_shots,
    save_pbp_shots,
    load_pbp_shots,
    simulate_hothand_season,
    DEFAULT_FIBA_CHINA_COMPETITIONS,
    fetch_cba_seasons,
    save_cba_seasons,
    load_cba_seasons,
    validate_cba_seasons,
    fetch_cba_player_bios,
    save_cba_bios,
    load_cba_bios,
    validate_cba_bios,
    fetch_fiba_china_games,
    save_fiba_china_games,
    load_fiba_china_games,
    validate_fiba_china_games,
    simulate_nationalteam_data,
    fetch_nba_gravity_data,
    save_gravity_data,
    load_gravity_data,
    validate_gravity_data,
    simulate_gravity_dataset,
    NBA_SALARY_CAP_2027,
    normalize_player_name,
    fetch_nba_contracts,
    validate_nba_contracts,
    save_nba_contracts,
    load_nba_contracts,
    fetch_nba_player_profiles,
    validate_player_profiles,
    save_player_profiles,
    load_player_profiles,
    simulate_player_eval_dataset

# Topic submodules
export Shooting,
    Possession,
    HotHand,
    Accuracy,
    NationalTeam,
    Gravity,
    Kuminga

# Shared generic method stub implemented across topic submodules
function fixed_effects_table end

include("data/schema.jl")
include("data/io.jl")
include("data/fetch.jl")
include("data/simulate.jl")
include("data/tracking.jl")
include("data/pbp.jl")
include("data/cba_fiba.jl")
include("data/gravity.jl")
include("data/contracts.jl")
include("data/player_eval.jl")

# Topic 1: Longitudinal NBA Shooting Improvement Analysis
include("topics/shooting/Shooting.jl")

# Topic 2: Ball-Handler Possession Time vs. Team Offense & Winning
include("topics/possession/Possession.jl")

# Topic 3: Hot Hand & Shooting Streaks Analysis
include("topics/hothand/HotHand.jl")

# Topic 4: Shooting Accuracy Inference & Prediction
include("topics/accuracy/Accuracy.jl")

# Topic 5: Chinese Men's National Team Selection & CBA-to-FIBA Translation
include("topics/nationalteam/NationalTeam.jl")

# Topic 6: NBA Offensive Gravity & Defensive Coverage Game Theory
include("topics/gravity/Gravity.jl")

# Topic 7: Jonathan Kuminga Career Fit & NBA Fair Market Salary Valuation
include("topics/kuminga/Kuminga.jl")

end # module Basketball
