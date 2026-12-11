# Topic-agnostic NBA AWS Gravity, Shot Quality, Lineups, Matchups, and Game Logs ingestion

const GRAVITY_SDV_BASE_URL =
    "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/"

const GRAVITY_BUNDLE_KEYS = (
    :gravity,
    :shot_quality,
    :player_base,
    :player_adv,
    :tracking_cs,
    :tracking_pu,
    :tracking_pass,
    :tracking_drives,
    :tracking_speed,
    :lineups_adv,
    :lineups_ff,
    :player_game_logs,
    :team_game_logs,
    :game_matchups,
)

function _norm_gravity_season_type(val)::String
    ismissing(val) && return ""
    s = lowercase(strip(String(val)))
    if s in ("regular", "regular-season", "regular season", "2", "002")
        return "regular"
    elseif s in ("playoffs", "4", "004")
        return "playoffs"
    else
        return ""
    end
end

function _norm_game_id(val)::String
    ismissing(val) && return ""
    if val isa Integer
        return string(Int(val))
    elseif val isa AbstractFloat
        return isnan(val) ? "" : string(round(Int, val))
    end
    s = strip(String(val))
    isempty(s) && return ""
    s_nz = lstrip(s, '0')
    return isempty(s_nz) ? "0" : s_nz
end

function _parse_minutes_val(val)::Float64
    ismissing(val) && return 0.0
    if val isa Real
        v = Float64(val)
        return (isnan(v) || isinf(v)) ? 0.0 : v
    end
    s = strip(String(val))
    isempty(s) && return 0.0
    if occursin(':', s)
        parts = split(s, ':')
        m = tryparse(Float64, parts[1])
        sec = length(parts) >= 2 ? tryparse(Float64, parts[2]) : 0.0
        return (isnothing(m) ? 0.0 : m) + (isnothing(sec) ? 0.0 : sec) / 60.0
    end
    v = tryparse(Float64, s)
    return isnothing(v) ? 0.0 : v
end

function _filter_gravity_season_type!(df::DataFrame, col::Symbol = :season_type)
    hasproperty(df, col) || return df
    st = String[_norm_gravity_season_type(v) for v in df[!, col]]
    df.season_type = st
    filter!(r -> !isempty(r.season_type), df)
    return df
end

function _dedup_player_season!(df::DataFrame; min_col::Symbol = :min)
    nrow(df) == 0 && return df
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    nrow(df) == 0 && return df
    if hasproperty(df, min_col)
        df._sort_min = Float64[_parse_minutes_val(v) for v in df[!, min_col]]
        sort!(df, [:season, :season_type, :player_id, :_sort_min]; rev = [false, false, false, true])
        select!(df, Not(:_sort_min))
    end
    unique!(df, [:season, :season_type, :player_id])
    return df
end

function _fetch_or_read_parquet(
    rel_url::AbstractString,
    dest::AbstractString;
    force::Bool = false,
    override_path::Union{Nothing, AbstractString} = nothing,
)::DataFrame
    if !isnothing(override_path)
        isfile(override_path) || throw(ArgumentError("Parquet override not found: $override_path"))
        return _read_parquet_mem(override_path)
    end
    _download_if_missing(GRAVITY_SDV_BASE_URL * rel_url, dest; force = force)
    return _read_parquet_mem(dest)
end

function _clean_gravity_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    df.first_name = String.(coalesce.(df.first_name, ""))
    df.last_name = String.(coalesce.(df.last_name, ""))
    df.player_name = String[strip(df.first_name[i] * " " * df.last_name[i]) for i in 1:nrow(df)]
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    df.team_abbreviation = String.(coalesce.(df.team_abbreviation, ""))
    int_cols = (
        :frames,
        :on_ball_perimeter_frames,
        :off_ball_perimeter_frames,
        :on_ball_interior_frames,
        :off_ball_interior_frames,
        :games_played,
    )
    float_cols = (
        :gravity_score,
        :avg_gravity_score,
        :on_ball_perimeter_gravity_score,
        :avg_on_ball_perimeter_gravity_score,
        :off_ball_perimeter_gravity_score,
        :avg_off_ball_perimeter_gravity_score,
        :on_ball_interior_gravity_score,
        :avg_on_ball_interior_gravity_score,
        :off_ball_interior_gravity_score,
        :avg_off_ball_interior_gravity_score,
        :minutes,
        :pts,
        :reb,
        :ast,
    )
    _tighten_tracking_types!(df, (), int_cols, float_cols)
    _dedup_player_season!(df; min_col = :minutes)
    return select(
        df,
        :season,
        :season_type,
        :player_id,
        :player_name,
        :team_id,
        :team_abbreviation,
        :games_played,
        :minutes,
        :frames,
        :gravity_score,
        :avg_gravity_score,
        :on_ball_perimeter_frames,
        :on_ball_perimeter_gravity_score,
        :avg_on_ball_perimeter_gravity_score,
        :off_ball_perimeter_frames,
        :off_ball_perimeter_gravity_score,
        :avg_off_ball_perimeter_gravity_score,
        :on_ball_interior_frames,
        :on_ball_interior_gravity_score,
        :avg_on_ball_interior_gravity_score,
        :off_ball_interior_frames,
        :off_ball_interior_gravity_score,
        :avg_off_ball_interior_gravity_score,
        :pts,
        :reb,
        :ast,
    )
end

function _clean_shot_quality_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    df.player_name = String.(coalesce.(df.player_name, ""))
    df.position = String[normalize_position(v) for v in df.position]
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    df.team_abbreviation = String.(coalesce.(df.team_abbreviation, ""))
    int_cols = (:fg2m, :fg2a, :fg3m, :fg3a, :fgm, :fga)
    float_cols = (
        :avg_shot_quality,
        :avg_made_shot_quality,
        :avg_missed_shot_quality,
        :avg_shot_quality_2pt,
        :avg_shot_quality_3pt,
        :fg_pct,
        :fg_pct_above_expected,
        :fg3_pct,
        :fg3_pct_above_expected,
        :avg_defensive_hand_height,
        :avg_defender_ball_distance,
        :avg_shooter_speed,
        :avg_rotation_degrees,
        :avg_defender_pressure_score,
    )
    _tighten_tracking_types!(df, (), int_cols, float_cols)
    df._sort_fga = copy(df.fga)
    sort!(df, [:season, :season_type, :player_id, :_sort_fga]; rev = [false, false, false, true])
    unique!(df, [:season, :season_type, :player_id])
    return select(
        df,
        :season,
        :season_type,
        :player_id,
        :player_name,
        :position,
        :team_id,
        :team_abbreviation,
        :fg2m,
        :fg2a,
        :fg3m,
        :fg3a,
        :fgm,
        :fga,
        :fg_pct,
        :avg_shot_quality,
        :fg_pct_above_expected,
        :fg3_pct,
        :avg_shot_quality_3pt,
        :fg3_pct_above_expected,
        :avg_shot_quality_2pt,
        :avg_defensive_hand_height,
        :avg_defender_ball_distance,
        :avg_shooter_speed,
        :avg_rotation_degrees,
        :avg_defender_pressure_score,
    )
end

function _clean_player_base_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    fg3m_src = hasproperty(df, :fg3_m) ? df.fg3_m : df.fg3m
    fg3a_src = hasproperty(df, :fg3_a) ? df.fg3_a : df.fg3a
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        player_name = String.(coalesce.(df.player_name, "")),
        team_id = String[_norm_id_str(v) for v in df.team_id],
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        age = Int[_safe_int(v) for v in df.age],
        gp = Int[_safe_int(v) for v in df.gp],
        w = Int[_safe_int(v) for v in df.w],
        l = Int[_safe_int(v) for v in df.l],
        min = Float64[_parse_minutes_val(v) for v in df.min],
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
        tov = Float64[_safe_float(v) for v in df.tov],
        pts = Float64[_safe_float(v) for v in df.pts],
        plus_minus = Float64[_safe_float(v) for v in df.plus_minus],
    )
    return out
end

function _clean_player_adv_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        min = Float64[_parse_minutes_val(v) for v in df.min],
        off_rating = Float64[_safe_float(v) for v in df.off_rating],
        def_rating = Float64[_safe_float(v) for v in df.def_rating],
        net_rating = Float64[_safe_float(v) for v in df.net_rating],
        ast_pct = Float64[_safe_float(v) for v in df.ast_pct],
        tm_tov_pct = Float64[_safe_float(v) for v in df.tm_tov_pct],
        efg_pct = Float64[_safe_float(v) for v in df.efg_pct],
        ts_pct = Float64[_safe_float(v) for v in df.ts_pct],
        usg_pct = Float64[_safe_float(v) for v in df.usg_pct],
        pie = Float64[_safe_float(v) for v in df.pie],
        poss = Float64[_safe_float(v) for v in df.poss],
    )
    for col in (:ast_pct, :tm_tov_pct, :efg_pct, :ts_pct, :usg_pct, :pie)
        _normalize_proportion_col!(out, col)
    end
    return out
end

function _clean_tracking_cs_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        cs_fgm = Float64[_safe_float(v) for v in df.catch_shoot_fgm],
        cs_fga = Float64[_safe_float(v) for v in df.catch_shoot_fga],
        cs_fg3m = Float64[_safe_float(v) for v in df.catch_shoot_fg3_m],
        cs_fg3a = Float64[_safe_float(v) for v in df.catch_shoot_fg3_a],
        cs_efg_pct = Float64[_safe_float(v) for v in df.catch_shoot_efg_pct],
    )
    _normalize_proportion_col!(out, :cs_efg_pct)
    return out
end

function _clean_tracking_pu_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        pu_fgm = Float64[_safe_float(v) for v in df.pull_up_fgm],
        pu_fga = Float64[_safe_float(v) for v in df.pull_up_fga],
        pu_fg3m = Float64[_safe_float(v) for v in df.pull_up_fg3_m],
        pu_fg3a = Float64[_safe_float(v) for v in df.pull_up_fg3_a],
        pu_efg_pct = Float64[_safe_float(v) for v in df.pull_up_efg_pct],
    )
    _normalize_proportion_col!(out, :pu_efg_pct)
    return out
end

function _clean_tracking_pass_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    return DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        passes_made = Float64[_safe_float(v) for v in df.passes_made],
        passes_received = Float64[_safe_float(v) for v in df.passes_received],
        secondary_ast = Float64[_safe_float(v) for v in df.secondary_ast],
        potential_ast = Float64[_safe_float(v) for v in df.potential_ast],
        ast_pts_created = Float64[_safe_float(v) for v in df.ast_pts_created],
    )
end

function _clean_tracking_drives_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        drives = Float64[_safe_float(v) for v in df.drives],
        drive_fga = Float64[_safe_float(v) for v in df.drive_fga],
        drive_pts = Float64[_safe_float(v) for v in df.drive_pts],
        drive_passes = Float64[_safe_float(v) for v in df.drive_passes],
        drive_ast = Float64[_safe_float(v) for v in df.drive_ast],
        drive_tov = Float64[_safe_float(v) for v in df.drive_tov],
    )
    return out
end

function _clean_tracking_speed_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    filter!(r -> !isempty(r.player_id), df)
    _dedup_player_season!(df; min_col = :min)
    return DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        player_id = String.(df.player_id),
        dist_miles_off = Float64[_safe_float(v) for v in df.dist_miles_off],
        dist_miles_def = Float64[_safe_float(v) for v in df.dist_miles_def],
        avg_speed_off = Float64[_safe_float(v) for v in df.avg_speed_off],
        avg_speed_def = Float64[_safe_float(v) for v in df.avg_speed_def],
    )
end

function _clean_lineups_adv_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    df.season = fill(yr, nrow(df))
    df.group_id = String.(coalesce.(df.group_id, ""))
    df.group_name = String.(coalesce.(df.group_name, ""))
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    df.team_abbreviation = String.(coalesce.(df.team_abbreviation, ""))
    filter!(r -> !isempty(r.group_id), df)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        group_quantity = Int[_safe_int(v) for v in df.group_quantity],
        group_id = df.group_id,
        group_name = df.group_name,
        team_id = df.team_id,
        team_abbreviation = df.team_abbreviation,
        gp = Int[_safe_int(v) for v in df.gp],
        w = Int[_safe_int(v) for v in df.w],
        l = Int[_safe_int(v) for v in df.l],
        min = Float64[_parse_minutes_val(v) for v in df.min],
        poss = Float64[_safe_float(v) for v in df.poss],
        off_rating = Float64[_safe_float(v) for v in df.off_rating],
        def_rating = Float64[_safe_float(v) for v in df.def_rating],
        net_rating = Float64[_safe_float(v) for v in df.net_rating],
        ast_pct = Float64[_safe_float(v) for v in df.ast_pct],
        tm_tov_pct = Float64[_safe_float(v) for v in df.tm_tov_pct],
        efg_pct = Float64[_safe_float(v) for v in df.efg_pct],
        ts_pct = Float64[_safe_float(v) for v in df.ts_pct],
        oreb_pct = Float64[_safe_float(v) for v in df.oreb_pct],
    )
    for col in (:ast_pct, :tm_tov_pct, :efg_pct, :ts_pct, :oreb_pct)
        _normalize_proportion_col!(out, col)
    end
    sort!(out, [:season, :season_type, :group_quantity, :group_id, :poss]; rev = [false, false, false, false, true])
    unique!(out, [:season, :season_type, :group_quantity, :group_id, :team_id])
    return out
end

function _clean_lineups_ff_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    if hasproperty(df, :per_mode)
        filter!(r -> ismissing(r.per_mode) || lowercase(strip(String(r.per_mode))) == "totals", df)
    end
    df.season = fill(yr, nrow(df))
    df.group_id = String.(coalesce.(df.group_id, ""))
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    filter!(r -> !isempty(r.group_id), df)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        group_quantity = Int[_safe_int(v) for v in df.group_quantity],
        group_id = df.group_id,
        team_id = df.team_id,
        fta_rate = Float64[_safe_float(v) for v in df.fta_rate],
        opp_efg_pct = Float64[_safe_float(v) for v in df.opp_efg_pct],
        opp_fta_rate = Float64[_safe_float(v) for v in df.opp_fta_rate],
        opp_tov_pct = Float64[_safe_float(v) for v in df.opp_tov_pct],
        opp_oreb_pct = Float64[_safe_float(v) for v in df.opp_oreb_pct],
    )
    for col in (:fta_rate, :opp_efg_pct, :opp_fta_rate, :opp_tov_pct, :opp_oreb_pct)
        _normalize_proportion_col!(out, col)
    end
    unique!(out, [:season, :season_type, :group_quantity, :group_id, :team_id])
    return out
end

function _clean_player_game_logs_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.player_id = String[_norm_id_str(v) for v in df.player_id]
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    df.game_id = String[_norm_game_id(v) for v in df.game_id]
    filter!(r -> !isempty(r.player_id) && !isempty(r.game_id), df)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        game_id = df.game_id,
        game_date = String.(coalesce.(df.game_date, "")),
        team_id = df.team_id,
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        player_id = df.player_id,
        player_name = String.(coalesce.(df.player_name, "")),
        matchup = String.(coalesce.(df.matchup, "")),
        wl = String.(coalesce.(df.wl, "")),
        min = Float64[_parse_minutes_val(v) for v in df.min],
        fgm = Float64[_safe_float(v) for v in df.fgm],
        fga = Float64[_safe_float(v) for v in df.fga],
        fg3m = Float64[_safe_float(v) for v in df.fg3m],
        fg3a = Float64[_safe_float(v) for v in df.fg3a],
        ftm = Float64[_safe_float(v) for v in df.ftm],
        fta = Float64[_safe_float(v) for v in df.fta],
        ast = Float64[_safe_float(v) for v in df.ast],
        tov = Float64[_safe_float(v) for v in df.tov],
        pts = Float64[_safe_float(v) for v in df.pts],
        plus_minus = Float64[_safe_float(v) for v in df.plus_minus],
    )
    unique!(out, [:game_id, :player_id])
    return out
end

function _clean_team_game_logs_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    _filter_gravity_season_type!(df, :season_type)
    df.season = fill(yr, nrow(df))
    df.team_id = String[_norm_id_str(v) for v in df.team_id]
    df.game_id = String[_norm_game_id(v) for v in df.game_id]
    filter!(r -> !isempty(r.team_id) && !isempty(r.game_id), df)
    out = DataFrame(
        season = Int.(df.season),
        season_type = String.(df.season_type),
        game_id = df.game_id,
        game_date = String.(coalesce.(df.game_date, "")),
        team_id = df.team_id,
        team_abbreviation = String.(coalesce.(df.team_abbreviation, "")),
        matchup = String.(coalesce.(df.matchup, "")),
        wl = String.(coalesce.(df.wl, "")),
        min = Float64[_parse_minutes_val(v) for v in df.min],
        fgm = Float64[_safe_float(v) for v in df.fgm],
        fga = Float64[_safe_float(v) for v in df.fga],
        fg3m = Float64[_safe_float(v) for v in df.fg3m],
        fg3a = Float64[_safe_float(v) for v in df.fg3a],
        ftm = Float64[_safe_float(v) for v in df.ftm],
        fta = Float64[_safe_float(v) for v in df.fta],
        oreb = Float64[_safe_float(v) for v in df.oreb],
        dreb = Float64[_safe_float(v) for v in df.dreb],
        ast = Float64[_safe_float(v) for v in df.ast],
        tov = Float64[_safe_float(v) for v in df.tov],
        pts = Float64[_safe_float(v) for v in df.pts],
        plus_minus = Float64[_safe_float(v) for v in df.plus_minus],
    )
    unique!(out, [:game_id, :team_id])
    return out
end

function _clean_game_matchups_table(raw::DataFrame, yr::Int)::DataFrame
    df = copy(raw)
    st_src = hasproperty(df, :season_type_id) ? df.season_type_id : df.season_type
    df.season_type = String[_norm_gravity_season_type(v) for v in st_src]
    filter!(r -> !isempty(r.season_type), df)
    df.season = fill(yr, nrow(df))
    df.game_id = String[_norm_game_id(v) for v in df.game_id]
    df.off_person_id = String[_norm_id_str(v) for v in df.off_person_id]
    df.def_person_id = String[_norm_id_str(v) for v in df.def_person_id]
    df.off_team_id = String[_norm_id_str(v) for v in df.off_team_id]
    df.def_team_id = String[_norm_id_str(v) for v in df.def_team_id]
    filter!(r -> !isempty(r.game_id) && !isempty(r.off_person_id) && !isempty(r.def_person_id), df)
    return DataFrame(
        season = Int.(df.season),
        season_type = df.season_type,
        game_id = df.game_id,
        off_team_id = df.off_team_id,
        def_team_id = df.def_team_id,
        off_person_id = df.off_person_id,
        def_person_id = df.def_person_id,
        partial_possessions = Float64[_safe_float(v) for v in df.partial_possessions],
        switches_on = Float64[_safe_float(v) for v in df.switches_on],
        player_points = Float64[_safe_float(v) for v in df.player_points],
        team_points = Float64[_safe_float(v) for v in df.team_points],
        matchup_assists = Float64[_safe_float(v) for v in df.matchup_assists],
        matchup_potential_assists = Float64[_safe_float(v) for v in df.matchup_potential_assists],
        matchup_turnovers = Float64[_safe_float(v) for v in df.matchup_turnovers],
        matchup_fgm = Float64[_safe_float(v) for v in df.matchup_field_goals_made],
        matchup_fga = Float64[_safe_float(v) for v in df.matchup_field_goals_attempted],
        matchup_fg3m = Float64[_safe_float(v) for v in df.matchup_three_pointers_made],
        matchup_fg3a = Float64[_safe_float(v) for v in df.matchup_three_pointers_attempted],
        help_fga = Float64[_safe_float(v) for v in df.help_field_goals_attempted],
        help_fgm = Float64[_safe_float(v) for v in df.help_field_goals_made],
    )
end

function _fetch_gravity_season(yr::Int, raw_dir::AbstractString; force::Bool = false)
    specs = (
        gravity = ("nba_stats_gravity/gravity_$(yr).parquet", _clean_gravity_table),
        shot_quality = ("nba_stats_shot_quality/shot_quality_$(yr).parquet", _clean_shot_quality_table),
        player_base = ("nba_stats_leaguedash/player_stats_base_$(yr).parquet", _clean_player_base_table),
        player_adv = ("nba_stats_leaguedash/player_stats_advanced_$(yr).parquet", _clean_player_adv_table),
        tracking_cs = ("nba_stats_leaguedash/player_tracking_catchshoot_$(yr).parquet", _clean_tracking_cs_table),
        tracking_pu = ("nba_stats_leaguedash/player_tracking_pullupshot_$(yr).parquet", _clean_tracking_pu_table),
        tracking_pass = ("nba_stats_leaguedash/player_tracking_passing_$(yr).parquet", _clean_tracking_pass_table),
        tracking_drives = ("nba_stats_leaguedash/player_tracking_drives_$(yr).parquet", _clean_tracking_drives_table),
        tracking_speed = ("nba_stats_leaguedash/player_tracking_speeddistance_$(yr).parquet", _clean_tracking_speed_table),
        lineups_adv = ("nba_stats_leaguedash/lineups_advanced_$(yr).parquet", _clean_lineups_adv_table),
        lineups_ff = ("nba_stats_leaguedash/lineups_fourfactors_$(yr).parquet", _clean_lineups_ff_table),
        player_game_logs = ("nba_stats_player_game_logs/player_game_logs_$(yr).parquet", _clean_player_game_logs_table),
        team_game_logs = ("nba_stats_team_game_logs/team_game_logs_$(yr).parquet", _clean_team_game_logs_table),
        game_matchups = ("nba_stats_game_matchups/game_matchups_$(yr).parquet", _clean_game_matchups_table),
    )

    out = Dict{Symbol, DataFrame}()
    for (key, (rel_url, cleaner)) in pairs(specs)
        dest = joinpath(raw_dir, basename(rel_url))
        raw = _fetch_or_read_parquet(rel_url, dest; force = force)
        out[key] = cleaner(raw, yr)
    end
    return out
end

"""
    fetch_nba_gravity_data(; seasons=(2026, 2027), cache_dir=default_cache_dir(), force=false, parquet_dir=nothing) -> NamedTuple

Fetch and normalize the 2025–26 and 2026–27 NBA official AWS `Gravity`, `Shot Quality`,
lineup, tracking, matchup, and game-log datasets from SportsDataverse Parquet releases.
Results are cached as clean Parquet tables under `joinpath(cache_dir, "gravity_suite")`.
"""
function fetch_nba_gravity_data(;
    seasons = (2026, 2027),
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    parquet_dir::Union{Nothing, AbstractString} = nothing,
)
    if !isnothing(parquet_dir)
        return load_gravity_data(parquet_dir)
    end

    s_sorted = sort(collect(Int.(seasons)))
    tag = join(s_sorted, "_")
    bundle_dir = joinpath(cache_dir, "gravity_suite", "bundle_$(tag)")
    raw_dir = joinpath(cache_dir, "gravity_suite", "raw")
    mkpath(raw_dir)

    all_cached = all(k -> isfile(joinpath(bundle_dir, "$(k).parquet")), GRAVITY_BUNDLE_KEYS)
    if all_cached && !force
        return load_gravity_data(bundle_dir)
    end

    acc = Dict{Symbol, Vector{DataFrame}}(k => DataFrame[] for k in GRAVITY_BUNDLE_KEYS)
    for (idx, yr) in enumerate(s_sorted)
        @info "Fetching NBA Gravity suite for season $(season_string(yr)) ($idx/$(length(s_sorted)))..."
        sd = _fetch_gravity_season(yr, raw_dir; force = force)
        for k in GRAVITY_BUNDLE_KEYS
            push!(acc[k], sd[k])
        end
    end

    bundle = NamedTuple{GRAVITY_BUNDLE_KEYS}(
        Tuple(vcat(acc[k]...; cols = :union) for k in GRAVITY_BUNDLE_KEYS),
    )
    validate_gravity_data(bundle)
    save_gravity_data(bundle_dir, bundle)
    return bundle
end

"""
    validate_gravity_data(data::NamedTuple) -> Bool

Validate that the NBA Gravity data bundle contains all 14 normalized tables, required columns,
and valid normalized `season_type` values (`"regular"` or `"playoffs"`).
"""
function validate_gravity_data(data::NamedTuple)::Bool
    for key in GRAVITY_BUNDLE_KEYS
        hasproperty(data, key) || throw(ArgumentError("Missing field :$key in gravity data bundle"))
        df = getproperty(data, key)
        df isa AbstractDataFrame || throw(ArgumentError("Field :$key must be a DataFrame"))
        nrow(df) > 0 || throw(ArgumentError("Table :$key in gravity data bundle is empty"))
        hasproperty(df, :season) || throw(ArgumentError("Table :$key missing :season"))
        hasproperty(df, :season_type) || throw(ArgumentError("Table :$key missing :season_type"))
        for st in df.season_type
            st in ("regular", "playoffs") ||
                throw(ArgumentError("Invalid normalized season_type '$st' in :$key"))
        end
    end

    req_cols = (
        gravity = (:player_id, :gravity_score, :on_ball_perimeter_gravity_score, :off_ball_perimeter_gravity_score),
        shot_quality = (:player_id, :fga, :avg_shot_quality, :avg_defender_ball_distance, :avg_defender_pressure_score),
        player_base = (:player_id, :min, :fg3a, :fga, :ast, :pts),
        player_adv = (:player_id, :off_rating, :usg_pct, :ts_pct, :ast_pct),
        lineups_adv = (:group_quantity, :group_id, :team_id, :poss, :off_rating),
        player_game_logs = (:game_id, :player_id, :team_id, :fga, :ast, :pts),
        team_game_logs = (:game_id, :team_id, :fga, :fta, :oreb, :tov, :pts, :wl),
        game_matchups = (:game_id, :off_person_id, :def_person_id, :partial_possessions, :switches_on),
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
    save_gravity_data(dir::AbstractString, data::NamedTuple) -> String

Write all 14 normalized tables in `data` as Parquet files under `dir`.
"""
function save_gravity_data(dir::AbstractString, data::NamedTuple)::String
    validate_gravity_data(data)
    isdir(dir) || mkpath(dir)
    for key in GRAVITY_BUNDLE_KEYS
        df = _materialize_for_parquet(getproperty(data, key))
        Parquet2.writefile(joinpath(dir, "$(key).parquet"), df)
    end
    return String(dir)
end

"""
    load_gravity_data(dir::AbstractString) -> NamedTuple

Load the 14-table NBA Gravity Parquet bundle from `dir` using in-memory `Parquet2.Dataset(read(path))`
and tighten nullable column types.
"""
function load_gravity_data(dir::AbstractString)
    tbls = Vector{DataFrame}(undef, length(GRAVITY_BUNDLE_KEYS))
    for (i, key) in enumerate(GRAVITY_BUNDLE_KEYS)
        p = joinpath(dir, "$(key).parquet")
        isfile(p) || throw(ArgumentError("Missing gravity Parquet file: $p"))
        df = _read_parquet_mem(p)
        # Tighten strings and numeric columns from Parquet nullable vectors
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
    bundle = NamedTuple{GRAVITY_BUNDLE_KEYS}(Tuple(tbls))
    validate_gravity_data(bundle)
    return bundle
end

"""
    simulate_gravity_dataset(; seed=2026) -> NamedTuple

Generate a compact, deterministic, schema-faithful synthetic dataset covering 2026
(regular + playoffs) and 2027 (regular), including an unqualified Curry-like high-gravity
shooter (`player_id="201939"`), a Draymond-like negative-gravity playmaker (`"203110"`),
and a Gobert-like negative-gravity rim specialist (`"203497"`), for offline unit testing.
"""
function simulate_gravity_dataset(; seed::Int = 2026)
    rng = MersenneTwister(seed)

    # Roster of 30 synthetic players across 6 teams (5 players per team)
    # Team 1 (GSW) has unqualified Curry (201939), Draymond (203110), and 3 spacers
    # Team 2 (MIN) has Edwards (1630162) and Gobert (203497)
    # Team 3 (OKC) has SGA (1628983)
    # Team 4 (LAL) has Luka (1629029)
    # Team 5 (HOU) has KD (201142) and Amen (1641708)
    # Team 6 (MIA) has Klay-type spacer (202691)
    teams = [
        ("1610612744", "GSW"),
        ("1610612750", "MIN"),
        ("1610612760", "OKC"),
        ("1610612747", "LAL"),
        ("1610612745", "HOU"),
        ("1610612748", "MIA"),
    ]

    specs = [
        # pid, name, pos, tid, tabb, qualified26, true_grav, onP_bias, offP_bias, usg, fg3_rate, pot_ast36
        ("201939", "Stephen Curry", "PG", "1610612744", "GSW", false, 20.0, 14.0, 23.0, 0.30, 0.58, 9.5),
        ("203110", "Draymond Green", "PF", "1610612744", "GSW", true, -7.0, -10.5, -3.0, 0.14, 0.34, 11.2),
        ("1630541", "Moses Moody", "SG", "1610612744", "GSW", true, 4.5, -2.5, 6.8, 0.18, 0.52, 3.2),
        ("1641764", "Brandin Podziemski", "SG", "1610612744", "GSW", true, 2.6, -0.5, 6.2, 0.19, 0.42, 6.4),
        ("1630611", "Gui Santos", "SF", "1610612744", "GSW", true, 0.2, -3.0, 3.6, 0.16, 0.44, 3.6),

        ("1630162", "Anthony Edwards", "SG", "1610612750", "MIN", true, 14.7, 15.5, 15.4, 0.31, 0.44, 7.8),
        ("203497", "Rudy Gobert", "C", "1610612750", "MIN", true, -9.8, -5.8, -9.2, 0.13, 0.01, 2.1),
        ("1630183", "Jaden McDaniels", "SF", "1610612750", "MIN", true, 2.1, -1.2, 4.0, 0.17, 0.39, 3.5),
        ("1628978", "Donte DiVincenzo", "SG", "1610612750", "MIN", true, 7.2, 2.1, 10.2, 0.19, 0.62, 5.1),
        ("1629675", "Naz Reid", "PF", "1610612750", "MIN", true, 4.1, 1.5, 6.5, 0.22, 0.48, 3.0),

        ("1628983", "Shai Gilgeous-Alexander", "PG", "1610612760", "OKC", true, 14.7, 12.8, 19.8, 0.33, 0.25, 10.6),
        ("1631114", "Jalen Williams", "SF", "1610612760", "OKC", true, 8.9, 8.2, 9.4, 0.25, 0.33, 8.1),
        ("1631096", "Chet Holmgren", "C", "1610612760", "OKC", true, 5.5, 3.8, 7.4, 0.21, 0.38, 3.9),
        ("1630198", "Isaiah Joe", "SG", "1610612760", "OKC", true, 8.1, 1.0, 12.8, 0.17, 0.72, 2.4),
        ("1629652", "Luguentz Dort", "SG", "1610612760", "OKC", true, -1.8, -5.0, 1.2, 0.15, 0.55, 2.8),

        ("1629029", "Luka Doncic", "PG", "1610612747", "LAL", true, 14.2, 16.8, 16.8, 0.35, 0.46, 13.8),
        ("2544", "LeBron James", "PF", "1610612747", "LAL", true, 10.4, 11.2, 9.8, 0.28, 0.31, 11.4),
        ("1630559", "Austin Reaves", "SG", "1610612747", "LAL", true, 7.5, 6.8, 8.4, 0.23, 0.42, 7.9),
        ("1629060", "Rui Hachimura", "PF", "1610612747", "LAL", true, 1.2, -1.5, 3.8, 0.18, 0.37, 2.1),
        ("1629637", "Jaxson Hayes", "C", "1610612747", "LAL", true, -8.5, -11.0, -7.2, 0.13, 0.02, 1.6),

        ("201142", "Kevin Durant", "PF", "1610612745", "HOU", true, 16.0, 13.1, 18.8, 0.29, 0.35, 7.2),
        ("1641708", "Amen Thompson", "SF", "1610612745", "HOU", true, -7.4, -10.8, -5.2, 0.19, 0.12, 7.8),
        ("1630578", "Alperen Sengun", "C", "1610612745", "HOU", true, 5.2, 4.1, 2.0, 0.27, 0.08, 9.4),
        ("1630224", "Jalen Green", "SG", "1610612745", "HOU", true, 9.1, 8.4, 10.2, 0.26, 0.44, 5.2),
        ("1631095", "Jabari Smith Jr.", "PF", "1610612745", "HOU", true, 2.5, -1.2, 5.8, 0.17, 0.47, 2.5),

        ("202691", "Klay Thompson", "SG", "1610612748", "MIA", true, 12.1, 4.8, 15.6, 0.22, 0.65, 3.4),
        ("1629639", "Tyler Herro", "PG", "1610612748", "MIA", true, 10.6, 10.2, 11.4, 0.27, 0.45, 8.3),
        ("1628389", "Bam Adebayo", "C", "1610612748", "MIA", true, -1.5, -2.8, -1.8, 0.22, 0.12, 6.2),
        ("1629130", "Duncan Robinson", "SF", "1610612748", "MIA", true, 11.5, 5.0, 15.2, 0.16, 0.78, 3.8),
        ("1631107", "Nikola Jovic", "PF", "1610612748", "MIA", true, 0.8, -2.0, 3.2, 0.17, 0.46, 4.2),
    ]

    # Add 40 extra league-wide players for well-conditioned CV and regressions
    extra_specs = Tuple{String, String, String, String, String, Bool, Float64, Float64, Float64, Float64, Float64, Float64}[]
    for i in 1:40
        pid = string(900000 + i)
        t = teams[mod1(i, length(teams))]
        g = clamp(randn(rng) * 7.5, -11.0, 14.0)
        onP = g + randn(rng) * 3.0
        offP = g + randn(rng) * 3.0
        usg = clamp(0.18 + 0.005 * g + randn(rng) * 0.03, 0.11, 0.34)
        fg3r = clamp(0.36 + 0.015 * offP + randn(rng) * 0.10, 0.05, 0.78)
        past = clamp(4.5 + 0.18 * onP + randn(rng) * 2.0, 1.0, 13.0)
        pos = ("PG", "SG", "SF", "PF", "C")[mod1(i, 5)]
        push!(extra_specs, (pid, "Player $i", pos, t[1], t[2], true, g, onP, offP, usg, fg3r, past))
    end
    all_specs = vcat(specs, extra_specs)

    grav_rows = NamedTuple[]
    sq_rows = NamedTuple[]
    pb_rows = NamedTuple[]
    pa_rows = NamedTuple[]
    cs_rows = NamedTuple[]
    pu_rows = NamedTuple[]
    pass_rows = NamedTuple[]
    drv_rows = NamedTuple[]
    spd_rows = NamedTuple[]

    for (yr, st, is_po) in ((2026, "regular", false), (2026, "playoffs", true), (2027, "regular", false))
        for sp in all_specs
            (pid, pname, pos, tid, tabb, q26, tg, onP, offP, usg, fg3r, past) = sp
            # In 2026 playoffs only top 4 teams participate
            is_po && !(tabb in ("GSW", "MIN", "OKC", "LAL")) && continue
            # Curry unqualified in 2026 regular gravity, and absent in 2027 gravity
            gp = (pid == "201939" && yr == 2026 && !is_po) ? 43 : (yr == 2027 ? 21 : (is_po ? 12 : 68))
            mins = gp * (26.0 + 8.0 * (usg > 0.24))
            g_obs = tg + (is_po ? 2.5 + 0.18 * max(tg, 0.0) : 0.0) + randn(rng) * 0.6
            onP_obs = onP + (is_po ? 2.2 + 0.15 * max(onP, 0.0) : 0.0) + randn(rng) * 0.6
            offP_obs = offP + (is_po ? 2.8 + 0.15 * max(offP, 0.0) : 0.0) + randn(rng) * 0.6
            onI_obs = 0.55 * g_obs - 4.0 + randn(rng) * 1.2
            offI_obs = 0.50 * g_obs - 3.5 + randn(rng) * 1.2

            include_grav = !(pid == "201939" && !is_po)
            if include_grav
                push!(
                    grav_rows,
                    (
                        season = yr,
                        season_type = st,
                        player_id = pid,
                        player_name = pname,
                        team_id = tid,
                        team_abbreviation = tabb,
                        games_played = gp,
                        minutes = mins / gp,
                        frames = round(Int, mins * 600),
                        gravity_score = g_obs,
                        avg_gravity_score = g_obs,
                        on_ball_perimeter_frames = round(Int, mins * 220),
                        on_ball_perimeter_gravity_score = onP_obs,
                        avg_on_ball_perimeter_gravity_score = onP_obs,
                        off_ball_perimeter_frames = round(Int, mins * 260),
                        off_ball_perimeter_gravity_score = offP_obs,
                        avg_off_ball_perimeter_gravity_score = offP_obs,
                        on_ball_interior_frames = round(Int, mins * 50),
                        on_ball_interior_gravity_score = onI_obs,
                        avg_on_ball_interior_gravity_score = onI_obs,
                        off_ball_interior_frames = round(Int, mins * 70),
                        off_ball_interior_gravity_score = offI_obs,
                        avg_off_ball_interior_gravity_score = offI_obs,
                        pts = (10.0 + 38.0 * usg) * (mins / gp) / 32.0,
                        reb = pos == "C" ? 9.5 : 4.2,
                        ast = past * 0.52,
                    ),
                )
            end

            fga = round(Int, mins * (0.20 + 0.95 * usg))
            fg3a = round(Int, fga * fg3r)
            fg2a = max(0, fga - fg3a)
            press = clamp(0.70 + 0.008 * max(tg, 0.0) + 0.004 * min(tg, 0.0) + randn(rng) * 0.03, 0.55, 0.92)
            dist = clamp(42.0 - 0.65 * max(tg, 0.0) - 0.35 * min(tg, 0.0) + randn(rng) * 2.0, 22.0, 58.0)
            sq = clamp(0.56 - 0.18 * press - 0.08 * fg3r + randn(rng) * 0.015, 0.34, 0.68)
            sq3 = clamp(0.41 - 0.12 * press + randn(rng) * 0.015, 0.28, 0.45)
            fg_above = clamp(0.003 * tg - 0.02 * (press - 0.72) + randn(rng) * 0.012, -0.08, 0.10)
            fg_pct = clamp(sq + fg_above, 0.30, 0.72)
            fg3_above = clamp(0.0035 * max(tg, 0.0) + randn(rng) * 0.015, -0.08, 0.12)
            fg3_pct = fg3a > 0 ? clamp(sq3 + fg3_above, 0.15, 0.50) : 0.0
            fg3m = round(Int, fg3a * fg3_pct)
            fgm = clamp(round(Int, fga * fg_pct), fg3m, fga)
            fg2m = fgm - fg3m

            if !is_po || tabb in ("GSW", "MIN", "OKC", "LAL")
                push!(
                    sq_rows,
                    (
                        season = yr,
                        season_type = st,
                        player_id = pid,
                        player_name = pname,
                        position = pos,
                        team_id = tid,
                        team_abbreviation = tabb,
                        fg2m = fg2m,
                        fg2a = fg2a,
                        fg3m = fg3m,
                        fg3a = fg3a,
                        fgm = fgm,
                        fga = fga,
                        fg_pct = fg_pct,
                        avg_shot_quality = sq,
                        fg_pct_above_expected = fg_above,
                        fg3_pct = fg3_pct,
                        avg_shot_quality_3pt = sq3,
                        fg3_pct_above_expected = fg3_above,
                        avg_shot_quality_2pt = clamp(sq + 0.06, 0.40, 0.72),
                        avg_defensive_hand_height = 90.0 + 3.0 * randn(rng),
                        avg_defender_ball_distance = dist,
                        avg_shooter_speed = 4.5 + 0.15 * max(offP, 0.0) + randn(rng) * 0.5,
                        avg_rotation_degrees = 12.0,
                        avg_defender_pressure_score = press,
                    ),
                )
            end

            fta = round(Int, 0.25 * fga * (1.0 + 0.02 * max(onP, 0.0)))
            ftm = round(Int, 0.80 * fta)
            ast = past * (mins / 36.0) * 0.54
            tov = (1.1 + 0.20 * past) * (mins / 36.0)
            pts = 2.0 * fg2m + 3.0 * fg3m + ftm
            push!(
                pb_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    player_name = pname,
                    team_id = tid,
                    team_abbreviation = tabb,
                    age = 27,
                    gp = gp,
                    w = round(Int, 0.55 * gp),
                    l = gp - round(Int, 0.55 * gp),
                    min = mins,
                    fgm = Float64(fgm),
                    fga = Float64(fga),
                    fg3m = Float64(fg3m),
                    fg3a = Float64(fg3a),
                    ftm = Float64(ftm),
                    fta = Float64(fta),
                    oreb = mins * 0.04,
                    dreb = mins * 0.14,
                    reb = mins * 0.18,
                    ast = ast,
                    tov = tov,
                    pts = Float64(pts),
                    plus_minus = 2.0 * tg,
                ),
            )
            push!(
                pa_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    min = mins,
                    off_rating = 112.0 + 0.45 * tg,
                    def_rating = 112.0 - 0.10 * tg,
                    net_rating = 0.55 * tg,
                    ast_pct = clamp(past * 0.022, 0.05, 0.45),
                    tm_tov_pct = 0.12,
                    efg_pct = clamp((fgm + 0.5 * fg3m) / max(fga, 1), 0.40, 0.70),
                    ts_pct = clamp(pts / max(2.0 * (fga + 0.44 * fta), 1.0), 0.45, 0.72),
                    usg_pct = usg,
                    pie = clamp(0.08 + 0.004 * tg, 0.04, 0.22),
                    poss = mins * 2.05,
                ),
            )
            cs3a = 0.58 * fg3a
            pu3a = 0.42 * fg3a
            push!(
                cs_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    cs_fgm = 0.40 * cs3a,
                    cs_fga = cs3a * 1.05,
                    cs_fg3m = 0.38 * cs3a,
                    cs_fg3a = cs3a,
                    cs_efg_pct = clamp(0.50 + 0.005 * max(offP, 0.0), 0.35, 0.70),
                ),
            )
            push!(
                pu_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    pu_fgm = 0.38 * pu3a * 1.5,
                    pu_fga = pu3a * 1.6,
                    pu_fg3m = 0.36 * pu3a,
                    pu_fg3a = pu3a,
                    pu_efg_pct = clamp(0.46 + 0.005 * max(onP, 0.0), 0.32, 0.65),
                ),
            )
            push!(
                pass_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    passes_made = mins * (0.9 + 0.08 * past),
                    passes_received = mins * (0.8 + 0.05 * max(tg, 0.0)),
                    secondary_ast = 0.18 * ast,
                    potential_ast = past * (mins / 36.0),
                    ast_pts_created = 2.5 * ast,
                ),
            )
            push!(
                drv_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    drives = mins * (0.15 + 0.025 * max(onP, 0.0)),
                    drive_fga = mins * (0.06 + 0.01 * max(onP, 0.0)),
                    drive_pts = mins * (0.08 + 0.012 * max(onP, 0.0)),
                    drive_passes = mins * (0.05 + 0.008 * past),
                    drive_ast = 0.35 * ast,
                    drive_tov = 0.25 * tov,
                ),
            )
            push!(
                spd_rows,
                (
                    season = yr,
                    season_type = st,
                    player_id = pid,
                    dist_miles_off = mins * 0.038 * (1.0 + 0.008 * max(offP, 0.0)),
                    dist_miles_def = mins * 0.034,
                    avg_speed_off = 4.4 + 0.03 * max(offP, 0.0),
                    avg_speed_def = 3.9,
                ),
            )
        end
    end

    # Synthetic 5-man and 2-man lineups across the 6 teams + shuffled bench variations
    lin_adv_rows = NamedTuple[]
    lin_ff_rows = NamedTuple[]
    g_map = Dict(sp[1] => sp[7] for sp in all_specs)
    p_map = Dict(sp[1] => sp[12] for sp in all_specs)
    name_map = Dict(sp[1] => sp[2] for sp in all_specs)

    for yr in (2026, 2027)
        for (tid, tabb) in teams
            core = [sp[1] for sp in specs if sp[4] == tid]
            extras = [sp[1] for sp in extra_specs if sp[4] == tid]
            pool = vcat(core, extras)
            # Generate 15 distinct 5-man lineups per team + 4 2-man duos
            combos5 = Vector{Vector{String}}()
            push!(combos5, core)
            for k in 1:14
                # Swap 1 or 2 players
                cand = copy(core)
                if !isempty(extras)
                    cand[mod1(k, 5)] = extras[mod1(k, length(extras))]
                    if k > 5 && length(extras) >= 2
                        cand[mod1(k + 2, 5)] = extras[mod1(k + 1, length(extras))]
                    end
                end
                push!(combos5, unique(cand))
            end
            for (idx, cids) in enumerate(combos5)
                length(cids) == 5 || continue
                gid = "-" * join(cids, "-") * "-"
                gname = join([name_map[id] for id in cids], " - ")
                gs = [g_map[id] for id in cids]
                ps = [p_map[id] for id in cids]
                max_g = maximum(gs)
                min_g = minimum(gs)
                neg_past = any(x -> x < -2.0, gs) ? maximum(ps[i] for i in 1:5 if gs[i] < -2.0) : 0.0
                ortg = 111.0 + 0.35 * max_g + 0.25 * min_g + 0.032 * max_g * neg_past + randn(rng) * 1.8
                poss = idx == 1 ? 450.0 : 80.0 + 140.0 * rand(rng)
                push!(
                    lin_adv_rows,
                    (
                        season = yr,
                        season_type = "regular",
                        group_quantity = 5,
                        group_id = gid,
                        group_name = gname,
                        team_id = tid,
                        team_abbreviation = tabb,
                        gp = 25,
                        w = 14,
                        l = 11,
                        min = poss * 0.48,
                        poss = poss,
                        off_rating = ortg,
                        def_rating = 112.0,
                        net_rating = ortg - 112.0,
                        ast_pct = clamp(0.58 + 0.012 * neg_past, 0.45, 0.78),
                        tm_tov_pct = 0.135,
                        efg_pct = clamp(0.52 + 0.002 * (ortg - 111.0), 0.44, 0.65),
                        ts_pct = clamp(0.56 + 0.002 * (ortg - 111.0), 0.48, 0.68),
                        oreb_pct = 0.26,
                    ),
                )
                push!(
                    lin_ff_rows,
                    (
                        season = yr,
                        season_type = "regular",
                        group_quantity = 5,
                        group_id = gid,
                        team_id = tid,
                        fta_rate = 0.24,
                        opp_efg_pct = 0.53,
                        opp_fta_rate = 0.24,
                        opp_tov_pct = 0.13,
                        opp_oreb_pct = 0.25,
                    ),
                )
            end
            # 2-man duos
            for i in 1:min(4, length(core) - 1)
                for j in (i + 1):min(5, length(core))
                    cids = [core[i], core[j]]
                    gid = "-" * join(cids, "-") * "-"
                    gname = join([name_map[id] for id in cids], " - ")
                    gs = [g_map[id] for id in cids]
                    ps = [p_map[id] for id in cids]
                    max_g = maximum(gs)
                    min_g = minimum(gs)
                    neg_past = any(x -> x < -2.0, gs) ? maximum(ps[k] for k in 1:2 if gs[k] < -2.0) : 0.0
                    ortg = 111.5 + 0.35 * max_g + 0.15 * min_g + 0.03 * max_g * neg_past + randn(rng) * 1.5
                    push!(
                        lin_adv_rows,
                        (
                            season = yr,
                            season_type = "regular",
                            group_quantity = 2,
                            group_id = gid,
                            group_name = gname,
                            team_id = tid,
                            team_abbreviation = tabb,
                            gp = 45,
                            w = 25,
                            l = 20,
                            min = 600.0,
                            poss = 1200.0,
                            off_rating = ortg,
                            def_rating = 112.0,
                            net_rating = ortg - 112.0,
                            ast_pct = 0.62,
                            tm_tov_pct = 0.13,
                            efg_pct = 0.54,
                            ts_pct = 0.58,
                            oreb_pct = 0.26,
                        ),
                    )
                    push!(
                        lin_ff_rows,
                        (
                            season = yr,
                            season_type = "regular",
                            group_quantity = 2,
                            group_id = gid,
                            team_id = tid,
                            fta_rate = 0.24,
                            opp_efg_pct = 0.53,
                            opp_fta_rate = 0.24,
                            opp_tov_pct = 0.13,
                            opp_oreb_pct = 0.25,
                        ),
                    )
                end
            end
        end
    end

    # Synthetic game logs & matchups for stars (40 games per star across 2026 & 2027)
    pgl_rows = NamedTuple[]
    tgl_rows = NamedTuple[]
    gm_rows = NamedTuple[]
    star_ids = ["201939", "1630162", "1628983", "1629029", "201142", "202691"]
    star_lookup = Dict(sp[1] => sp for sp in specs)

    gid_counter = 22500001
    for sid in star_ids
        sp = star_lookup[sid]
        tid, tabb = sp[4], sp[5]
        for g in 1:40
            yr = g <= 28 ? 2026 : 2027
            gid = string(gid_counter)
            gid_counter += 1
            doubled = mod(g, 2) == 0
            star_fga = doubled ? (14.0 + 4.0 * rand(rng)) : (22.0 + 6.0 * rand(rng))
            star_ast = doubled ? (7.5 + 3.5 * rand(rng)) : (3.5 + 2.5 * rand(rng))
            star_fg3a = round(star_fga * sp[11])
            star_fgm = round(star_fga * (doubled ? 0.45 : 0.49))
            star_fg3m = round(star_fg3a * (doubled ? 0.37 : 0.41))
            star_fta = round(0.24 * star_fga)
            star_ftm = round(0.86 * star_fta)
            star_pts = 2.0 * (star_fgm - star_fg3m) + 3.0 * star_fg3m + star_ftm
            team_fga = 88.0
            team_fta = 22.0
            team_oreb = 10.0
            team_tov = doubled ? 14.5 : 12.5
            team_pts = round(109.0 + (doubled ? 4.5 : 0.0) + 0.4 * (star_pts - 26.0) + randn(rng) * 6.0)
            opp_pts = round(111.0 + randn(rng) * 6.0)
            wl = team_pts >= opp_pts ? "W" : "L"
            push!(
                pgl_rows,
                (
                    season = yr,
                    season_type = "regular",
                    game_id = gid,
                    game_date = yr == 2026 ? "2026-01-15" : "2026-11-15",
                    team_id = tid,
                    team_abbreviation = tabb,
                    player_id = sid,
                    player_name = sp[2],
                    matchup = "$(tabb) vs. OPP",
                    wl = wl,
                    min = 34.0,
                    fgm = star_fgm,
                    fga = star_fga,
                    fg3m = star_fg3m,
                    fg3a = star_fg3a,
                    ftm = star_ftm,
                    fta = star_fta,
                    ast = star_ast,
                    tov = doubled ? 3.5 : 2.3,
                    pts = star_pts,
                    plus_minus = team_pts - opp_pts,
                ),
            )
            push!(
                tgl_rows,
                (
                    season = yr,
                    season_type = "regular",
                    game_id = gid,
                    game_date = yr == 2026 ? "2026-01-15" : "2026-11-15",
                    team_id = tid,
                    team_abbreviation = tabb,
                    matchup = "$(tabb) vs. OPP",
                    wl = wl,
                    min = 240.0,
                    fgm = round(team_fga * 0.47),
                    fga = team_fga,
                    fg3m = 14.0,
                    fg3a = 38.0,
                    ftm = 18.0,
                    fta = team_fta,
                    oreb = team_oreb,
                    dreb = 33.0,
                    ast = 24.0 + (doubled ? 4.0 : 0.0),
                    tov = team_tov,
                    pts = team_pts,
                    plus_minus = team_pts - opp_pts,
                ),
            )
            push!(
                gm_rows,
                (
                    season = yr,
                    season_type = "regular",
                    game_id = gid,
                    off_team_id = tid,
                    def_team_id = "1610612799",
                    off_person_id = sid,
                    def_person_id = "888001",
                    partial_possessions = 68.0,
                    switches_on = doubled ? 22.0 : 9.0,
                    player_points = star_pts,
                    team_points = team_pts * 0.72,
                    matchup_assists = star_ast,
                    matchup_potential_assists = star_ast * 1.75,
                    matchup_turnovers = doubled ? 3.2 : 2.0,
                    matchup_fgm = star_fgm,
                    matchup_fga = star_fga,
                    matchup_fg3m = star_fg3m,
                    matchup_fg3a = star_fg3a,
                    help_fga = doubled ? 6.0 : 2.0,
                    help_fgm = doubled ? 2.8 : 0.9,
                ),
            )
        end
    end

    return (
        gravity = DataFrame(grav_rows),
        shot_quality = DataFrame(sq_rows),
        player_base = DataFrame(pb_rows),
        player_adv = DataFrame(pa_rows),
        tracking_cs = DataFrame(cs_rows),
        tracking_pu = DataFrame(pu_rows),
        tracking_pass = DataFrame(pass_rows),
        tracking_drives = DataFrame(drv_rows),
        tracking_speed = DataFrame(spd_rows),
        lineups_adv = DataFrame(lin_adv_rows),
        lineups_ff = DataFrame(lin_ff_rows),
        player_game_logs = DataFrame(pgl_rows),
        team_game_logs = DataFrame(tgl_rows),
        game_matchups = DataFrame(gm_rows),
    )
end
