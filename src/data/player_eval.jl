# Topic-agnostic NBA multi-season player profile, tracking, Synergy, hustle, lineup & game-log ingestion

const PLAYER_EVAL_SDV_BASE =
    "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/"

const PLAYER_EVAL_KEYS = (
    :player_base,
    :player_adv,
    :player_bio,
    :player_scoring,
    :tracking_poss,
    :tracking_cs,
    :tracking_pu,
    :tracking_drives,
    :synergy_off,
    :hustle,
    :team_adv,
    :lineups_adv,
    :player_game_logs,
    :team_game_logs,
    :gravity,
    :shot_quality,
)

const SYNERGY_PLAYTYPES = (
    "transition",
    "isolation",
    "prballhandler",
    "spotup",
    "cut",
    "postup",
    "handoff",
    "offscreen",
    "offrebound",
)

function _resolve_min_and_mpg(min_raw::Vector{Float64}, gp::Vector{Int})::Tuple{Vector{Float64}, Vector{Float64}}
    n = length(min_raw)
    n == 0 && return Float64[], Float64[]
    ratios = [min_raw[i] / max(gp[i], 1) for i in 1:n if gp[i] > 0 && min_raw[i] > 0.0]
    med_ratio = isempty(ratios) ? 0.0 : median(ratios)
    med_raw = isempty(ratios) ? 0.0 : median([min_raw[i] for i in 1:n if gp[i] > 0 && min_raw[i] > 0.0])
    if med_ratio < 2.0 && med_raw <= 48.0
        mpg = copy(min_raw)
        tot = Float64[min_raw[i] * max(gp[i], 0) for i in 1:n]
        return tot, mpg
    else
        tot = copy(min_raw)
        mpg = Float64[gp[i] > 0 ? min_raw[i] / gp[i] : 0.0 for i in 1:n]
        return tot, mpg
    end
end

function _fetch_eval_parquet(
    rel_url::AbstractString,
    dest::AbstractString;
    reuse_dirs::AbstractVector{<:AbstractString} = String[],
    force::Bool = false,
)::DataFrame
    if !force && !isfile(dest)
        bname = basename(rel_url)
        for d in reuse_dirs
            cand = joinpath(d, bname)
            if isfile(cand)
                return _read_parquet_mem(cand)
            end
        end
    end
    _download_if_missing(PLAYER_EVAL_SDV_BASE * rel_url, dest; force = force)
    return _read_parquet_mem(dest)
end

function _dedup_eval_player!(df::DataFrame)
    nrow(df) == 0 && return df
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    nrow(df) == 0 && return df
    if hasproperty(df, :min)
        df._sort_min = Float64[_parse_minutes_val(v) for v in df.min]
        sort!(df, [:season, :season_type, :player_id, :_sort_min]; rev = [false, false, false, true])
        select!(df, Not(:_sort_min))
    end
    unique!(df, [:season, :season_type, :player_id])
    return df
end

function _clean_eval_player_base(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_eval_player!(df)

    gp = Int[_safe_int(v) for v in df.gp]
    min_raw = Float64[_parse_minutes_val(v) for v in df.min]
    total_min, mpg = _resolve_min_and_mpg(min_raw, gp)

    fg3m_src = hasproperty(df, :fg3_m) ? df.fg3_m : df.fg3m
    fg3a_src = hasproperty(df, :fg3_a) ? df.fg3_a : df.fg3a
    stl_src = hasproperty(df, :stl) ? df.stl : zeros(Float64, nrow(df))
    blk_src = hasproperty(df, :blk) ? df.blk : zeros(Float64, nrow(df))

    return DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        player_name = String.(coalesce.(df.player_name, "")),
        team_id = String[_norm_id_str(v) for v in df.team_id],
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        age = Int[_safe_int(v) for v in df.age],
        gp = gp,
        w = Int[_safe_int(v) for v in df.w],
        l = Int[_safe_int(v) for v in df.l],
        total_min = total_min,
        mpg = mpg,
        fgm = Float64[_safe_float(v) for v in df.fgm],
        fga = Float64[_safe_float(v) for v in df.fga],
        fg3m = Float64[_safe_float(v) for v in fg3m_src],
        fg3a = Float64[_safe_float(v) for v in fg3a_src],
        ftm = Float64[_safe_float(v) for v in df.ftm],
        fta = Float64[_safe_float(v) for v in df.fta],
        oreb = Float64[_safe_float(v) for v in df.oreb],
        dreb = Float64[_safe_float(v) for v in df.dreb],
        reb = Float64[_safe_float(v) for v in df.reb],
        ast = Float64[_safe_float(v) for v in df.ast],
        stl = Float64[_safe_float(v) for v in stl_src],
        blk = Float64[_safe_float(v) for v in blk_src],
        tov = Float64[_safe_float(v) for v in df.tov],
        pts = Float64[_safe_float(v) for v in df.pts],
        plus_minus = Float64[_safe_float(v) for v in df.plus_minus],
    )
end

function _clean_eval_player_adv(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_eval_player!(df)

    gp = Int[_safe_int(v) for v in df.gp]
    min_raw = Float64[_parse_minutes_val(v) for v in df.min]
    total_min, mpg = _resolve_min_and_mpg(min_raw, gp)

    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        player_name = String.(coalesce.(df.player_name, "")),
        team_id = String[_norm_id_str(v) for v in df.team_id],
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        age = Int[_safe_int(v) for v in df.age],
        gp = gp,
        total_min = total_min,
        mpg = mpg,
        off_rating = Float64[_safe_float(v) for v in df.off_rating],
        def_rating = Float64[_safe_float(v) for v in df.def_rating],
        net_rating = Float64[_safe_float(v) for v in df.net_rating],
        ast_pct = Float64[_safe_float(v) for v in df.ast_pct],
        ast_to = hasproperty(df, :ast_to) ? Float64[_safe_float(v) for v in df.ast_to] : zeros(Float64, nrow(df)),
        oreb_pct = hasproperty(df, :oreb_pct) ? Float64[_safe_float(v) for v in df.oreb_pct] : zeros(Float64, nrow(df)),
        dreb_pct = hasproperty(df, :dreb_pct) ? Float64[_safe_float(v) for v in df.dreb_pct] : zeros(Float64, nrow(df)),
        reb_pct = hasproperty(df, :reb_pct) ? Float64[_safe_float(v) for v in df.reb_pct] : zeros(Float64, nrow(df)),
        tm_tov_pct = Float64[_safe_float(v) for v in df.tm_tov_pct],
        efg_pct = Float64[_safe_float(v) for v in df.efg_pct],
        ts_pct = Float64[_safe_float(v) for v in df.ts_pct],
        usg_pct = Float64[_safe_float(v) for v in df.usg_pct],
        pace = hasproperty(df, :pace) ? Float64[_safe_float(v) for v in df.pace] : fill(100.0, nrow(df)),
        pie = Float64[_safe_float(v) for v in df.pie],
        poss = Float64[_safe_float(v) for v in df.poss],
    )
    for col in (:ast_pct, :oreb_pct, :dreb_pct, :reb_pct, :tm_tov_pct, :efg_pct, :ts_pct, :usg_pct, :pie)
        _normalize_proportion_col!(out, col)
    end
    return out
end

function _clean_eval_player_bio(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    filter!(r -> r.season_type == "regular", df)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    unique!(df, [:season, :player_id])

    parse_draft_int(v) = begin
        ismissing(v) && return 0
        s = lowercase(strip(string(v)))
        (isempty(s) || s in ("undrafted", "none", "na", "null")) && return 0
        p = tryparse(Int, s)
        return isnothing(p) ? 0 : p
    end

    return DataFrame(
        season = Int.(df.season),
        player_id = String.(df.player_id),
        player_name = String.(coalesce.(df.player_name, "")),
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        age = Int[_safe_int(v) for v in df.age],
        height_inches = Int[_safe_int(v) for v in df.player_height_inches],
        weight_lbs = Int[_safe_int(v) for v in df.player_weight],
        draft_year = Int[parse_draft_int(v) for v in df.draft_year],
        draft_round = Int[parse_draft_int(v) for v in df.draft_round],
        draft_number = Int[parse_draft_int(v) for v in df.draft_number],
    )
end

function _clean_eval_player_scoring(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_eval_player!(df)

    col_or(sym) = hasproperty(df, sym) ? Float64[_safe_float(v) for v in df[!, sym]] : zeros(Float64, nrow(df))
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        pct_fga_2pt = col_or(:pct_fga_2_pt),
        pct_fga_3pt = col_or(:pct_fga_3_pt),
        pct_pts_2pt = col_or(:pct_pts_2_pt),
        pct_pts_mr = col_or(:pct_pts_2_pt_mr),
        pct_pts_3pt = col_or(:pct_pts_3_pt),
        pct_pts_fb = col_or(:pct_pts_fb),
        pct_pts_ft = col_or(:pct_pts_ft),
        pct_pts_paint = col_or(:pct_pts_paint),
        pct_ast_2pm = col_or(:pct_ast_2_pm),
        pct_uast_2pm = col_or(:pct_uast_2_pm),
        pct_ast_3pm = col_or(:pct_ast_3_pm),
        pct_uast_3pm = col_or(:pct_uast_3_pm),
        pct_ast_fgm = col_or(:pct_ast_fgm),
        pct_uast_fgm = col_or(:pct_uast_fgm),
    )
    for col in (
        :pct_fga_2pt, :pct_fga_3pt, :pct_pts_2pt, :pct_pts_mr, :pct_pts_3pt,
        :pct_pts_fb, :pct_pts_ft, :pct_pts_paint, :pct_ast_2pm, :pct_uast_2pm,
        :pct_ast_3pm, :pct_uast_3pm, :pct_ast_fgm, :pct_uast_fgm,
    )
        _normalize_proportion_col!(out, col)
    end
    return out
end

function _clean_eval_tracking_poss(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_eval_player!(df)

    col_or(sym) = hasproperty(df, sym) ? Float64[_safe_float(v) for v in df[!, sym]] : zeros(Float64, nrow(df))
    return DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        touches = col_or(:touches),
        front_ct_touches = col_or(:front_ct_touches),
        time_of_poss = col_or(:time_of_poss),
        avg_sec_per_touch = col_or(:avg_sec_per_touch),
        avg_drib_per_touch = col_or(:avg_drib_per_touch),
        pts_per_touch = col_or(:pts_per_touch),
        paint_touches = col_or(:paint_touches),
        post_touches = col_or(:post_touches),
    )
end

function _clean_eval_synergy_table(raw::DataFrame, yr::Int, playtype_key::AbstractString)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    filter!(r -> r.season_type == "regular", df)
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)

    if hasproperty(df, :poss)
        df._sort_p = Float64[_safe_float(v) for v in df.poss]
        sort!(df, [:season, :player_id, :_sort_p]; rev = [false, false, true])
        select!(df, Not(:_sort_p))
    end
    unique!(df, [:season, :player_id])

    pt_label = hasproperty(df, :play_type) && nrow(df) > 0 ?
        String[coalesce(v, playtype_key) for v in df.play_type] :
        fill(String(playtype_key), nrow(df))

    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        player_name = String.(coalesce.(df.player_name, "")),
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        play_type = pt_label,
        play_type_key = fill(String(playtype_key), nrow(df)),
        gp = Int[_safe_int(v) for v in df.gp],
        poss = Float64[_safe_float(v) for v in df.poss],
        poss_pct = Float64[_safe_float(v) for v in df.poss_pct],
        pts = Float64[_safe_float(v) for v in df.pts],
        ppp = Float64[_safe_float(v) for v in df.ppp],
        percentile = Float64[_safe_float(v) for v in df.percentile],
        fgm = Float64[_safe_float(v) for v in df.fgm],
        fga = Float64[_safe_float(v) for v in df.fga],
        fg_pct = Float64[_safe_float(v) for v in df.fg_pct],
        efg_pct = Float64[_safe_float(v) for v in df.efg_pct],
        tov_poss_pct = Float64[_safe_float(v) for v in df.tov_poss_pct],
        score_poss_pct = Float64[_safe_float(v) for v in df.score_poss_pct],
    )
    for col in (:poss_pct, :percentile, :fg_pct, :efg_pct, :tov_poss_pct, :score_poss_pct)
        _normalize_proportion_col!(out, col)
    end
    return out
end

function _clean_eval_hustle(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    filter!(r -> r.season_type == "regular", df)
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    unique!(df, [:season, :player_id])

    col_or(sym) = hasproperty(df, sym) ? Float64[_safe_float(v) for v in df[!, sym]] : zeros(Float64, nrow(df))
    return DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        contested_shots = col_or(:contested_shots),
        deflections = col_or(:deflections),
        loose_balls_recovered = col_or(:loose_balls_recovered),
        screen_assists = col_or(:screen_assists),
        box_outs = col_or(:box_outs),
        charges_drawn = col_or(:charges_drawn),
    )
end

function _clean_eval_team_adv(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    df.season = fill(yr, nrow(df))
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    filter!(r -> !isempty(r.team_id), df)
    unique!(df, [:season, :season_type, :team_id])

    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        team_id = String.(df.team_id),
        team_name = String.(coalesce.(df.team_name, "")),
        gp = Int[_safe_int(v) for v in df.gp],
        w = Int[_safe_int(v) for v in df.w],
        l = Int[_safe_int(v) for v in df.l],
        off_rating = Float64[_safe_float(v) for v in df.off_rating],
        def_rating = Float64[_safe_float(v) for v in df.def_rating],
        net_rating = Float64[_safe_float(v) for v in df.net_rating],
        ast_pct = Float64[_safe_float(v) for v in df.ast_pct],
        efg_pct = Float64[_safe_float(v) for v in df.efg_pct],
        ts_pct = Float64[_safe_float(v) for v in df.ts_pct],
        pace = Float64[_safe_float(v) for v in df.pace],
    )
    for col in (:ast_pct, :efg_pct, :ts_pct)
        _normalize_proportion_col!(out, col)
    end
    return out
end

function _fetch_player_eval_season(
    yr::Int,
    raw_dir::AbstractString,
    reuse_dirs::AbstractVector{<:AbstractString};
    force::Bool = false,
)
    out = Dict{Symbol, DataFrame}()

    # 1. Core LeagueDash tables
    specs = (
        player_base = ("nba_stats_leaguedash/player_stats_base_$(yr).parquet", _clean_eval_player_base),
        player_adv = ("nba_stats_leaguedash/player_stats_advanced_$(yr).parquet", _clean_eval_player_adv),
        player_bio = ("nba_stats_leaguedash/player_bio_$(yr).parquet", _clean_eval_player_bio),
        player_scoring = ("nba_stats_leaguedash/player_stats_scoring_$(yr).parquet", _clean_eval_player_scoring),
        tracking_poss = ("nba_stats_leaguedash/player_tracking_possessions_$(yr).parquet", _clean_eval_tracking_poss),
        tracking_cs = ("nba_stats_leaguedash/player_tracking_catchshoot_$(yr).parquet", _clean_tracking_cs_table),
        tracking_pu = ("nba_stats_leaguedash/player_tracking_pullupshot_$(yr).parquet", _clean_tracking_pu_table),
        tracking_drives = ("nba_stats_leaguedash/player_tracking_drives_$(yr).parquet", _clean_tracking_drives_table),
        hustle = ("nba_stats_hustle/leaguehustlestatsplayer_regular-season_totals_$(yr).parquet", _clean_eval_hustle),
        team_adv = ("nba_stats_leaguedash/team_stats_advanced_$(yr).parquet", _clean_eval_team_adv),
        lineups_adv = ("nba_stats_leaguedash/lineups_advanced_$(yr).parquet", _clean_lineups_adv_table),
        player_game_logs = ("nba_stats_player_game_logs/player_game_logs_$(yr).parquet", _clean_player_game_logs_table),
        team_game_logs = ("nba_stats_team_game_logs/team_game_logs_$(yr).parquet", _clean_team_game_logs_table),
    )

    for (key, (rel_url, cleaner)) in pairs(specs)
        dest = joinpath(raw_dir, basename(rel_url))
        raw = _fetch_eval_parquet(rel_url, dest; reuse_dirs = reuse_dirs, force = force)
        df = cleaner(raw, yr)
        if key == :lineups_adv
            filter!(r -> r.season_type == "regular" && r.group_quantity in (2, 5), df)
        end
        out[key] = df
    end

    # 2. Synergy offensive playtypes
    syn_parts = DataFrame[]
    for pt in SYNERGY_PLAYTYPES
        rel = "nba_stats_synergy/regular-season_$(pt)_offensive_totals_$(yr).parquet"
        dest = joinpath(raw_dir, basename(rel))
        raw = _fetch_eval_parquet(rel, dest; reuse_dirs = reuse_dirs, force = force)
        push!(syn_parts, _clean_eval_synergy_table(raw, yr, pt))
    end
    out[:synergy_off] = vcat(syn_parts...; cols = :union)

    # 3. Official NBAxAWS Gravity & Shot Quality (available 2026+)
    if yr >= 2026
        rel_g = "nba_stats_gravity/gravity_$(yr).parquet"
        rel_sq = "nba_stats_shot_quality/shot_quality_$(yr).parquet"
        out[:gravity] = _clean_gravity_table(
            _fetch_eval_parquet(rel_g, joinpath(raw_dir, basename(rel_g)); reuse_dirs = reuse_dirs, force = force),
            yr,
        )
        out[:shot_quality] = _clean_shot_quality_table(
            _fetch_eval_parquet(rel_sq, joinpath(raw_dir, basename(rel_sq)); reuse_dirs = reuse_dirs, force = force),
            yr,
        )
    else
        out[:gravity] = DataFrame()
        out[:shot_quality] = DataFrame()
    end

    return out
end

"""
    fetch_nba_player_profiles(; seasons=2022:2027, cache_dir=default_cache_dir(), force=false, parquet_dir=nothing) -> NamedTuple

Fetch and normalize multi-season NBA player base/advanced stats, draft bios, scoring splits,
optical tracking (possessions, catch-and-shoot, pull-up, drives), Synergy playtypes, hustle,
team advanced ratings, 2-man/5-man lineups, game logs, and 2026+ official Gravity/Shot Quality
tables from SportsDataverse Parquet releases.
"""
function fetch_nba_player_profiles(;
    seasons::AbstractVector{<:Integer} = 2022:2027,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    parquet_dir::Union{Nothing, AbstractString} = nothing,
)
    if !isnothing(parquet_dir)
        return load_player_profiles(parquet_dir)
    end

    s_sorted = sort(Int.(collect(seasons)))
    tag = "$(first(s_sorted))_$(last(s_sorted))"
    bundle_dir = joinpath(cache_dir, "player_eval_suite", "bundle_$(tag)")
    raw_dir = joinpath(cache_dir, "player_eval_suite", "raw")
    mkpath(raw_dir)

    if all(k -> isfile(joinpath(bundle_dir, "$(k).parquet")), PLAYER_EVAL_KEYS) && !force
        return load_player_profiles(bundle_dir)
    end

    reuse_dirs = String[
        joinpath(cache_dir, "gravity_suite", "raw"),
        joinpath(cache_dir, "tracking_raw"),
    ]

    acc = Dict{Symbol, Vector{DataFrame}}(k => DataFrame[] for k in PLAYER_EVAL_KEYS)
    for (idx, yr) in enumerate(s_sorted)
        @info "Fetching NBA player evaluation suite for $(season_string(yr)) ($idx/$(length(s_sorted)))..."
        sd = _fetch_player_eval_season(yr, raw_dir, reuse_dirs; force = force)
        for k in PLAYER_EVAL_KEYS
            nrow(sd[k]) > 0 && push!(acc[k], sd[k])
        end
    end

    bundle = NamedTuple{PLAYER_EVAL_KEYS}(
        Tuple(isempty(acc[k]) ? DataFrame() : vcat(acc[k]...; cols = :union) for k in PLAYER_EVAL_KEYS),
    )
    validate_player_profiles(bundle)
    save_player_profiles(bundle_dir, bundle)
    return bundle
end

"""
    validate_player_profiles(data::NamedTuple) -> Bool

Validate that a multi-season NBA player evaluation bundle contains all 16 expected tables and
required key columns.
"""
function validate_player_profiles(data::NamedTuple)::Bool
    for key in PLAYER_EVAL_KEYS
        hasproperty(data, key) || throw(ArgumentError("Missing field :$key in player profile bundle"))
        df = getproperty(data, key)
        df isa AbstractDataFrame || throw(ArgumentError("Field :$key must be a DataFrame"))
        if !(key in (:gravity, :shot_quality))
            nrow(df) > 0 || throw(ArgumentError("Table :$key in player profile bundle is empty"))
        end
    end
    req_cols = (
        player_base = (:season, :season_type, :player_id, :player_name, :team_abbreviation, :gp, :total_min, :mpg, :pts, :plus_minus),
        player_adv = (:season, :season_type, :player_id, :off_rating, :def_rating, :net_rating, :ts_pct, :usg_pct, :pie),
        player_bio = (:season, :player_id, :height_inches, :draft_year, :draft_round),
        player_scoring = (:season, :season_type, :player_id, :pct_pts_paint, :pct_uast_fgm),
        tracking_poss = (:season, :season_type, :player_id, :touches, :time_of_poss, :avg_sec_per_touch),
        synergy_off = (:season, :player_id, :play_type_key, :poss, :poss_pct, :ppp, :percentile),
        hustle = (:season, :player_id, :deflections, :contested_shots),
        team_adv = (:season, :season_type, :team_id, :team_name, :off_rating, :def_rating, :net_rating),
        lineups_adv = (:season, :group_quantity, :group_id, :group_name, :team_abbreviation, :poss, :net_rating),
        player_game_logs = (:season, :season_type, :game_id, :player_id, :team_abbreviation, :min, :pts, :plus_minus),
        team_game_logs = (:season, :season_type, :game_id, :team_abbreviation, :wl, :pts, :plus_minus),
    )
    for (tbl, cols) in pairs(req_cols)
        df = getproperty(data, tbl)
        for c in cols
            hasproperty(df, c) || throw(ArgumentError("Table :$tbl missing required column :$c"))
        end
    end
    return true
end

"""
    save_player_profiles(dir::AbstractString, data::NamedTuple) -> String

Write all 16 tables in the multi-season player profile bundle as Parquet files under `dir`.
"""
function save_player_profiles(dir::AbstractString, data::NamedTuple)::String
    validate_player_profiles(data)
    isdir(dir) || mkpath(dir)
    for key in PLAYER_EVAL_KEYS
        df = _materialize_for_parquet(getproperty(data, key))
        Parquet2.writefile(joinpath(dir, "$(key).parquet"), df)
    end
    return String(dir)
end

"""
    load_player_profiles(dir::AbstractString) -> NamedTuple

Load the 16-table multi-season player profile Parquet bundle from `dir` using in-memory
`Parquet2.Dataset(read(path))` and tighten nullable column types.
"""
function load_player_profiles(dir::AbstractString)
    tbls = Vector{DataFrame}(undef, length(PLAYER_EVAL_KEYS))
    for (i, key) in enumerate(PLAYER_EVAL_KEYS)
        p = joinpath(dir, "$(key).parquet")
        isfile(p) || throw(ArgumentError("Missing player profile Parquet file: $p"))
        df = _read_parquet_mem(p)
        for c in propertynames(df)
            col = df[!, c]
            T = nonmissingtype(eltype(col))
            if T <: AbstractString
                df[!, c] = String.(coalesce.(col, ""))
            elseif T <: Integer && !(T <: Bool)
                df[!, c] = Int[_safe_int(v) for v in col]
            elseif T <: AbstractFloat
                df[!, c] = Float64[_safe_float(v) for v in col]
            end
        end
        tbls[i] = df
    end
    bundle = NamedTuple{PLAYER_EVAL_KEYS}(Tuple(tbls))
    validate_player_profiles(bundle)
    return bundle
end

"""
    simulate_player_eval_dataset(; seed=2027) -> NamedTuple

Generate a compact, deterministic, schema-faithful synthetic dataset covering seasons `2022:2027`
plus a matching 2026–27 `contracts` DataFrame (including synthetic Jonathan Kuminga `"1630228"`
moving `GSW -> ATL -> MIN`, ~80 veteran and rookie-scale players across 8 teams, Synergy playtypes,
2-man/5-man lineups, game logs, and 2026–27 Gravity/Shot Quality) for fast offline unit testing.
"""
function simulate_player_eval_dataset(; seed::Int = 2027)
    rng = MersenneTwister(seed)
    teams = [
        ("1610612744", "GSW", "Golden State Warriors", 114.2, 113.0),
        ("1610612737", "ATL", "Atlanta Hawks", 114.0, 114.5),
        ("1610612750", "MIN", "Minnesota Timberwolves", 113.2, 103.8),
        ("1610612760", "OKC", "Oklahoma City Thunder", 118.5, 105.0),
        ("1610612747", "LAL", "Los Angeles Lakers", 115.5, 112.0),
        ("1610612745", "HOU", "Houston Rockets", 113.8, 107.2),
        ("1610612748", "MIA", "Miami Heat", 112.0, 109.5),
        ("1610612738", "BOS", "Boston Celtics", 119.0, 108.0),
    ]
    team_meta = Dict(t[2] => t for t in teams)

    # Roster specs: (pid, name, draft_yr, draft_rd, h_in, base_age_22, skill, usg0, fg3r0, is_star)
    roster = Tuple{String, String, Int, Int, Int, Int, Float64, Float64, Float64, Bool, String}[]
    # Focal player: Jonathan Kuminga ("1630228") + key GSW/MIN/ATL teammates
    push!(roster, ("1630228", "Jonathan Kuminga", 2021, 1, 79, 19, 0.35, 0.23, 0.28, false, "GSW"))
    push!(roster, ("201939", "Stephen Curry", 2009, 1, 74, 33, 2.20, 0.30, 0.56, true, "GSW"))
    push!(roster, ("203110", "Draymond Green", 2012, 2, 78, 31, 0.85, 0.14, 0.34, false, "GSW"))
    push!(roster, ("1630162", "Anthony Edwards", 2020, 1, 76, 20, 1.95, 0.31, 0.43, true, "MIN"))
    push!(roster, ("203497", "Rudy Gobert", 2013, 1, 85, 29, 1.25, 0.14, 0.01, false, "MIN"))
    push!(roster, ("1630183", "Jaden McDaniels", 2020, 1, 81, 21, 1.05, 0.19, 0.38, false, "MIN"))
    push!(roster, ("1630245", "Ayo Dosunmu", 2021, 2, 77, 22, 0.95, 0.20, 0.40, false, "MIN"))
    push!(roster, ("1630163", "LaMelo Ball", 2020, 1, 79, 20, 1.35, 0.28, 0.46, true, "MIN"))

    # Add ~72 league players (mix of veteran wings, guards, bigs, and 2023-2026 1st-round rookie-scale players)
    for i in 1:72
        pid = string(800000 + i)
        tm = teams[mod1(i, length(teams))][2]
        dyr = i <= 14 ? (2023 + mod(i, 4)) : (2015 + mod(i, 8))
        drd = (i <= 55) ? 1 : 2
        h_in = 74 + mod(i * 3, 12)
        age22 = clamp(2022 - dyr + 19, 19, 33)
        skill = clamp(randn(rng) * 0.85 + (drd == 1 ? 0.35 : -0.10), -1.4, 2.3)
        usg0 = clamp(0.18 + 0.04 * skill + randn(rng) * 0.03, 0.11, 0.33)
        fg3r0 = h_in >= 83 ? 0.08 : clamp(0.36 + randn(rng) * 0.10, 0.12, 0.65)
        push!(roster, (pid, "Sim Player $i", dyr, drd, h_in, age22, skill, usg0, fg3r0, skill > 1.3, tm))
    end

    # Track two extra team-changers for league team-changer benchmark
    changer_pids = Dict("800005" => (2026 => "GSW", 2027 => "OKC"), "800009" => (2026 => "ATL", 2027 => "BOS"))

    pb_rows = NamedTuple[]
    pa_rows = NamedTuple[]
    bio_rows = NamedTuple[]
    sc_rows = NamedTuple[]
    tp_rows = NamedTuple[]
    cs_rows = NamedTuple[]
    pu_rows = NamedTuple[]
    drv_rows = NamedTuple[]
    syn_rows = NamedTuple[]
    hus_rows = NamedTuple[]
    ta_rows = NamedTuple[]
    lin_rows = NamedTuple[]
    pgl_rows = NamedTuple[]
    tgl_rows = NamedTuple[]
    grav_rows = NamedTuple[]
    sq_rows = NamedTuple[]

    function player_team_for_year(pid, default_tm, yr)
        if pid == "1630228"
            return yr <= 2025 ? "GSW" : (yr == 2026 ? "ATL" : "MIN")
        elseif haskey(changer_pids, pid)
            return get(changer_pids[pid], yr, default_tm)
        else
            return default_tm
        end
    end

    for yr in 2022:2027
        # Team advanced rows
        for (tid, tabb, tname, tortg, tdrtg) in teams
            tnet = tortg - tdrtg
            gp_t = yr == 2027 ? 24 : 82
            w_t = clamp(round(Int, gp_t * (0.5 + 0.03 * tnet)), 2, gp_t - 1)
            push!(
                ta_rows,
                (
                    season = yr, season_type = "regular", team_id = tid, team_name = tname,
                    gp = gp_t, w = w_t, l = gp_t - w_t,
                    off_rating = tortg, def_rating = tdrtg, net_rating = tnet,
                    ast_pct = tabb == "GSW" ? 0.69 : 0.61, efg_pct = 0.545, ts_pct = 0.580, pace = 99.5,
                ),
            )
            # Team game logs
            for g in 1:gp_t
                gid = string(yr * 10000 + findfirst(x -> x[2] == tabb, teams) * 100 + g)
                margin = round(Float64, tnet + randn(rng) * 10.5)
                pts_t = round(Float64, tortg + randn(rng) * 7.0)
                push!(
                    tgl_rows,
                    (
                        season = yr, season_type = "regular", game_id = gid,
                        game_date = "$(yr - 1)-11-$(lpad(mod1(g, 28), 2, '0'))",
                        team_id = tid, team_abbreviation = tabb,
                        matchup = "$tabb vs. OPP", wl = margin >= 0 ? "W" : "L",
                        min = 240.0, fgm = 40.0, fga = 85.0, fg3m = 13.0, fg3a = 36.0,
                        ftm = 18.0, fta = 23.0, oreb = 10.0, dreb = 34.0,
                        ast = 26.0, tov = 13.0, pts = pts_t, plus_minus = margin,
                    ),
                )
            end
        end

        for sp in roster
            (pid, pname, dyr, drd, h_in, age22, skill, usg0, fg3r0, is_star, def_tm) = sp
            tm = player_team_for_year(pid, def_tm, yr)
            (tid, _, _, tortg, tdrtg) = team_meta[tm]
            tnet = tortg - tdrtg
            age = age22 + (yr - 2022)
            gp_max = yr == 2027 ? 24 : 82
            gp = pid == "1630228" ? (yr == 2025 ? 47 : (yr == 2026 ? 36 : (yr == 2027 ? 24 : 70))) : clamp(gp_max - mod(parse(Int, pid), 12), 18, gp_max)

            is_kum = pid == "1630228"
            usg = is_kum ? (yr == 2025 ? 0.271 : (yr == 2026 ? 0.226 : (yr == 2027 ? 0.192 : 0.225))) : clamp(usg0 + randn(rng) * 0.01, 0.11, 0.34)
            mpg = is_kum ? (yr == 2022 ? 16.9 : (yr == 2024 ? 26.3 : (yr == 2027 ? 31.9 : 23.8))) : clamp(20.0 + 5.5 * skill + randn(rng) * 2.5, 14.0, 36.5)
            tot_min = gp * mpg
            fg3r = is_kum ? (yr == 2027 ? 0.357 : 0.26) : fg3r0
            ts = is_kum ? (yr == 2024 ? 0.598 : (yr == 2025 ? 0.535 : (yr == 2026 ? 0.557 : (yr == 2027 ? 0.537 : 0.595)))) :
                clamp(0.575 + 0.025 * skill - 0.12 * (usg - 0.20) + randn(rng) * 0.015, 0.48, 0.68)
            efg = ts - 0.032
            fga = round(Float64, tot_min * (0.18 + 1.05 * usg))
            fg3a = round(Float64, fga * fg3r)
            fg3_pct = is_kum ? (yr == 2027 ? 0.375 : 0.32) : clamp(0.355 + 0.015 * skill + randn(rng) * 0.02, 0.20, 0.46)
            fg3m = round(Float64, fg3a * fg3_pct)
            fta = round(Float64, fga * (is_kum ? 0.34 : 0.24))
            ftm = round(Float64, fta * (is_kum ? 0.66 : 0.79))
            pts = round(Float64, 2.0 * ts * (fga + 0.44 * fta))
            fgm = clamp(round(Float64, (pts - ftm - fg3m) / 2.0), fg3m, fga)
            ast = round(Float64, tot_min * (0.04 + 0.35 * usg))
            tov = round(Float64, tot_min * (0.025 + 0.16 * usg))
            reb = round(Float64, tot_min * (h_in >= 82 ? 0.24 : 0.14))
            stl = round(Float64, tot_min * 0.028)
            blk = round(Float64, tot_min * (h_in >= 82 ? 0.04 : 0.018))

            net_rtg = is_kum ? (yr == 2024 ? 2.9 : (yr == 2025 ? 1.0 : (yr == 2026 ? 4.1 : (yr == 2027 ? 10.6 : 1.0)))) :
                clamp(tnet + 2.8 * skill + randn(rng) * 1.5, -14.0, 16.0)
            ortg = tortg + 0.55 * (net_rtg - tnet)
            drtg = ortg - net_rtg
            pm_tot = round(Float64, net_rtg * tot_min / 48.0)

            push!(
                pb_rows,
                (
                    season = yr, season_type = "regular", player_id = pid, player_name = pname,
                    team_id = tid, team_abbreviation = tm, age = age, gp = gp,
                    w = round(Int, gp * 0.55), l = gp - round(Int, gp * 0.55),
                    total_min = tot_min, mpg = mpg, fgm = fgm, fga = fga, fg3m = fg3m, fg3a = fg3a,
                    ftm = ftm, fta = fta, oreb = 0.22 * reb, dreb = 0.78 * reb, reb = reb,
                    ast = ast, stl = stl, blk = blk, tov = tov, pts = pts, plus_minus = pm_tot,
                ),
            )
            push!(
                pa_rows,
                (
                    season = yr, season_type = "regular", player_id = pid, player_name = pname,
                    team_id = tid, team_abbreviation = tm, age = age, gp = gp,
                    total_min = tot_min, mpg = mpg,
                    off_rating = ortg, def_rating = drtg, net_rating = net_rtg,
                    ast_pct = clamp(0.08 + 0.45 * usg + randn(rng) * 0.02, 0.05, 0.40), ast_to = ast / max(tov, 1.0),
                    oreb_pct = 0.04, dreb_pct = 0.14, reb_pct = 0.09,
                    tm_tov_pct = is_kum && yr == 2027 ? 0.10 : clamp(0.115 - 0.012 * skill + randn(rng) * 0.015, 0.07, 0.18),
                    efg_pct = efg, ts_pct = ts, usg_pct = usg, pace = 99.5,
                    pie = is_kum && yr == 2027 ? 0.087 : clamp(0.085 + 0.024 * skill + 0.08 * (usg - 0.18), 0.04, 0.21),
                    poss = tot_min * 2.05,
                ),
            )
            if is_kum && yr == 2026
                # Include 2026 playoffs for Kuminga (6 games ATL)
                push!(
                    pa_rows,
                    (
                        season = yr, season_type = "playoffs", player_id = pid, player_name = pname,
                        team_id = tid, team_abbreviation = "ATL", age = age, gp = 6,
                        total_min = 155.0, mpg = 25.8,
                        off_rating = 100.6, def_rating = 119.8, net_rating = -19.2,
                        ast_pct = 0.068, ast_to = 1.0, oreb_pct = 0.03, dreb_pct = 0.11, reb_pct = 0.07,
                        tm_tov_pct = 0.072, efg_pct = 0.525, ts_pct = 0.574, usg_pct = 0.211, pace = 98.0,
                        pie = 0.089, poss = 310.0,
                    ),
                )
            end
            push!(
                bio_rows,
                (
                    season = yr, player_id = pid, player_name = pname, team_abbreviation = tm,
                    age = age, height_inches = h_in, weight_lbs = 185 + (h_in - 72) * 5,
                    draft_year = dyr, draft_round = drd, draft_number = drd == 1 ? 12 : 42,
                ),
            )
            push!(
                sc_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    pct_fga_2pt = 1.0 - fg3r, pct_fga_3pt = fg3r,
                    pct_pts_2pt = 0.52, pct_pts_mr = 0.08, pct_pts_3pt = 0.28,
                    pct_pts_fb = is_kum ? 0.19 : 0.12, pct_pts_ft = 0.20, pct_pts_paint = is_kum ? 0.46 : 0.36,
                    pct_ast_2pm = 0.45, pct_uast_2pm = 0.55,
                    pct_ast_3pm = is_kum && yr == 2027 ? 0.94 : 0.85,
                    pct_uast_3pm = is_kum && yr == 2027 ? 0.06 : 0.15,
                    pct_ast_fgm = is_kum && yr == 2027 ? 0.64 : 0.55,
                    pct_uast_fgm = is_kum && yr == 2027 ? 0.36 : 0.45,
                ),
            )
            sec_t = is_kum ? (yr == 2025 ? 3.24 : (yr == 2027 ? 2.45 : 2.85)) : clamp(2.2 + 5.0 * (usg - 0.15), 1.4, 5.2)
            push!(
                tp_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    touches = tot_min * (1.2 + 2.5 * usg),
                    front_ct_touches = tot_min * (0.7 + 1.5 * usg),
                    time_of_poss = tot_min * (0.04 + 0.15 * usg),
                    avg_sec_per_touch = sec_t,
                    avg_drib_per_touch = sec_t * 0.72,
                    pts_per_touch = 0.31,
                    paint_touches = tot_min * 0.14,
                    post_touches = tot_min * 0.04,
                ),
            )
            cs3a = (is_kum && yr == 2027 ? 0.84 : 0.65) * fg3a
            pu3a = max(0.0, fg3a - cs3a)
            push!(
                cs_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    cs_fgm = 0.40 * cs3a, cs_fga = cs3a * 1.04,
                    cs_fg3m = (is_kum && yr == 2027 ? 0.42 : 0.36) * cs3a,
                    cs_fg3a = cs3a, cs_efg_pct = is_kum && yr == 2027 ? 0.631 : 0.52,
                ),
            )
            push!(
                pu_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    pu_fgm = 0.36 * pu3a * 1.8, pu_fga = max(pu3a * 2.1, 10.0),
                    pu_fg3m = 0.30 * pu3a, pu_fg3a = pu3a,
                    pu_efg_pct = is_kum && yr == 2027 ? 0.30 : 0.42,
                ),
            )
            push!(
                drv_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    drives = tot_min * (is_kum ? 0.25 : 0.18),
                    drive_fga = tot_min * 0.11, drive_pts = tot_min * 0.13,
                    drive_passes = tot_min * 0.08, drive_ast = 0.30 * ast, drive_tov = 0.25 * tov,
                ),
            )
            push!(
                hus_rows,
                (
                    season = yr, season_type = "regular", player_id = pid,
                    contested_shots = tot_min * 0.18, deflections = tot_min * 0.06,
                    loose_balls_recovered = tot_min * 0.03, screen_assists = tot_min * 0.04,
                    box_outs = tot_min * 0.05, charges_drawn = 2.0,
                ),
            )

            # Synergy offensive playtypes for focal players & subset of roster
            if is_kum || mod(parse(Int, pid), 4) == 0
                weights = if is_kum && yr == 2027
                    (0.23, 0.07, 0.06, 0.28, 0.14, 0.05, 0.04, 0.03, 0.10)
                elseif is_kum && yr == 2025
                    (0.21, 0.15, 0.14, 0.17, 0.11, 0.07, 0.04, 0.03, 0.08)
                else
                    (0.18, 0.10, 0.12, 0.24, 0.12, 0.06, 0.06, 0.05, 0.07)
                end
                tot_syn_poss = fga + 0.44 * fta + tov
                for (pt_idx, pt) in enumerate(SYNERGY_PLAYTYPES)
                    w_pt = weights[pt_idx]
                    p_cnt = max(5.0, round(Float64, tot_syn_poss * w_pt))
                    ppp_pt = clamp(0.95 + 0.15 * (pt in ("cut", "offrebound", "transition")) + 0.06 * skill + randn(rng) * 0.06, 0.65, 1.45)
                    push!(
                        syn_rows,
                        (
                            season = yr, season_type = "regular", player_id = pid, player_name = pname,
                            team_abbreviation = tm, play_type = uppercasefirst(pt), play_type_key = pt,
                            gp = gp, poss = p_cnt, poss_pct = w_pt, pts = round(Float64, p_cnt * ppp_pt),
                            ppp = ppp_pt, percentile = clamp(0.45 + 0.4 * (ppp_pt - 0.95), 0.05, 0.98),
                            fgm = round(Float64, 0.42 * p_cnt), fga = round(Float64, 0.85 * p_cnt),
                            fg_pct = 0.48, efg_pct = 0.54, tov_poss_pct = 0.10, score_poss_pct = 0.49,
                        ),
                    )
                end
            end

            # Gravity & shot quality for 2026 & 2027
            if yr >= 2026
                g_sc = is_kum ? 0.92 : clamp(4.5 * skill + randn(rng) * 2.0, -10.0, 16.0)
                onp = is_kum ? -6.36 : g_sc - 1.5
                offp = is_kum ? 2.62 : g_sc + 1.5
                push!(
                    grav_rows,
                    (
                        season = yr, season_type = "regular", player_id = pid, player_name = pname,
                        team_id = tid, team_abbreviation = tm, games_played = gp, minutes = mpg,
                        frames = round(Int, tot_min * 600), gravity_score = g_sc, avg_gravity_score = g_sc,
                        on_ball_perimeter_frames = round(Int, tot_min * 200),
                        on_ball_perimeter_gravity_score = onp, avg_on_ball_perimeter_gravity_score = onp,
                        off_ball_perimeter_frames = round(Int, tot_min * 260),
                        off_ball_perimeter_gravity_score = offp, avg_off_ball_perimeter_gravity_score = offp,
                        on_ball_interior_frames = round(Int, tot_min * 60),
                        on_ball_interior_gravity_score = is_kum ? -11.15 : 0.4 * g_sc,
                        avg_on_ball_interior_gravity_score = is_kum ? -11.15 : 0.4 * g_sc,
                        off_ball_interior_frames = round(Int, tot_min * 80),
                        off_ball_interior_gravity_score = is_kum ? 0.56 : 0.3 * g_sc,
                        avg_off_ball_interior_gravity_score = is_kum && yr == 2027 ? 0.56 : 0.3 * g_sc,
                        pts = pts / gp, reb = reb / gp, ast = ast / gp,
                    ),
                )
                fg2a_i = max(1, round(Int, fga - fg3a))
                fg3a_i = max(1, round(Int, fg3a))
                fg3m_i = min(fg3a_i, round(Int, fg3m))
                fg2m_i = min(fg2a_i, max(0, round(Int, fgm) - fg3m_i))
                push!(
                    sq_rows,
                    (
                        season = yr, season_type = "regular", player_id = pid, player_name = pname,
                        position = h_in >= 83 ? "C" : (h_in >= 78 ? "PF" : "SG"),
                        team_id = tid, team_abbreviation = tm,
                        fg2m = fg2m_i, fg2a = fg2a_i, fg3m = fg3m_i, fg3a = fg3a_i,
                        fgm = fg2m_i + fg3m_i, fga = fg2a_i + fg3a_i,
                        fg_pct = (fg2m_i + fg3m_i) / (fg2a_i + fg3a_i),
                        avg_shot_quality = is_kum ? 0.520 : 0.515,
                        fg_pct_above_expected = is_kum ? -0.074 : 0.01 * skill,
                        fg3_pct = fg3m_i / fg3a_i,
                        avg_shot_quality_3pt = is_kum ? 0.383 : 0.365,
                        fg3_pct_above_expected = is_kum ? 0.002 : 0.01 * skill,
                        avg_shot_quality_2pt = is_kum ? 0.594 : 0.580,
                        avg_defensive_hand_height = 88.9, avg_defender_ball_distance = 44.5,
                        avg_shooter_speed = 5.5, avg_rotation_degrees = 0.0,
                        avg_defender_pressure_score = is_kum ? 0.831 : 0.74,
                    ),
                )
            end

            # Player game logs for Kuminga across 2022:2027 (splitting 2026 GSW vs ATL)
            if is_kum
                for g in 1:gp
                    g_tm = (yr == 2026 && g <= 20) ? "GSW" : tm
                    (g_tid, _, _, g_ortg, g_drtg) = team_meta[g_tm]
                    t_idx = findfirst(x -> x[2] == g_tm, teams)
                    gid = string(yr * 10000 + t_idx * 100 + min(g, gp_max))
                    m_g = mpg + randn(rng) * 4.5
                    m_g = clamp(m_g, 10.0, 40.0)
                    pm_g = if g_tm == "MIN"
                        7.65 + randn(rng) * 9.0
                    elseif g_tm == "ATL"
                        6.25 + randn(rng) * 9.0
                    else
                        (yr == 2026 ? -1.45 : 0.8) + randn(rng) * 9.5
                    end
                    fga_g = max(4.0, round(Float64, m_g * (0.20 + 0.9 * usg) + randn(rng) * 2.5))
                    fg3a_g = clamp(round(Float64, fga_g * fg3r + randn(rng)), 0.0, fga_g)
                    fgm_g = clamp(round(Float64, fga_g * 0.47), 0.0, fga_g)
                    fg3m_g = clamp(round(Float64, fg3a_g * fg3_pct), 0.0, min(fg3a_g, fgm_g))
                    fta_g = round(Float64, 0.34 * fga_g)
                    ftm_g = round(Float64, 0.67 * fta_g)
                    pts_g = 2.0 * (fgm_g - fg3m_g) + 3.0 * fg3m_g + ftm_g
                    push!(
                        pgl_rows,
                        (
                            season = yr, season_type = "regular", game_id = gid,
                            game_date = "$(yr - 1)-11-$(lpad(mod1(g, 28), 2, '0'))",
                            team_id = g_tid, team_abbreviation = g_tm, player_id = pid,
                            player_name = pname, matchup = "$g_tm vs. OPP", wl = pm_g >= 0 ? "W" : "L",
                            min = m_g, fgm = fgm_g, fga = fga_g, fg3m = fg3m_g, fg3a = fg3a_g,
                            ftm = ftm_g, fta = fta_g, ast = 2.6, tov = 1.8, pts = pts_g,
                            plus_minus = round(Float64, pm_g),
                        ),
                    )
                end
            end
        end

        # Synthetic 2-man & 5-man lineups for GSW, ATL, MIN
        if yr in (2024, 2025, 2026, 2027)
            duo_specs = if yr <= 2025
                [("GSW", "S. Curry - J. Kuminga", 900.0, 117.5, 113.0),
                 ("GSW", "D. Green - J. Kuminga", 820.0, 115.2, 110.8)]
            elseif yr == 2026
                [("GSW", "S. Curry - J. Kuminga", 573.0, 112.4, 114.6),
                 ("GSW", "D. Green - J. Kuminga", 523.0, 109.8, 108.0),
                 ("ATL", "J. Kuminga - Z. Risacher", 391.0, 115.3, 102.8)]
            else
                [("MIN", "J. McDaniels - J. Kuminga", 1203.0, 112.3, 101.9),
                 ("MIN", "J. Kuminga - A. Dosunmu", 1139.0, 108.5, 98.2),
                 ("MIN", "R. Gobert - J. Kuminga", 1118.0, 109.0, 98.8),
                 ("MIN", "L. Ball - J. Kuminga", 893.0, 113.9, 98.8),
                 ("MIN", "A. Edwards - J. Kuminga", 219.0, 118.3, 97.2)]
            end
            for (idx_d, (dtm, dname, poss_d, ortg_d, drtg_d)) in enumerate(duo_specs)
                (tid, _, _, _, _) = team_meta[dtm]
                push!(
                    lin_rows,
                    (
                        season = yr, season_type = "regular", group_quantity = 2,
                        group_id = "-1630228-$(idx_d)-", group_name = dname,
                        team_id = tid, team_abbreviation = dtm, gp = 20, w = 13, l = 7,
                        min = poss_d * 0.48, poss = poss_d, off_rating = ortg_d, def_rating = drtg_d,
                        net_rating = ortg_d - drtg_d, ast_pct = 0.64, tm_tov_pct = 0.12,
                        efg_pct = 0.56, ts_pct = 0.58, oreb_pct = 0.25,
                    ),
                )
            end
            # Add extra league 2-man & 5-man lineups for partner-adjusted regressions
            for (tm_k, tm_info) in team_meta
                (tid, _, _, tortg, tdrtg) = tm_info
                tplayers = [sp for sp in roster if player_team_for_year(sp[1], sp[11], yr) == tm_k]
                length(tplayers) >= 5 || continue
                # 5-man lineup
                g5_names = join([p[2] for p in tplayers[1:5]], " - ")
                g5_id = "-" * join([p[1] for p in tplayers[1:5]], "-") * "-"
                net5 = (tortg - tdrtg) + (any(p -> p[1] == "1630228", tplayers[1:5]) ? 2.5 : 0.0)
                push!(
                    lin_rows,
                    (
                        season = yr, season_type = "regular", group_quantity = 5,
                        group_id = g5_id, group_name = g5_names,
                        team_id = tid, team_abbreviation = tm_k, gp = 18, w = 12, l = 6,
                        min = 160.0, poss = 320.0, off_rating = tortg + 1.5, def_rating = tortg + 1.5 - net5,
                        net_rating = net5, ast_pct = 0.63, tm_tov_pct = 0.12,
                        efg_pct = 0.55, ts_pct = 0.58, oreb_pct = 0.25,
                    ),
                )
                # 2-man pairs
                for a in 1:min(4, length(tplayers)), b in (a + 1):min(5, length(tplayers))
                    p1, p2 = tplayers[a], tplayers[b]
                    (p1[1] == "1630228" || p2[1] == "1630228") && continue
                    net2 = (tortg - tdrtg) + 1.5 * (p1[7] + p2[7]) + randn(rng) * 2.5
                    push!(
                        lin_rows,
                        (
                            season = yr, season_type = "regular", group_quantity = 2,
                            group_id = "-$(p1[1])-$(p2[1])-", group_name = "$(p1[2]) - $(p2[2])",
                            team_id = tid, team_abbreviation = tm_k, gp = 20, w = 11, l = 9,
                            min = 240.0, poss = 480.0, off_rating = tortg + 0.5 * net2, def_rating = tortg - 0.5 * net2,
                            net_rating = net2, ast_pct = 0.62, tm_tov_pct = 0.12,
                            efg_pct = 0.54, ts_pct = 0.57, oreb_pct = 0.24,
                        ),
                    )
                end
            end
        end
    end

    # Synthetic 2026-27 NBA contracts matching all roster players
    c_rows = NamedTuple[]
    for sp in roster
        (pid, pname, dyr, drd, h_in, _, skill, usg0, _, _, def_tm) = sp
        tm = player_team_for_year(pid, def_tm, 2027)
        is_rk = (drd == 1) && (2023 <= dyr <= 2026)
        sal = if pid == "1630228"
            6_064_000.0
        elseif is_rk
            clamp((3.0 + 3.2 * (1.0 + skill)) * 1e6, 2.2e6, 15.0e6)
        else
            clamp(exp(log(8.0) + 0.65 * skill + 1.2 * (usg0 - 0.20) + randn(rng) * 0.22) * 1e6, 2.3e6, 62.0e6)
        end
        sal2 = pid == "1630228" ? 6_367_200.0 : sal * 1.06
        push!(
            c_rows,
            (
                season = 2027,
                bref_id = "sim_" * pid,
                player_name = pname,
                name_key = normalize_player_name(pname),
                team_abbreviation = tm,
                salary_y1 = round(Float64, sal),
                salary_y2 = round(Float64, sal2),
                guaranteed = round(Float64, sal),
                y2_option = pid == "1630228" ? "player" : "none",
                cap_pct = sal / NBA_SALARY_CAP_2027,
            ),
        )
    end

    profiles = (
        player_base = DataFrame(pb_rows),
        player_adv = DataFrame(pa_rows),
        player_bio = DataFrame(bio_rows),
        player_scoring = DataFrame(sc_rows),
        tracking_poss = DataFrame(tp_rows),
        tracking_cs = DataFrame(cs_rows),
        tracking_pu = DataFrame(pu_rows),
        tracking_drives = DataFrame(drv_rows),
        synergy_off = DataFrame(syn_rows),
        hustle = DataFrame(hus_rows),
        team_adv = DataFrame(ta_rows),
        lineups_adv = DataFrame(lin_rows),
        player_game_logs = DataFrame(pgl_rows),
        team_game_logs = DataFrame(tgl_rows),
        gravity = DataFrame(grav_rows),
        shot_quality = DataFrame(sq_rows),
    )
    contracts = DataFrame(c_rows)
    validate_player_profiles(profiles)
    validate_nba_contracts(contracts)
    return (profiles = profiles, contracts = contracts)
end
