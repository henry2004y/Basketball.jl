# Topic-agnostic NBA optical tracking, player advanced, and team advanced/four-factors ingestion

const TRACKING_BASE_URL =
    "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/nba_stats_leaguedash/"

const REQUIRED_PLAYER_TRACKING_COLS = (
    :player_id,
    :player_name,
    :team_id,
    :team_abbreviation,
    :season,
    :season_type,
    :gp,
    :w,
    :l,
    :min,
    :points,
    :touches,
    :front_ct_touches,
    :time_of_poss,
    :avg_sec_per_touch,
    :avg_drib_per_touch,
    :pts_per_touch,
    :elbow_touches,
    :post_touches,
    :paint_touches,
    :passes_made,
    :passes_received,
    :ast,
    :secondary_ast,
    :potential_ast,
    :ast_pts_created,
    :dist_miles_off,
    :dist_miles_def,
    :avg_speed,
    :avg_speed_off,
    :avg_speed_def,
)

const REQUIRED_PLAYER_ADV_COLS = (
    :player_id,
    :player_name,
    :team_id,
    :team_abbreviation,
    :season,
    :season_type,
    :age,
    :gp,
    :w,
    :l,
    :w_pct,
    :min,
    :off_rating,
    :def_rating,
    :net_rating,
    :ast_pct,
    :ts_pct,
    :efg_pct,
    :usg_pct,
    :tm_tov_pct,
    :pie,
    :pace,
    :poss,
    :team_count,
)

const REQUIRED_TEAM_STATS_COLS = (
    :team_id,
    :team_name,
    :season,
    :season_type,
    :gp,
    :w,
    :l,
    :w_pct,
    :min,
    :off_rating,
    :def_rating,
    :net_rating,
    :ast_pct,
    :ast_to,
    :ast_ratio,
    :oreb_pct,
    :dreb_pct,
    :reb_pct,
    :tm_tov_pct,
    :efg_pct,
    :ts_pct,
    :fta_rate,
    :opp_efg_pct,
    :opp_fta_rate,
    :opp_tov_pct,
    :opp_oreb_pct,
    :pace,
    :poss,
    :pie,
)

function _norm_id_str(val)::String
    ismissing(val) && return ""
    if val isa Integer
        return string(Int(val))
    elseif val isa AbstractFloat
        return isnan(val) ? "" : string(round(Int, val))
    end
    s = strip(String(val))
    isempty(s) && return ""
    parsed = tryparse(Float64, s)
    return isnothing(parsed) ? s : string(round(Int, parsed))
end

function _read_parquet_mem(path::AbstractString)::DataFrame
    ds = Parquet2.Dataset(read(path))
    df = DataFrame(ds; copycols = true)
    close(ds)
    return df
end

function _download_if_missing(url::AbstractString, dest::AbstractString; force::Bool = false)
    if force || !isfile(dest)
        mkpath(dirname(dest))
        tmp = dest * ".tmp"
        Downloads.download(url, tmp; timeout = 60.0)
        mv(tmp, dest; force = true)
    end
    return dest
end

function _filter_totals_and_dedup!(df::DataFrame, id_col::Symbol)
    if hasproperty(df, :season_type)
        filter!(
            r -> !ismissing(r.season_type) && String(r.season_type) in ("Regular Season", "Playoffs"),
            df,
        )
    end
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || String(r.per_mode) == "Totals", df)
    end
    nrow(df) == 0 && return df
    df[!, id_col] = [_norm_id_str(v) for v in df[!, id_col]]
    filter!(r -> !isempty(r[id_col]), df)
    if hasproperty(df, :min)
        df._sort_min = [_safe_float(v, 0.0) for v in df.min]
        sort!(df, [id_col, :season_type, :_sort_min]; rev = [false, false, true])
        select!(df, Not(:_sort_min))
    end
    unique!(df, [id_col, :season_type])
    return df
end

function _normalize_proportion_col!(df::DataFrame, col::Symbol)
    hasproperty(df, col) || return
    vals = Float64[_safe_float(v, 0.0) for v in df[!, col]]
    nz = [v for v in vals if v > 0.0]
    if !isempty(nz) && median(nz) > 1.5
        vals ./= 100.0
    end
    df[!, col] = vals
    return
end

function _tighten_tracking_types!(
    df::DataFrame,
    str_cols::Tuple{Vararg{Symbol}},
    int_cols::Tuple{Vararg{Symbol}},
    float_cols::Tuple{Vararg{Symbol}},
)
    for c in str_cols
        hasproperty(df, c) && (df[!, c] = String.(coalesce.(df[!, c], "")))
    end
    for c in int_cols
        hasproperty(df, c) && (df[!, c] = Int[_safe_int(v, 0) for v in df[!, c]])
    end
    for c in float_cols
        hasproperty(df, c) && (df[!, c] = Float64[_safe_float(v, 0.0) for v in df[!, c]])
    end
    return df
end

function _fetch_tracking_season(yr::Int, raw_dir::AbstractString; force::Bool = false)
    files = (
        poss = "player_tracking_possessions_$(yr).parquet",
        pass = "player_tracking_passing_$(yr).parquet",
        spd = "player_tracking_speeddistance_$(yr).parquet",
        padv = "player_stats_advanced_$(yr).parquet",
        tadv = "team_stats_advanced_$(yr).parquet",
        tff = "team_stats_fourfactors_$(yr).parquet",
    )

    paths = Dict{Symbol, String}()
    for (k, fname) in pairs(files)
        dest = joinpath(raw_dir, fname)
        _download_if_missing(TRACKING_BASE_URL * fname, dest; force = force)
        paths[k] = dest
    end

    # 1. Player tracking (possessions + passing + speeddistance)
    poss = _filter_totals_and_dedup!(_read_parquet_mem(paths[:poss]), :player_id)
    pass = _filter_totals_and_dedup!(_read_parquet_mem(paths[:pass]), :player_id)
    spd = _filter_totals_and_dedup!(_read_parquet_mem(paths[:spd]), :player_id)

    poss_keep = DataFrame(
        player_id = poss.player_id,
        player_name = String.(coalesce.(poss.player_name, "")),
        team_id = [_norm_id_str(v) for v in poss.team_id],
        team_abbreviation = String.(coalesce.(poss.team_abbreviation, "")),
        season = fill(yr, nrow(poss)),
        season_type = String.(poss.season_type),
        gp = Int[_safe_int(v) for v in poss.gp],
        w = Int[_safe_int(v) for v in poss.w],
        l = Int[_safe_int(v) for v in poss.l],
        min = Float64[_safe_float(v) for v in poss.min],
        points = Float64[_safe_float(v) for v in poss.points],
        touches = Float64[_safe_float(v) for v in poss.touches],
        front_ct_touches = Float64[_safe_float(v) for v in poss.front_ct_touches],
        time_of_poss = Float64[_safe_float(v) for v in poss.time_of_poss],
        avg_sec_per_touch = Float64[_safe_float(v) for v in poss.avg_sec_per_touch],
        avg_drib_per_touch = Float64[_safe_float(v) for v in poss.avg_drib_per_touch],
        pts_per_touch = Float64[_safe_float(v) for v in poss.pts_per_touch],
        elbow_touches = Float64[_safe_float(v) for v in poss.elbow_touches],
        post_touches = Float64[_safe_float(v) for v in poss.post_touches],
        paint_touches = Float64[_safe_float(v) for v in poss.paint_touches],
    )

    pass_keep = DataFrame(
        player_id = pass.player_id,
        season_type = String.(pass.season_type),
        passes_made = Float64[_safe_float(v) for v in pass.passes_made],
        passes_received = Float64[_safe_float(v) for v in pass.passes_received],
        ast = Float64[_safe_float(v) for v in pass.ast],
        secondary_ast = Float64[_safe_float(v) for v in pass.secondary_ast],
        potential_ast = Float64[_safe_float(v) for v in pass.potential_ast],
        ast_pts_created = Float64[_safe_float(v) for v in pass.ast_pts_created],
    )

    spd_keep = DataFrame(
        player_id = spd.player_id,
        season_type = String.(spd.season_type),
        dist_miles_off = Float64[_safe_float(v) for v in spd.dist_miles_off],
        dist_miles_def = Float64[_safe_float(v) for v in spd.dist_miles_def],
        avg_speed = Float64[_safe_float(v) for v in spd.avg_speed],
        avg_speed_off = Float64[_safe_float(v) for v in spd.avg_speed_off],
        avg_speed_def = Float64[_safe_float(v) for v in spd.avg_speed_def],
    )

    pt = leftjoin(poss_keep, pass_keep; on = [:player_id, :season_type])
    pt = leftjoin(pt, spd_keep; on = [:player_id, :season_type])

    # 2. Player advanced
    padv_raw = _filter_totals_and_dedup!(_read_parquet_mem(paths[:padv]), :player_id)
    padv = DataFrame(
        player_id = padv_raw.player_id,
        player_name = String.(coalesce.(padv_raw.player_name, "")),
        team_id = [_norm_id_str(v) for v in padv_raw.team_id],
        team_abbreviation = String.(coalesce.(padv_raw.team_abbreviation, "")),
        season = fill(yr, nrow(padv_raw)),
        season_type = String.(padv_raw.season_type),
        age = Int[_safe_int(v) for v in padv_raw.age],
        gp = Int[_safe_int(v) for v in padv_raw.gp],
        w = Int[_safe_int(v) for v in padv_raw.w],
        l = Int[_safe_int(v) for v in padv_raw.l],
        w_pct = Float64[_safe_float(v) for v in padv_raw.w_pct],
        min = Float64[_safe_float(v) for v in padv_raw.min],
        off_rating = Float64[_safe_float(v) for v in padv_raw.off_rating],
        def_rating = Float64[_safe_float(v) for v in padv_raw.def_rating],
        net_rating = Float64[_safe_float(v) for v in padv_raw.net_rating],
        ast_pct = Float64[_safe_float(v) for v in padv_raw.ast_pct],
        ts_pct = Float64[_safe_float(v) for v in padv_raw.ts_pct],
        efg_pct = Float64[_safe_float(v) for v in padv_raw.efg_pct],
        usg_pct = Float64[_safe_float(v) for v in padv_raw.usg_pct],
        tm_tov_pct = Float64[_safe_float(v) for v in padv_raw.tm_tov_pct],
        pie = Float64[_safe_float(v) for v in padv_raw.pie],
        pace = Float64[_safe_float(v) for v in padv_raw.pace],
        poss = Float64[_safe_float(v) for v in padv_raw.poss],
        team_count = hasproperty(padv_raw, :team_count) ? Int[_safe_int(v, 1) for v in padv_raw.team_count] : fill(1, nrow(padv_raw)),
    )

    # 3. Team advanced + four factors
    tadv_raw = _filter_totals_and_dedup!(_read_parquet_mem(paths[:tadv]), :team_id)
    tff_raw = _filter_totals_and_dedup!(_read_parquet_mem(paths[:tff]), :team_id)

    tadv = DataFrame(
        team_id = tadv_raw.team_id,
        team_name = String.(coalesce.(tadv_raw.team_name, "")),
        season = fill(yr, nrow(tadv_raw)),
        season_type = String.(tadv_raw.season_type),
        gp = Int[_safe_int(v) for v in tadv_raw.gp],
        w = Int[_safe_int(v) for v in tadv_raw.w],
        l = Int[_safe_int(v) for v in tadv_raw.l],
        w_pct = Float64[_safe_float(v) for v in tadv_raw.w_pct],
        min = Float64[_safe_float(v) for v in tadv_raw.min],
        off_rating = Float64[_safe_float(v) for v in tadv_raw.off_rating],
        def_rating = Float64[_safe_float(v) for v in tadv_raw.def_rating],
        net_rating = Float64[_safe_float(v) for v in tadv_raw.net_rating],
        ast_pct = Float64[_safe_float(v) for v in tadv_raw.ast_pct],
        ast_to = Float64[_safe_float(v) for v in tadv_raw.ast_to],
        ast_ratio = Float64[_safe_float(v) for v in tadv_raw.ast_ratio],
        oreb_pct = Float64[_safe_float(v) for v in tadv_raw.oreb_pct],
        dreb_pct = Float64[_safe_float(v) for v in tadv_raw.dreb_pct],
        reb_pct = Float64[_safe_float(v) for v in tadv_raw.reb_pct],
        tm_tov_pct = Float64[_safe_float(v) for v in tadv_raw.tm_tov_pct],
        efg_pct = Float64[_safe_float(v) for v in tadv_raw.efg_pct],
        ts_pct = Float64[_safe_float(v) for v in tadv_raw.ts_pct],
        pace = Float64[_safe_float(v) for v in tadv_raw.pace],
        poss = Float64[_safe_float(v) for v in tadv_raw.poss],
        pie = Float64[_safe_float(v) for v in tadv_raw.pie],
    )

    tff = DataFrame(
        team_id = tff_raw.team_id,
        season_type = String.(tff_raw.season_type),
        fta_rate = Float64[_safe_float(v) for v in tff_raw.fta_rate],
        opp_efg_pct = Float64[_safe_float(v) for v in tff_raw.opp_efg_pct],
        opp_fta_rate = Float64[_safe_float(v) for v in tff_raw.opp_fta_rate],
        opp_tov_pct = Float64[_safe_float(v) for v in tff_raw.opp_tov_pct],
        opp_oreb_pct = Float64[_safe_float(v) for v in tff_raw.opp_oreb_pct],
    )

    ts = leftjoin(tadv, tff; on = [:team_id, :season_type])

    return (player_tracking = pt, player_advanced = padv, team_stats = ts)
end

function _standardize_tracking_bundle!(pt::DataFrame, padv::DataFrame, ts::DataFrame)
    _tighten_tracking_types!(
        pt,
        (:player_id, :player_name, :team_id, :team_abbreviation, :season_type),
        (:season, :gp, :w, :l),
        (
            :min,
            :points,
            :touches,
            :front_ct_touches,
            :time_of_poss,
            :avg_sec_per_touch,
            :avg_drib_per_touch,
            :pts_per_touch,
            :elbow_touches,
            :post_touches,
            :paint_touches,
            :passes_made,
            :passes_received,
            :ast,
            :secondary_ast,
            :potential_ast,
            :ast_pts_created,
            :dist_miles_off,
            :dist_miles_def,
            :avg_speed,
            :avg_speed_off,
            :avg_speed_def,
        ),
    )

    _tighten_tracking_types!(
        padv,
        (:player_id, :player_name, :team_id, :team_abbreviation, :season_type),
        (:season, :age, :gp, :w, :l, :team_count),
        (
            :w_pct,
            :min,
            :off_rating,
            :def_rating,
            :net_rating,
            :ast_pct,
            :ts_pct,
            :efg_pct,
            :usg_pct,
            :tm_tov_pct,
            :pie,
            :pace,
            :poss,
        ),
    )

    _tighten_tracking_types!(
        ts,
        (:team_id, :team_name, :season_type),
        (:season, :gp, :w, :l),
        (
            :w_pct,
            :min,
            :off_rating,
            :def_rating,
            :net_rating,
            :ast_pct,
            :ast_to,
            :ast_ratio,
            :oreb_pct,
            :dreb_pct,
            :reb_pct,
            :tm_tov_pct,
            :efg_pct,
            :ts_pct,
            :fta_rate,
            :opp_efg_pct,
            :opp_fta_rate,
            :opp_tov_pct,
            :opp_oreb_pct,
            :pace,
            :poss,
            :pie,
        ),
    )

    for c in (:w_pct, :ast_pct, :ts_pct, :efg_pct, :usg_pct, :tm_tov_pct, :pie)
        _normalize_proportion_col!(padv, c)
    end
    for c in (
        :w_pct,
        :ast_pct,
        :oreb_pct,
        :dreb_pct,
        :reb_pct,
        :tm_tov_pct,
        :efg_pct,
        :ts_pct,
        :fta_rate,
        :opp_efg_pct,
        :opp_fta_rate,
        :opp_tov_pct,
        :opp_oreb_pct,
        :pie,
    )
        _normalize_proportion_col!(ts, c)
    end

    sort!(pt, [:season, :season_type, :team_id, :player_id])
    sort!(padv, [:season, :season_type, :team_id, :player_id])
    sort!(ts, [:season, :season_type, :team_id])
    return (player_tracking = pt, player_advanced = padv, team_stats = ts)
end

"""
    validate_tracking_data(data::NamedTuple) -> Bool

Validate that `(player_tracking, player_advanced, team_stats)` contain required columns,
unique primary keys, and non-negative minutes and tracking counts.
"""
function validate_tracking_data(data::NamedTuple)::Bool
    for key in (:player_tracking, :player_advanced, :team_stats)
        hasproperty(data, key) || throw(ArgumentError("Missing field :$key in tracking data bundle"))
    end
    pt = data.player_tracking
    padv = data.player_advanced
    ts = data.team_stats

    for (df, req, label) in (
        (pt, REQUIRED_PLAYER_TRACKING_COLS, "player_tracking"),
        (padv, REQUIRED_PLAYER_ADV_COLS, "player_advanced"),
        (ts, REQUIRED_TEAM_STATS_COLS, "team_stats"),
    )
        miss = [c for c in req if !hasproperty(df, c)]
        isempty(miss) || throw(ArgumentError("$label missing columns: $(join(miss, ", "))"))
    end

    for (df, cols, label) in (
        (pt, (:player_id, :season, :season_type), "player_tracking"),
        (padv, (:player_id, :season, :season_type), "player_advanced"),
        (ts, (:team_id, :season, :season_type), "team_stats"),
    )
        seen = Set{Tuple{String, Int, String}}()
        sizehint!(seen, nrow(df))
        for i in 1:nrow(df)
            k = (String(df[i, cols[1]]), Int(df[i, cols[2]]), String(df[i, cols[3]]))
            (k in seen) && throw(ArgumentError("Duplicate key in $label: $k"))
            push!(seen, k)
        end
    end

    for i in 1:nrow(pt)
        (pt.min[i] < 0 || pt.time_of_poss[i] < 0 || pt.touches[i] < 0) &&
            throw(ArgumentError("Negative tracking value at player_tracking row $i"))
    end
    return true
end

"""
    save_tracking_data(dir::AbstractString, data::NamedTuple) -> String

Validate and save `(player_tracking, player_advanced, team_stats)` as Parquet files inside `dir`.
"""
function save_tracking_data(dir::AbstractString, data::NamedTuple)::String
    validate_tracking_data(data)
    mkpath(dir)
    Parquet2.writefile(joinpath(dir, "player_tracking.parquet"), _materialize_for_parquet(data.player_tracking))
    Parquet2.writefile(joinpath(dir, "player_advanced.parquet"), _materialize_for_parquet(data.player_advanced))
    Parquet2.writefile(joinpath(dir, "team_stats.parquet"), _materialize_for_parquet(data.team_stats))
    return String(dir)
end

"""
    load_tracking_data(dir::AbstractString) -> NamedTuple

Load `(player_tracking, player_advanced, team_stats)` Parquet files from `dir` using
memory-buffered `Parquet2.Dataset(read(path))` reads and strict column typing.
"""
function load_tracking_data(dir::AbstractString)
    p_pt = joinpath(dir, "player_tracking.parquet")
    p_pa = joinpath(dir, "player_advanced.parquet")
    p_ts = joinpath(dir, "team_stats.parquet")
    for p in (p_pt, p_pa, p_ts)
        isfile(p) || throw(ArgumentError("Missing tracking Parquet file: $p"))
    end
    pt = _read_parquet_mem(p_pt)
    padv = _read_parquet_mem(p_pa)
    ts = _read_parquet_mem(p_ts)
    bundle = _standardize_tracking_bundle!(pt, padv, ts)
    validate_tracking_data(bundle)
    return bundle
end

"""
    fetch_nba_tracking_data(; seasons=2014:2026, cache_dir=default_cache_dir(),
                            force=false, sleep_seconds=0.1) -> NamedTuple

Fetch and cache NBA optical player-tracking (`possessions`, `passing`, `speeddistance`),
player advanced stats, and team advanced + four-factors stats across `seasons` (both
`"Regular Season"` and `"Playoffs"`).
"""
function fetch_nba_tracking_data(;
    seasons::AbstractVector{<:Integer} = 2014:2026,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    sleep_seconds::Real = 0.1,
)
    s_sorted = sort(Int.(collect(seasons)))
    isempty(s_sorted) && throw(ArgumentError("seasons cannot be empty"))

    bundle_dir = joinpath(cache_dir, "tracking_$(first(s_sorted))_$(last(s_sorted))")
    if !force && isfile(joinpath(bundle_dir, "team_stats.parquet"))
        return load_tracking_data(bundle_dir)
    end

    raw_dir = joinpath(cache_dir, "tracking_raw")
    mkpath(raw_dir)

    pt_list = DataFrame[]
    pa_list = DataFrame[]
    ts_list = DataFrame[]

    for (idx, yr) in enumerate(s_sorted)
        @info "Fetching NBA tracking & team stats for $(season_string(yr)) ($idx/$(length(s_sorted)))..."
        res = _fetch_tracking_season(yr, raw_dir; force = force)
        push!(pt_list, res.player_tracking)
        push!(pa_list, res.player_advanced)
        push!(ts_list, res.team_stats)
        idx < length(s_sorted) && sleep(sleep_seconds)
    end

    pt = vcat(pt_list...; cols = :union)
    padv = vcat(pa_list...; cols = :union)
    ts = vcat(ts_list...; cols = :union)

    bundle = _standardize_tracking_bundle!(pt, padv, ts)
    save_tracking_data(bundle_dir, bundle)
    return bundle
end

"""
    simulate_possession_seasons(; n_teams=30, n_seasons=8, players_per_team=10,
                                rng=MersenneTwister(42), beta_top=1.0, beta_top_sq=-0.8,
                                beta_passes=0.7, beta_talent=2.5,
                                beta_po_dropoff=-1.1) -> NamedTuple

Generate a realistic synthetic multi-season NBA tracking + team + player dataset (covering
both `"Regular Season"` and `"Playoffs"`) with known ground-truth relationships:
- Inverted-U quadratic effect of primary ball-handler possession time (`beta_top`, `beta_top_sq`)
- Positive ball-movement / passing effect (`beta_passes`)
- Strong star-talent confounding (`beta_talent`)
- Steeper playoff offensive drop-off for extreme ball-dominance (`beta_po_dropoff`)
"""
function simulate_possession_seasons(;
    n_teams::Int = 30,
    n_seasons::Int = 8,
    players_per_team::Int = 10,
    start_season::Int = 2017,
    rng::AbstractRNG = MersenneTwister(42),
    beta_top::Float64 = 1.0,
    beta_top_sq::Float64 = -0.8,
    beta_passes::Float64 = 0.7,
    beta_talent::Float64 = 2.5,
    beta_po_dropoff::Float64 = -1.1,
)
    pt_rows = NamedTuple[]
    pa_rows = NamedTuple[]
    ts_rows = NamedTuple[]

    team_base_quality = [0.6 * randn(rng) for _ in 1:n_teams]
    team_style_top = [clamp(6.0 + 1.4 * randn(rng), 3.0, 9.8) for _ in 1:n_teams]

    for s_idx in 1:n_seasons
        season = start_season + s_idx - 1
        league_ortg = 110.0 + 0.6 * (s_idx - 1)
        rs_records = NamedTuple[]

        for t_idx in 1:n_teams
            tid = "16106127" * lpad(t_idx, 2, '0')
            tname = "Sim Team " * lpad(t_idx, 2, '0')
            tabbr = "ST" * lpad(t_idx, 2, '0')

            # Generate star talent (positively correlated with higher TOP so confounding exists!)
            top1_target = clamp(team_style_top[t_idx] + 0.7 * randn(rng), 2.8, 10.2)
            z_top_raw = (top1_target - 6.0) / 1.5
            star_talent_z = clamp(0.45 * z_top_raw + team_base_quality[t_idx] + 0.75 * randn(rng), -2.5, 2.8)
            core_ts_z = clamp(0.4 * star_talent_z + 0.9 * randn(rng), -2.5, 2.5)
            passes_z = clamp(-0.35 * z_top_raw + 0.25 * star_talent_z + 0.8 * randn(rng), -2.5, 2.5)
            dist_z = clamp(0.55 * passes_z + 0.65 * randn(rng), -2.5, 2.5)
            sec_per_touch_top1 = clamp(4.3 + 1.05 * z_top_raw - 0.35 * passes_z + 0.3 * randn(rng), 2.2, 6.8)

            # Generate players for this team-season
            team_gp = 82
            team_min = 48.0 * team_gp
            team_passes_target_pg = 285.0 + 22.0 * passes_z
            team_dist_target_pg = 9.2 + 0.55 * dist_z

            # Allocate TOP shares across roster
            other_weights = [exp(-0.35 * (p - 2)) for p in 2:players_per_team]
            other_sum = sum(other_weights)
            other_top_pool = clamp(14.5 - 0.3 * z_top_raw + 1.0 * passes_z, 9.5, 19.5)

            p_tops = Float64[top1_target]
            for w in other_weights
                push!(p_tops, other_top_pool * (w / other_sum))
            end

            rs_player_stats = NamedTuple[]
            for p_idx in 1:players_per_team
                pid = "$(tid)_p$(lpad(p_idx, 2, '0'))"
                pname = p_idx == 1 ? "Sim Star $t_idx" : "Sim Role $(t_idx)_$(p_idx)"
                gp = p_idx <= 7 ? rand(rng, 64:82) : rand(rng, 40:70)
                mpg = p_idx == 1 ? 35.0 : (p_idx <= 5 ? 29.0 - 1.8 * (p_idx - 2) : 14.0)
                pmin = gp * mpg

                top_pg = p_tops[p_idx]
                top_tot = top_pg * gp
                sec_t = p_idx == 1 ? sec_per_touch_top1 : clamp(2.6 + 0.4 * randn(rng), 1.4, 4.2)
                touches_pg = clamp(top_pg * 60.0 / sec_t, 12.0, 105.0)
                touches_tot = touches_pg * gp
                drib_t = clamp(sec_t * 0.85 + 0.2 * randn(rng), 0.5, 7.0)

                pass_share = p_idx == 1 ? clamp(0.22 + 0.04 * z_top_raw, 0.14, 0.34) : (1.0 - 0.22) * (p_tops[p_idx] / other_top_pool * 0.5 + 0.5 / (players_per_team - 1))
                passes_pg = max(8.0, team_passes_target_pg * pass_share * (0.95 + 0.1 * randn(rng)))
                passes_tot = passes_pg * gp
                dist_off_pg = (team_dist_target_pg / players_per_team) * (mpg / 24.0) * (1.0 + 0.05 * dist_z)

                pie_val = p_idx == 1 ? clamp(0.14 + 0.028 * star_talent_z + 0.005 * randn(rng), 0.08, 0.24) : clamp(0.085 + 0.01 * star_talent_z - 0.004 * p_idx + 0.005 * randn(rng), 0.04, 0.14)
                ts_val = p_idx == 1 ? clamp(0.58 + 0.025 * core_ts_z + 0.008 * randn(rng), 0.48, 0.68) : clamp(0.56 + 0.015 * core_ts_z + 0.008 * randn(rng), 0.47, 0.65)
                usg_val = p_idx == 1 ? clamp(0.28 + 0.035 * z_top_raw + 0.01 * star_talent_z, 0.18, 0.39) : clamp(0.18 - 0.01 * p_idx, 0.10, 0.24)
                pts_tot = gp * (p_idx == 1 ? 24.0 + 3.5 * star_talent_z : 10.5 - 0.7 * p_idx)

                row_pt = (
                    player_id = pid,
                    player_name = pname,
                    team_id = tid,
                    team_abbreviation = tabbr,
                    season = season,
                    season_type = "Regular Season",
                    gp = gp,
                    w = round(Int, gp * 0.5),
                    l = gp - round(Int, gp * 0.5),
                    min = pmin,
                    points = max(10.0, pts_tot),
                    touches = touches_tot,
                    front_ct_touches = 0.65 * touches_tot,
                    time_of_poss = top_tot,
                    avg_sec_per_touch = sec_t,
                    avg_drib_per_touch = drib_t,
                    pts_per_touch = max(0.1, pts_tot / touches_tot),
                    elbow_touches = 0.06 * touches_tot,
                    post_touches = 0.05 * touches_tot,
                    paint_touches = 0.12 * touches_tot,
                    passes_made = passes_tot,
                    passes_received = 0.98 * passes_tot,
                    ast = 0.12 * passes_tot,
                    secondary_ast = 0.025 * passes_tot,
                    potential_ast = 0.22 * passes_tot,
                    ast_pts_created = 0.30 * passes_tot,
                    dist_miles_off = dist_off_pg * gp,
                    dist_miles_def = 0.92 * dist_off_pg * gp,
                    avg_speed = 4.2 + 0.12 * dist_z,
                    avg_speed_off = 4.45 + 0.18 * dist_z,
                    avg_speed_def = 3.95 + 0.08 * dist_z,
                )
                push!(pt_rows, row_pt)

                row_pa = (
                    player_id = pid,
                    player_name = pname,
                    team_id = tid,
                    team_abbreviation = tabbr,
                    season = season,
                    season_type = "Regular Season",
                    age = 22 + mod(p_idx + t_idx, 10),
                    gp = gp,
                    w = row_pt.w,
                    l = row_pt.l,
                    w_pct = 0.5,
                    min = pmin,
                    off_rating = league_ortg + 1.5 * star_talent_z,
                    def_rating = league_ortg - 0.5 * team_base_quality[t_idx],
                    net_rating = 1.5 * star_talent_z + 0.5 * team_base_quality[t_idx],
                    ast_pct = p_idx == 1 ? 0.30 + 0.04 * z_top_raw : 0.14,
                    ts_pct = ts_val,
                    efg_pct = ts_val - 0.035,
                    usg_pct = usg_val,
                    tm_tov_pct = 0.125,
                    pie = pie_val,
                    pace = 98.5,
                    poss = pmin * 2.05,
                    team_count = 1,
                )
                push!(pa_rows, row_pa)
                push!(rs_player_stats, (pt = row_pt, pa = row_pa))
            end

            # Team true outcome DGP: inverted-U in z_top_raw + passing + star talent
            r_ortg =
                beta_top * z_top_raw +
                beta_top_sq * (z_top_raw^2) +
                beta_passes * passes_z +
                beta_talent * star_talent_z +
                0.8 * core_ts_z +
                0.85 * randn(rng)
            r_drtg = -1.2 * team_base_quality[t_idx] + 0.3 * z_top_raw + 1.1 * randn(rng)
            ortg = league_ortg + r_ortg
            drtg = league_ortg + r_drtg
            net = ortg - drtg
            w_pct = clamp(0.5 + 0.03 * net + 0.02 * randn(rng), 0.15, 0.85)
            w = round(Int, team_gp * w_pct)
            l = team_gp - w

            efg = clamp(0.525 + 0.004 * r_ortg + 0.004 * passes_z + 0.005 * randn(rng), 0.45, 0.60)
            tov = clamp(0.132 - 0.003 * z_top_raw + 0.003 * passes_z + 0.004 * randn(rng), 0.10, 0.17)
            fta_r = clamp(0.245 + 0.008 * z_top_raw + 0.006 * randn(rng), 0.17, 0.33)
            oreb = clamp(0.245 + 0.008 * randn(rng), 0.18, 0.32)
            ast_p = clamp(0.59 + 0.032 * passes_z - 0.028 * z_top_raw + 0.015 * randn(rng), 0.46, 0.72)

            team_row = (
                team_id = tid,
                team_name = tname,
                season = season,
                season_type = "Regular Season",
                gp = team_gp,
                w = w,
                l = l,
                w_pct = w / team_gp,
                min = team_min,
                off_rating = ortg,
                def_rating = drtg,
                net_rating = net,
                ast_pct = ast_p,
                ast_to = 1.9 + 0.2 * passes_z,
                ast_ratio = 17.5 + 1.2 * passes_z,
                oreb_pct = oreb,
                dreb_pct = 0.75,
                reb_pct = 0.50,
                tm_tov_pct = tov,
                efg_pct = efg,
                ts_pct = efg + 0.036,
                fta_rate = fta_r,
                opp_efg_pct = 0.52,
                opp_fta_rate = 0.24,
                opp_tov_pct = 0.13,
                opp_oreb_pct = 0.25,
                pace = 98.5 + 1.5 * dist_z,
                poss = team_gp * 98.5,
                pie = clamp(0.50 + 0.012 * net, 0.40, 0.60),
            )
            push!(ts_rows, team_row)
            push!(
                rs_records,
                (
                    t_idx = t_idx,
                    team_row = team_row,
                    z_top_raw = z_top_raw,
                    passes_z = passes_z,
                    star_talent_z = star_talent_z,
                    players = rs_player_stats,
                ),
            )
        end

        # Playoffs for top 16 teams by w_pct (or all if n_teams < 16)
        sort!(rs_records, by = r -> r.team_row.w_pct, rev = true)
        n_po = min(16, length(rs_records))
        po_league_ortg = league_ortg - 2.2
        po_scores = Float64[]

        for po_i in 1:n_po
            rec = rs_records[po_i]
            tr = rec.team_row
            po_gp = po_i == 1 ? 21 : (po_i <= 4 ? 14 : (po_i <= 8 ? 10 : 5))
            po_w = po_i == 1 ? 16 : (po_i == 2 ? 13 : (po_i <= 4 ? 9 : (po_i <= 8 ? 5 : 1)))
            po_l = po_gp - po_w

            # Heliocentric teams tend to hold ball slightly more in PO and drop more in rORtg
            po_r_ortg_drop = beta_po_dropoff * rec.z_top_raw + 0.45 * rec.passes_z + 0.7 * randn(rng)
            rs_r_ortg = tr.off_rating - league_ortg
            po_ortg = po_league_ortg + rs_r_ortg + po_r_ortg_drop
            po_drtg = po_league_ortg + (tr.def_rating - league_ortg) + 0.4 * randn(rng)
            po_net = po_ortg - po_drtg
            push!(po_scores, po_net)

            for (p_idx, p_rec) in enumerate(rec.players)
                pt0 = p_rec.pt
                pa0 = p_rec.pa
                scale = po_gp / pt0.gp
                top_bump = p_idx == 1 ? (1.06 + 0.04 * max(rec.z_top_raw, 0.0)) : 0.96
                push!(
                    pt_rows,
                    merge(
                        pt0,
                        (
                            season_type = "Playoffs",
                            gp = po_gp,
                            w = po_w,
                            l = po_l,
                            min = pt0.min * scale,
                            points = pt0.points * scale,
                            touches = pt0.touches * scale * top_bump,
                            front_ct_touches = pt0.front_ct_touches * scale * top_bump,
                            time_of_poss = pt0.time_of_poss * scale * top_bump,
                            passes_made = pt0.passes_made * scale * 0.96,
                            passes_received = pt0.passes_received * scale * 0.96,
                            ast = pt0.ast * scale * 0.95,
                            secondary_ast = pt0.secondary_ast * scale * 0.95,
                            potential_ast = pt0.potential_ast * scale * 0.95,
                            ast_pts_created = pt0.ast_pts_created * scale * 0.95,
                            dist_miles_off = pt0.dist_miles_off * scale * 0.98,
                            dist_miles_def = pt0.dist_miles_def * scale * 0.98,
                        ),
                    ),
                )
                push!(
                    pa_rows,
                    merge(
                        pa0,
                        (
                            season_type = "Playoffs",
                            gp = po_gp,
                            w = po_w,
                            l = po_l,
                            w_pct = po_w / po_gp,
                            min = pa0.min * scale,
                            off_rating = po_ortg,
                            def_rating = po_drtg,
                            net_rating = po_net,
                            poss = pa0.poss * scale,
                        ),
                    ),
                )
            end

            push!(
                ts_rows,
                merge(
                    tr,
                    (
                        season_type = "Playoffs",
                        gp = po_gp,
                        w = po_w,
                        l = po_l,
                        w_pct = po_w / po_gp,
                        min = 48.0 * po_gp,
                        off_rating = po_ortg,
                        def_rating = po_drtg,
                        net_rating = po_net,
                        efg_pct = clamp(tr.efg_pct - 0.010 + 0.002 * po_r_ortg_drop, 0.43, 0.59),
                        tm_tov_pct = clamp(tr.tm_tov_pct + 0.003, 0.09, 0.18),
                        poss = po_gp * 95.0,
                    ),
                ),
            )
        end
    end

    pt_df = DataFrame(pt_rows)
    pa_df = DataFrame(pa_rows)
    ts_df = DataFrame(ts_rows)
    return _standardize_tracking_bundle!(pt_df, pa_df, ts_df)
end
