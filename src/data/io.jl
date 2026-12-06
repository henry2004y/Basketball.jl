# Parquet I/O and Basketball-Reference CSV ingestion

function _materialize_for_parquet(df::AbstractDataFrame)::DataFrame
    out = DataFrame()
    for name in propertynames(df)
        col = df[!, name]
        if col isa AbstractVector{Union{Missing, Int}}
            out[!, name] = Vector{Union{Missing, Int}}(col)
        elseif eltype(col) <: Integer && !(eltype(col) <: Bool)
            out[!, name] = Vector{Int}(col)
        elseif eltype(col) <: Bool
            out[!, name] = Vector{Bool}(col)
        elseif eltype(col) <: AbstractFloat
            out[!, name] = Vector{Float64}(col)
        elseif eltype(col) <: AbstractString
            out[!, name] = Vector{String}(col)
        elseif Missing <: eltype(col)
            T = nonmissingtype(eltype(col))
            if T <: Integer && !(T <: Bool)
                out[!, name] = Vector{Union{Missing, Int}}(col)
            elseif T <: AbstractFloat
                out[!, name] = Vector{Union{Missing, Float64}}(col)
            elseif T <: AbstractString
                out[!, name] = Vector{Union{Missing, String}}(col)
            else
                out[!, name] = collect(col)
            end
        else
            out[!, name] = collect(col)
        end
    end
    return out
end

function _tighten_column(col, ::Type{T}) where {T}
    if any(ismissing, col)
        return Vector{Union{Missing, T}}(col)
    else
        return T[T(x) for x in col]
    end
end

"""
    save_seasons(path::AbstractString, df::AbstractDataFrame) -> String

Validate `df` against the canonical player-season schema and write it as a Parquet file
via `Parquet2.jl`. Returns `path`.
"""
function save_seasons(path::AbstractString, df::AbstractDataFrame)::String
    validate_seasons(df)
    dir = dirname(abspath(path))
    isdir(dir) || mkpath(dir)
    clean_df = _materialize_for_parquet(df)
    Parquet2.writefile(path, clean_df)
    return String(path)
end

"""
    load_seasons(path::AbstractString) -> DataFrame

Load a canonical player-season Parquet file via `Parquet2.jl`, tightening column types
and verifying schema invariants.
"""
function load_seasons(path::AbstractString)::DataFrame
    isfile(path) || throw(ArgumentError("Parquet file does not exist: $path"))
    # Read into memory buffer to avoid Windows mmap file-locking issues
    ds = Parquet2.Dataset(read(path))
    df = DataFrame(ds; copycols = true)
    close(ds)

    # Tighten Parquet2 nullable vectors back to concrete types where non-missing
    str_cols = (:player_id, :player_name, :position, :position_group, :era)
    int_cols = (
        :season,
        :experience,
        :seasons_played,
        :rookie_season,
        :career_length,
        :games,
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
    opt_int_cols = (:age, :entry_age)

    for c in str_cols
        hasproperty(df, c) && (df[!, c] = String.(coalesce.(df[!, c], "")))
    end
    if hasproperty(df, :position)
        df.position = normalize_position.(df.position)
        df.position_group = position_to_group.(df.position)
    end
    for c in int_cols
        hasproperty(df, c) && (df[!, c] = Int.(coalesce.(df[!, c], 0)))
    end
    for c in opt_int_cols
        if hasproperty(df, c)
            v = Vector{Union{Missing, Int}}(undef, nrow(df))
            for i in 1:nrow(df)
                x = df[i, c]
                v[i] = ismissing(x) ? missing : Int(x)
            end
            df[!, c] = v
        end
    end
    if hasproperty(df, :rookie_observed)
        df.rookie_observed = Bool.(coalesce.(df.rookie_observed, false))
    end
    if hasproperty(df, :minutes)
        df.minutes = Float64.(coalesce.(df.minutes, 0.0))
    end

    validate_seasons(df)
    return df
end

function _find_column(df::DataFrame, candidates::Tuple{Vararg{Symbol}})
    lower_map = Dict(lowercase(String(c)) => c for c in propertynames(df))
    for cand in candidates
        key = lowercase(String(cand))
        haskey(lower_map, key) && return lower_map[key]
    end
    return nothing
end

function _safe_int(val, default::Int = 0)::Int
    ismissing(val) && return default
    val isa Integer && return Int(val)
    if val isa AbstractFloat
        return isnan(val) ? default : round(Int, val)
    end
    s = strip(String(val))
    (isempty(s) || uppercase(s) == "NA") && return default
    parsed = tryparse(Float64, s)
    return isnothing(parsed) ? default : round(Int, parsed)
end

function _safe_opt_int(val)::Union{Missing, Int}
    ismissing(val) && return missing
    val isa Integer && return Int(val)
    if val isa AbstractFloat
        return isnan(val) ? missing : round(Int, val)
    end
    s = strip(String(val))
    (isempty(s) || uppercase(s) == "NA") && return missing
    parsed = tryparse(Float64, s)
    return isnothing(parsed) ? missing : round(Int, parsed)
end

function _safe_float(val, default::Float64 = 0.0)::Float64
    ismissing(val) && return default
    val isa Real && return isnan(Float64(val)) ? default : Float64(val)
    s = strip(String(val))
    (isempty(s) || uppercase(s) == "NA") && return default
    parsed = tryparse(Float64, s)
    return isnothing(parsed) ? default : parsed
end

const COMBINED_TEAM_TAGS = Set(["TOT", "2TM", "3TM", "4TM", "5TM", "6TM"])

"""
    import_bref_csv(csv_path::AbstractString; parquet_out=nothing, leagues=["NBA"]) -> DataFrame

Import a Basketball-Reference or Kaggle `Player Totals.csv` file into the canonical
`Basketball.jl` player-season schema, deduplicating multi-team traded seasons
(`TOT` / `2TM` / `3TM` rows or summing individual team splits).

Optionally writes the resulting canonical table to `parquet_out`.
"""
function import_bref_csv(
    csv_path::AbstractString;
    parquet_out::Union{Nothing, AbstractString} = nothing,
    leagues::AbstractVector{<:AbstractString} = ["NBA"],
)::DataFrame
    isfile(csv_path) || throw(ArgumentError("CSV file does not exist: $csv_path"))
    raw = CSV.read(csv_path, DataFrame; missingstring = ["", "NA", "NaN", "null"])

    col_pid = _find_column(raw, (:player_id, :seas_id_player, :bbref_id, Symbol("player-additional")))
    col_name = _find_column(raw, (:player, :player_name, :name))
    col_season = _find_column(raw, (:season, :year))
    col_age = _find_column(raw, (:age,))
    col_pos = _find_column(raw, (:pos, :position))
    col_tm = _find_column(raw, (:tm, :team, :team_id))
    col_lg = _find_column(raw, (:lg, :league))
    col_g = _find_column(raw, (:g, :gp, :games))
    col_mp = _find_column(raw, (:mp, :min, :minutes))
    col_fg = _find_column(raw, (:fg, :fgm))
    col_fga = _find_column(raw, (:fga,))
    col_fg3 = _find_column(raw, (:x3p, Symbol("3p"), :fg3, :fg3m))
    col_fg3a = _find_column(raw, (:x3pa, Symbol("3pa"), :fg3a))
    col_ft = _find_column(raw, (:ft, :ftm))
    col_fta = _find_column(raw, (:fta,))
    col_pts = _find_column(raw, (:pts, :points))

    isnothing(col_name) && throw(ArgumentError("Could not find player name column in CSV"))
    isnothing(col_season) && throw(ArgumentError("Could not find season column in CSV"))

    # Filter leagues if column present
    if !isnothing(col_lg) && !isempty(leagues)
        allowed = Set(uppercase.(String.(leagues)))
        raw = filter(r -> !ismissing(r[col_lg]) && uppercase(strip(String(r[col_lg]))) in allowed, raw)
    end

    # Build normalized working table before deduplicating multi-team seasons
    n = nrow(raw)
    pid_vec = Vector{String}(undef, n)
    name_vec = Vector{String}(undef, n)
    season_vec = Vector{Int}(undef, n)
    age_vec = Vector{Union{Missing, Int}}(undef, n)
    pos_vec = Vector{String}(undef, n)
    tm_vec = Vector{String}(undef, n)
    g_vec = Vector{Int}(undef, n)
    mp_vec = Vector{Float64}(undef, n)
    fgm_vec = Vector{Int}(undef, n)
    fga_vec = Vector{Int}(undef, n)
    fg3m_vec = Vector{Int}(undef, n)
    fg3a_vec = Vector{Int}(undef, n)
    ftm_vec = Vector{Int}(undef, n)
    fta_vec = Vector{Int}(undef, n)
    pts_vec = Vector{Int}(undef, n)

    for i in 1:n
        nm = strip(replace(String(coalesce(raw[i, col_name], "")), "*" => ""))
        name_vec[i] = nm
        pid_vec[i] = if !isnothing(col_pid) && !ismissing(raw[i, col_pid])
            strip(String(raw[i, col_pid]))
        else
            lowercase(replace(nm, r"[^a-zA-Z0-9]+" => "_"))
        end
        season_vec[i] = _safe_int(raw[i, col_season])
        age_vec[i] = isnothing(col_age) ? missing : _safe_opt_int(raw[i, col_age])
        pos_vec[i] = isnothing(col_pos) ? "UNK" : normalize_position(raw[i, col_pos])
        tm_vec[i] = isnothing(col_tm) ? "" : uppercase(strip(String(coalesce(raw[i, col_tm], ""))))
        g_vec[i] = isnothing(col_g) ? 0 : _safe_int(raw[i, col_g])
        mp_vec[i] = isnothing(col_mp) ? 0.0 : _safe_float(raw[i, col_mp])
        fgm_vec[i] = isnothing(col_fg) ? 0 : _safe_int(raw[i, col_fg])
        fga_vec[i] = isnothing(col_fga) ? 0 : _safe_int(raw[i, col_fga])
        fg3m_vec[i] = isnothing(col_fg3) ? 0 : _safe_int(raw[i, col_fg3])
        fg3a_vec[i] = isnothing(col_fg3a) ? 0 : _safe_int(raw[i, col_fg3a])
        ftm_vec[i] = isnothing(col_ft) ? 0 : _safe_int(raw[i, col_ft])
        fta_vec[i] = isnothing(col_fta) ? 0 : _safe_int(raw[i, col_fta])
        pts_vec[i] = isnothing(col_pts) ? 0 : _safe_int(raw[i, col_pts])
    end

    work = DataFrame(
        player_id = pid_vec,
        player_name = name_vec,
        season = season_vec,
        age = age_vec,
        position = pos_vec,
        team = tm_vec,
        games = g_vec,
        minutes = mp_vec,
        fgm = fgm_vec,
        fga = fga_vec,
        fg3m = fg3m_vec,
        fg3a = fg3a_vec,
        ftm = ftm_vec,
        fta = fta_vec,
        points = pts_vec,
    )
    filter!(r -> r.season > 0 && !isempty(r.player_id), work)

    # Deduplicate (player_id, season): prefer combined TOT/2TM/3TM row; else sum splits
    out_rows = NamedTuple[]
    for sdf in groupby(work, [:player_id, :season])
        if nrow(sdf) == 1
            r = sdf[1, :]
            push!(
                out_rows,
                (
                    player_id = r.player_id,
                    player_name = r.player_name,
                    season = r.season,
                    age = r.age,
                    position = r.position,
                    games = r.games,
                    minutes = r.minutes,
                    fgm = r.fgm,
                    fga = r.fga,
                    fg3m = r.fg3m,
                    fg3a = r.fg3a,
                    ftm = r.ftm,
                    fta = r.fta,
                    points = r.points,
                ),
            )
        else
            comb_idx = findfirst(t -> t in COMBINED_TEAM_TAGS, sdf.team)
            if !isnothing(comb_idx)
                r = sdf[comb_idx, :]
                push!(
                    out_rows,
                    (
                        player_id = r.player_id,
                        player_name = r.player_name,
                        season = r.season,
                        age = r.age,
                        position = r.position,
                        games = r.games,
                        minutes = r.minutes,
                        fgm = r.fgm,
                        fga = r.fga,
                        fg3m = r.fg3m,
                        fg3a = r.fg3a,
                        ftm = r.ftm,
                        fta = r.fta,
                        points = r.points,
                    ),
                )
            else
                # No combined row: sum splits and take position from highest-minutes team
                best_i = argmax(sdf.minutes)
                ages = collect(skipmissing(sdf.age))
                push!(
                    out_rows,
                    (
                        player_id = sdf.player_id[1],
                        player_name = sdf.player_name[1],
                        season = sdf.season[1],
                        age = isempty(ages) ? missing : first(ages),
                        position = sdf.position[best_i],
                        games = sum(sdf.games),
                        minutes = sum(sdf.minutes),
                        fgm = sum(sdf.fgm),
                        fga = sum(sdf.fga),
                        fg3m = sum(sdf.fg3m),
                        fg3a = sum(sdf.fg3a),
                        ftm = sum(sdf.ftm),
                        fta = sum(sdf.fta),
                        points = sum(sdf.points),
                    ),
                )
            end
        end
    end

    df = DataFrame(out_rows)
    enrich_career_columns!(df)
    validate_seasons(df)

    if !isnothing(parquet_out)
        save_seasons(parquet_out, df)
    end
    return df
end
