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
    simulate_shooting_careers

# Topic submodules
export Shooting

include("data/schema.jl")
include("data/io.jl")
include("data/fetch.jl")
include("data/simulate.jl")

# Topic 1: Longitudinal NBA Shooting Improvement Analysis
include("topics/shooting/Shooting.jl")

end # module Basketball
