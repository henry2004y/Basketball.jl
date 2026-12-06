# Canonical player-season schema and career feature engineering shared across topics

const REQUIRED_BASE_COLUMNS = (
    :player_id,
    :player_name,
    :season,
    :age,
    :position,
    :games,
    :minutes,
    :fgm,
    :fga,
    :fg3m,
    :fg3a,
    :ftm,
    :fta,
    :points,
)

const CANONICAL_COLUMNS = (
    :player_id,
    :player_name,
    :season,
    :age,
    :experience,
    :seasons_played,
    :rookie_season,
    :rookie_observed,
    :entry_age,
    :career_length,
    :position,
    :position_group,
    :era,
    :games,
    :minutes,
    :fgm,
    :fga,
    :fg3m,
    :fg3a,
    :fg2m,
    :fg2a,
    :ftm,
    :fta,
    :points,
)

"""
    canonical_schema()

Return the tuple of canonical column names expected in `Basketball.jl` player-season Parquet files.
"""
canonical_schema() = CANONICAL_COLUMNS

"""
    normalize_position(pos) -> String

Normalize raw basketball position labels (e.g. `"PG-SG"`, `"G-F"`, `"Forward"`, `"C-F"`)
into compact standard tags (`"PG"`, `"SG"`, `"SF"`, `"PF"`, `"C"`, `"G"`, `"G-F"`, `"F"`, `"F-C"`, `"UNK"`).
"""
function normalize_position(pos)::String
    ismissing(pos) && return "UNK"
    s = uppercase(strip(String(pos)))
    isempty(s) && return "UNK"

    # Exact five-position tags or hyphenated hybrids (take primary or hybrid)
    s in ("PG", "SG", "SF", "PF", "C") && return s
    if startswith(s, "PG")
        return "PG"
    elseif startswith(s, "SG")
        return "SG"
    elseif startswith(s, "SF")
        return "SF"
    elseif startswith(s, "PF")
        return "PF"
    elseif s == "C-F" || s == "C-PF" || s == "CENTER-FORWARD" || s == "CENTER"
        return "C"
    elseif s == "F-C" || s == "PF-C" || s == "FORWARD-CENTER"
        return "F-C"
    elseif s == "F-G" || s == "FORWARD-GUARD"
        return "F-G"
    elseif s == "G-F" || s == "GUARD-FORWARD"
        return "G-F"
    elseif s == "G" || s == "GUARD"
        return "G"
    elseif s == "F" || s == "FORWARD"
        return "F"
    end
    return "UNK"
end

"""
    position_to_group(pos) -> String

Map a position string into the three standard NBA position groups: `"Guard"`, `"Forward"`,
`"Center"`, or `"Unknown"`.
"""
function position_to_group(pos)::String
    p = normalize_position(pos)
    if p in ("PG", "SG", "G", "G-F")
        return "Guard"
    elseif p in ("SF", "PF", "F", "F-G", "F-C")
        return "Forward"
    elseif p == "C"
        return "Center"
    else
        return "Unknown"
    end
end

"""
    season_era(season::Integer) -> String

Classify an NBA season ending year into historical shooting eras.
"""
function season_era(season::Integer)::String
    if season < 1980
        return "Pre-3PT (<1980)"
    elseif season <= 1994
        return "Early 3PT (1980-1994)"
    elseif season <= 2004
        return "ISO Era (1995-2004)"
    elseif season <= 2014
        return "Pace & Space (2005-2014)"
    else
        return "Modern 3PT (2015+)"
    end
end

"""
    season_string(season::Integer) -> String

Convert a 4-digit season ending year (e.g. `2025`) to NBA season string format (`"2024-25"`).
"""
function season_string(season::Integer)::String
    start_year = season - 1
    end_short = mod(season, 100)
    return string(start_year, "-", lpad(end_short, 2, '0'))
end

"""
    enrich_career_columns!(df::DataFrame; min_observed_season=nothing) -> DataFrame

Populate canonical career and shooting columns (`fg2m`, `fg2a`, `rookie_season`,
`rookie_observed`, `experience`, `seasons_played`, `career_length`, `entry_age`,
`position`, `position_group`, `era`) on a player-season `DataFrame`.

If `rookie_season` is already present (e.g. from NBA Stats `FROM_YEAR`), it is preserved
so veterans active at the start of a season window retain their true NBA experience.
"""
function enrich_career_columns!(
    df::DataFrame;
    min_observed_season::Union{Nothing, Int} = nothing,
)::DataFrame
    nrow(df) == 0 && return df

    # Ensure string / numeric base types
    df.player_id = String.(df.player_id)
    df.player_name = String.(df.player_name)
    df.season = Int.(df.season)
    df.position = normalize_position.(df.position)
    df.position_group = position_to_group.(df.position)
    df.era = season_era.(df.season)

    df.games = Int.(coalesce.(df.games, 0))
    df.minutes = Float64.(coalesce.(df.minutes, 0.0))
    df.fgm = Int.(coalesce.(df.fgm, 0))
    df.fga = Int.(coalesce.(df.fga, 0))
    df.fg3m = Int.(coalesce.(df.fg3m, 0))
    df.fg3a = Int.(coalesce.(df.fg3a, 0))
    df.ftm = Int.(coalesce.(df.ftm, 0))
    df.fta = Int.(coalesce.(df.fta, 0))
    df.points = Int.(coalesce.(df.points, 0))

    df.fg2m = max.(df.fgm .- df.fg3m, 0)
    df.fg2a = max.(df.fga .- df.fg3a, 0)

    # Normalize age column to Union{Missing, Int}
    age_col = Vector{Union{Missing, Int}}(undef, nrow(df))
    for i in 1:nrow(df)
        v = df.age[i]
        if ismissing(v) || (v isa AbstractFloat && isnan(v))
            age_col[i] = missing
        else
            age_col[i] = round(Int, v)
        end
    end
    df.age = age_col

    sort!(df, [:player_id, :season])

    obs_min = isnothing(min_observed_season) ? minimum(df.season) : min_observed_season
    has_rookie = hasproperty(df, :rookie_season)

    n = nrow(df)
    rookie_season_col = Vector{Int}(undef, n)
    rookie_observed_col = Vector{Bool}(undef, n)
    experience_col = Vector{Int}(undef, n)
    seasons_played_col = Vector{Int}(undef, n)
    career_length_col = Vector{Int}(undef, n)
    entry_age_col = Vector{Union{Missing, Int}}(undef, n)

    # Group by player_id in a single pass (already sorted by player_id, season)
    i = 1
    while i <= n
        pid = df.player_id[i]
        j = i
        while j < n && df.player_id[j + 1] == pid
            j += 1
        end
        idxs = i:j
        first_obs_season = df.season[i]

        r_season = first_obs_season
        if has_rookie
            known_vals = [
                Int(df.rookie_season[k]) for k in idxs if
                !ismissing(df.rookie_season[k]) && Int(df.rookie_season[k]) > 1940
            ]
            if !isempty(known_vals)
                r_season = min(first_obs_season, minimum(known_vals))
            end
        end

        r_obs = (r_season >= obs_min) && (first_obs_season == r_season)
        c_len = length(idxs)

        # Estimate entry_age from age - (season - r_season) across non-missing age rows
        est_entry_ages = Int[]
        for k in idxs
            a = df.age[k]
            if !ismissing(a)
                push!(est_entry_ages, a - (df.season[k] - r_season))
            end
        end
        e_age = isempty(est_entry_ages) ? missing : round(Int, median(est_entry_ages))

        for (rank_idx, k) in enumerate(idxs)
            rookie_season_col[k] = r_season
            rookie_observed_col[k] = r_obs
            experience_col[k] = max(1, df.season[k] - r_season + 1)
            seasons_played_col[k] = rank_idx
            career_length_col[k] = c_len
            entry_age_col[k] = e_age
        end

        i = j + 1
    end

    df.rookie_season = rookie_season_col
    df.rookie_observed = rookie_observed_col
    df.experience = experience_col
    df.seasons_played = seasons_played_col
    df.career_length = career_length_col
    df.entry_age = entry_age_col

    # Reorder canonical columns first, preserving any extra columns at the end
    extra_cols = [c for c in propertynames(df) if !(c in CANONICAL_COLUMNS)]
    select!(df, collect(CANONICAL_COLUMNS), extra_cols...)
    return df
end

"""
    validate_seasons(df::AbstractDataFrame) -> Bool

Validate that `df` conforms to the canonical player-season schema:
- All canonical columns present
- Unique `(player_id, season)` keys
- Valid shooting counts (`0 <= makes <= attempts`)
"""
function validate_seasons(df::AbstractDataFrame)::Bool
    missing_cols = [c for c in CANONICAL_COLUMNS if !hasproperty(df, c)]
    if !isempty(missing_cols)
        throw(ArgumentError("Missing canonical columns: $(join(missing_cols, ", "))"))
    end

    nrow(df) == 0 && return true

    # Check uniqueness of (player_id, season)
    seen = Set{Tuple{String, Int}}()
    sizehint!(seen, nrow(df))
    for i in 1:nrow(df)
        key = (String(df.player_id[i]), Int(df.season[i]))
        if key in seen
            throw(ArgumentError("Duplicate (player_id, season) key found: $key"))
        end
        push!(seen, key)
    end

    # Check shooting count invariants
    for (makes_col, att_col) in ((:ftm, :fta), (:fg3m, :fg3a), (:fgm, :fga), (:fg2m, :fg2a))
        makes = df[!, makes_col]
        atts = df[!, att_col]
        for i in 1:nrow(df)
            if makes[i] < 0 || atts[i] < 0 || makes[i] > atts[i]
                throw(
                    ArgumentError(
                        "Invalid counts at row $i: $makes_col=$(makes[i]), $att_col=$(atts[i])",
                    ),
                )
            end
        end
    end

    return true
end
