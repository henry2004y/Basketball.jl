# Optional remote fetchers for NBA Stats (1996-2025 default) & SportsDataverse Parquet

const NBA_STATS_HEADERS = [
    "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept" => "application/json, text/plain, */*",
    "Accept-Language" => "en-US,en;q=0.9",
    "Referer" => "https://www.nba.com/",
    "Origin" => "https://www.nba.com",
    "x-nba-stats-origin" => "stats",
    "x-nba-stats-token" => "true",
    "Connection" => "keep-alive",
]

"""
    default_cache_dir() -> String

Return the default local Scratch cache directory for downloaded NBA Parquet files.
"""
default_cache_dir() = @get_scratch!("nba_data")

function _download_json(
    url::AbstractString;
    headers = NBA_STATS_HEADERS,
    timeout::Real = 45.0,
    retries::Int = 3,
)
    last_err = nothing
    for attempt in 1:retries
        try
            io = IOBuffer()
            Downloads.download(url, io; headers = headers, timeout = Float64(timeout))
            return JSON.parse(String(take!(io)))
        catch e
            last_err = e
            if attempt < retries
                wait_s = 1.5 * attempt
                @warn "Request failed (attempt $attempt/$retries); retrying in $(wait_s)s..." url = url
                sleep(wait_s)
            end
        end
    end
    throw(last_err)
end

function _parse_nba_resultset(json_obj)::DataFrame
    rs = haskey(json_obj, "resultSets") ? json_obj["resultSets"][1] : json_obj["resultSet"]
    headers = Symbol.(String.(rs["headers"]))
    rows = rs["rowSet"]
    n = length(rows)
    cols = Dict{Symbol, Vector{Any}}(h => Vector{Any}(undef, n) for h in headers)
    for (i, row) in enumerate(rows)
        for (j, h) in enumerate(headers)
            val = row[j]
            cols[h][i] = isnothing(val) ? missing : val
        end
    end
    return DataFrame([h => cols[h] for h in headers])
end

function _fetch_nba_player_metadata(latest_season::Int)::Tuple{Dict{String, Int}, Dict{String, String}}
    sstr = season_string(latest_season)
    rookie_map = Dict{String, Int}()
    pos_map = Dict{String, String}()

    # 1. commonallplayers gives accurate FROM_YEAR for all historical NBA players
    url_all = "https://stats.nba.com/stats/commonallplayers?IsOnlyCurrentSeason=0&LeagueID=00&Season=$(sstr)"
    try
        js = _download_json(url_all)
        df = _parse_nba_resultset(js)
        for r in eachrow(df)
            pid = string(r.PERSON_ID)
            fy = _safe_opt_int(r.FROM_YEAR)
            if !ismissing(fy) && fy >= 1946
                # FROM_YEAR = 1996 corresponds to 1996-97 season (ending year 1997)
                rookie_map[pid] = fy + 1
            end
        end
    catch e
        @warn "Could not fetch NBA commonallplayers metadata; falling back to observed debut seasons" exception = e
    end

    # 2. playerindex gives historical positions for every NBA player
    url_idx = "https://stats.nba.com/stats/playerindex?College=&Country=&DraftPick=&DraftRound=&DraftYear=&Height=&Historical=1&LeagueID=00&Season=$(sstr)&SeasonType=Regular+Season&TeamID=0&Weight="
    try
        sleep(0.4)
        js = _download_json(url_idx)
        df = _parse_nba_resultset(js)
        for r in eachrow(df)
            pid = string(r.PERSON_ID)
            if hasproperty(df, :POSITION) && !ismissing(r.POSITION)
                pos_map[pid] = normalize_position(r.POSITION)
            end
            if !haskey(rookie_map, pid) && hasproperty(df, :FROM_YEAR)
                fy = _safe_opt_int(r.FROM_YEAR)
                if !ismissing(fy) && fy >= 1946
                    rookie_map[pid] = fy + 1
                end
            end
        end
    catch e
        @warn "Could not fetch NBA playerindex positions; positions will default to UNK" exception = e
    end

    return rookie_map, pos_map
end

function _fetch_nba_stats_season(season::Int)::DataFrame
    sstr = season_string(season)
    url =
        "https://stats.nba.com/stats/leaguedashplayerstats?" *
        "College=&Conference=&Country=&DateFrom=&DateTo=&Division=&DraftPick=&DraftYear=&" *
        "GameScope=&GameSegment=&Height=&ISTRound=&LastNGames=0&LeagueID=00&Location=&" *
        "MeasureType=Base&Month=0&OpponentTeamID=0&Outcome=&PORound=0&PaceAdjust=N&" *
        "PerMode=Totals&Period=0&PlayerExperience=&PlayerPosition=&PlusMinus=N&Rank=N&" *
        "Season=$(sstr)&SeasonSegment=&SeasonType=Regular+Season&ShotClockRange=&" *
        "StarterBench=&TeamID=0&VsConference=&VsDivision=&Weight="
    js = _download_json(url)
    raw = _parse_nba_resultset(js)
    n = nrow(raw)
    return DataFrame(
        player_id = [string(raw.PLAYER_ID[i]) for i in 1:n],
        player_name = [String(coalesce(raw.PLAYER_NAME[i], "")) for i in 1:n],
        season = fill(season, n),
        age = [_safe_opt_int(raw.AGE[i]) for i in 1:n],
        position = fill("UNK", n),
        games = [_safe_int(raw.GP[i]) for i in 1:n],
        minutes = [_safe_float(raw.MIN[i]) for i in 1:n],
        fgm = [_safe_int(raw.FGM[i]) for i in 1:n],
        fga = [_safe_int(raw.FGA[i]) for i in 1:n],
        fg3m = [_safe_int(raw.FG3M[i]) for i in 1:n],
        fg3a = [_safe_int(raw.FG3A[i]) for i in 1:n],
        ftm = [_safe_int(raw.FTM[i]) for i in 1:n],
        fta = [_safe_int(raw.FTA[i]) for i in 1:n],
        points = [_safe_int(raw.PTS[i]) for i in 1:n],
    )
end

function _parse_roster_exp(val)::Union{Missing, Int}
    ismissing(val) && return missing
    s = uppercase(strip(String(val)))
    isempty(s) && return missing
    s == "R" && return 0
    return _safe_opt_int(s)
end

function _fetch_sportsdataverse_season(season::Int, raw_dir::AbstractString)::DataFrame
    stats_url = "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/nba_stats_player_season_stats/player_season_stats_$(season).parquet"
    roster_url = "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/nba_stats_rosters/rosters_$(season).parquet"

    local_stats = joinpath(raw_dir, "sdv_nba_stats_$(season).parquet")
    local_roster = joinpath(raw_dir, "sdv_nba_rosters_$(season).parquet")

    isfile(local_stats) || Downloads.download(stats_url, local_stats)
    if !isfile(local_roster)
        try
            Downloads.download(roster_url, local_roster)
        catch e
            @warn "Roster parquet unavailable for season $season" exception = e
        end
    end

    ds = Parquet2.Dataset(read(local_stats))
    raw = DataFrame(ds; copycols = true)
    close(ds)

    filter!(raw) do r
        st = ismissing(r.season_type) ? "" : lowercase(strip(String(r.season_type)))
        mt = ismissing(r.measure_type) ? "" : lowercase(strip(String(r.measure_type)))
        pm = ismissing(r.per_mode) ? "" : lowercase(strip(String(r.per_mode)))
        st == "regular-season" && mt == "base" && pm == "totals"
    end

    # Deduplicate by player_id if multiple rows exist (keep highest games/minutes row)
    if nrow(raw) > 0
        sort!(raw, [:player_id, :gp, :min]; rev = [false, true, true])
        unique!(raw, :player_id)
    end

    # Optional roster lookup for exact position & rookie_season (from NBA official `exp`)
    pos_map = Dict{String, String}()
    rookie_map = Dict{String, Int}()
    if isfile(local_roster)
        ds_r = Parquet2.Dataset(read(local_roster))
        rost = DataFrame(ds_r; copycols = true)
        close(ds_r)
        for r in eachrow(rost)
            ismissing(r.player_id) && continue
            pid = string(Int(round(Float64(r.player_id))))
            if hasproperty(rost, :position) && !ismissing(r.position)
                pos_map[pid] = normalize_position(r.position)
            end
            if hasproperty(rost, :exp) && !ismissing(r.exp)
                e_yr = _parse_roster_exp(r.exp)
                if !ismissing(e_yr) && e_yr >= 0
                    rookie_map[pid] = season - e_yr
                end
            end
        end
    end

    n = nrow(raw)
    pids = [string(Int(round(Float64(raw.player_id[i])))) for i in 1:n]
    return DataFrame(
        player_id = pids,
        player_name = [String(coalesce(raw.player_name[i], "")) for i in 1:n],
        season = fill(season, n),
        age = [_safe_opt_int(raw.age[i]) for i in 1:n],
        rookie_season = [get(rookie_map, pids[i], missing) for i in 1:n],
        position = [get(pos_map, pids[i], "UNK") for i in 1:n],
        games = [_safe_int(raw.gp[i]) for i in 1:n],
        minutes = [_safe_float(raw.min[i]) for i in 1:n],
        fgm = [_safe_int(raw.fgm[i]) for i in 1:n],
        fga = [_safe_int(raw.fga[i]) for i in 1:n],
        fg3m = [_safe_int(raw.fg3m[i]) for i in 1:n],
        fg3a = [_safe_int(raw.fg3a[i]) for i in 1:n],
        ftm = [_safe_int(raw.ftm[i]) for i in 1:n],
        fta = [_safe_int(raw.fta[i]) for i in 1:n],
        points = [_safe_int(raw.pts[i]) for i in 1:n],
    )
end

"""
    fetch_nba_seasons(; seasons=1997:2025, source=:sportsdataverse, cache_dir=default_cache_dir(),
                        force=false, sleep_seconds=0.15) -> DataFrame

Fetch historical NBA player-season totals and cache them locally as a canonical Parquet file.

Supported `source` options:
- `:sportsdataverse` (default): Downloads mirrored official NBA Stats season totals and
  rosters (`1997–present`) directly as Parquet files from `sportsdataverse/sportsdataverse-data`
  GitHub Releases (no authentication, exact `age`, `position`, and official NBA experience).
- `:nba_stats`: Queries `stats.nba.com` live JSON endpoints directly.
"""
function fetch_nba_seasons(;
    seasons::AbstractVector{<:Integer} = 1997:2025,
    source::Symbol = :sportsdataverse,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    sleep_seconds::Real = 0.15,
)::DataFrame
    source in (:nba_stats, :sportsdataverse) ||
        throw(ArgumentError("Unsupported source :$source. Expected :sportsdataverse or :nba_stats."))

    mkpath(cache_dir)
    s_sorted = sort(Int.(collect(seasons)))
    combined_path = joinpath(
        cache_dir,
        "nba_seasons_$(source)_$(first(s_sorted))_$(last(s_sorted)).parquet",
    )

    if isfile(combined_path) && !force
        return load_seasons(combined_path)
    end

    season_dir = joinpath(cache_dir, "by_season_$(source)")
    mkpath(season_dir)

    season_dfs = DataFrame[]
    rookie_map = Dict{String, Int}()
    pos_map = Dict{String, String}()

    if source == :nba_stats
        @info "Fetching NBA player metadata (rookie years & positions)..."
        rookie_map, pos_map = _fetch_nba_player_metadata(last(s_sorted))
    end

    for (idx, yr) in enumerate(s_sorted)
        per_season_path = joinpath(season_dir, "season_$(yr).parquet")
        sdf = if isfile(per_season_path) && !force
            ds = Parquet2.Dataset(read(per_season_path))
            tmp = DataFrame(ds; copycols = true)
            close(ds)
            tmp
        else
            @info "Fetching $(source) season $(season_string(yr)) ($idx/$(length(s_sorted)))..."
            tmp = if source == :nba_stats
                _fetch_nba_stats_season(yr)
            else
                _fetch_sportsdataverse_season(yr, season_dir)
            end
            Parquet2.writefile(per_season_path, _materialize_for_parquet(tmp))
            idx < length(s_sorted) && sleep(sleep_seconds)
            tmp
        end
        push!(season_dfs, sdf)
    end

    df = vcat(season_dfs...; cols = :union)

    if source == :nba_stats
        df.rookie_season = [get(rookie_map, string(pid), missing) for pid in df.player_id]
        df.position = [get(pos_map, string(pid), "UNK") for pid in df.player_id]
    else
        # Propagate known position across all seasons of the same player (handles mid-season trades/missing roster rows)
        known_pos = Dict{String, String}()
        for i in 1:nrow(df)
            p = String(coalesce(df.position[i], "UNK"))
            if p != "UNK"
                known_pos[String(df.player_id[i])] = p
            end
        end
        df.position = [
            begin
                p = String(coalesce(df.position[i], "UNK"))
                p == "UNK" ? get(known_pos, String(df.player_id[i]), "UNK") : p
            end for i in 1:nrow(df)
        ]
    end

    enrich_career_columns!(df; min_observed_season = first(s_sorted))
    save_seasons(combined_path, df)
    return df
end
