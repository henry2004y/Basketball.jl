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
    simulate_hothand_season

# Topic submodules
export Shooting,
    Possession,
    HotHand,
    Accuracy

# Shared generic method stub implemented across topic submodules
function fixed_effects_table end

include("data/schema.jl")
include("data/io.jl")
include("data/fetch.jl")
include("data/simulate.jl")
include("data/tracking.jl")
include("data/pbp.jl")

# Topic 1: Longitudinal NBA Shooting Improvement Analysis
include("topics/shooting/Shooting.jl")

# Topic 2: Ball-Handler Possession Time vs. Team Offense & Winning
include("topics/possession/Possession.jl")

# Topic 3: Hot Hand & Shooting Streaks Analysis
include("topics/hothand/HotHand.jl")

# Topic 4: Shooting Accuracy Inference & Prediction
include("topics/accuracy/Accuracy.jl")

end # module Basketball
