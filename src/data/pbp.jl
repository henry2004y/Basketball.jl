# Topic-agnostic NBA play-by-play shot ingestion, validation, Parquet I/O, and simulation

const PBP_BASE_URL =
    "https://github.com/sportsdataverse/sportsdataverse-data/releases/download/espn_nba_pbp/"

const REQUIRED_PBP_SHOT_COLS = (
    :game_id,
    :game_date,
    :season,
    :season_type,
    :play_order,
    :period,
    :sec_remaining_qtr,
    :sec_remaining_game,
    :team_id,
    :team_abbrev,
    :opp_team_abbrev,
    :is_home,
    :player_id,
    :player_name,
    :points_attempted,
    :made,
    :shot_type,
    :shot_category,
    :ft_slot,
    :is_blocked,
    :is_assisted,
    :coord_x,
    :coord_y,
    :shot_dist,
    :shot_zone,
    :score_margin,
)

function _parse_shot_dist_text(txt::AbstractString)::Float64
    m = match(r"(\d+)-foot", lowercase(txt))
    isnothing(m) && return NaN
    val = tryparse(Float64, m.captures[1])
    return isnothing(val) ? NaN : val
end

function _classify_shot_category(pa::Int, type_text::AbstractString)::String
    pa == 1 && return "Free Throw"
    s = lowercase(strip(type_text))
    if occursin("dunk", s) || occursin("layup", s) || occursin("tip", s) || occursin("alley oop", s)
        return "Rim/Layup/Dunk"
    elseif occursin("hook", s) || occursin("floating", s) || occursin("driving", s) || occursin("turnaround", s)
        return "Paint/Floater/Hook"
    elseif occursin("pullup", s) || occursin("step back", s) || occursin("fadeaway", s)
        return "Pullup/Stepback"
    elseif occursin("jump", s)
        return "Jump Shot"
    else
        return "Other FG"
    end
end

function _classify_ft_slot(pa::Int, type_text::AbstractString)::String
    pa == 1 || return "none"
    s = lowercase(strip(type_text))
    if occursin("1 of 2", s)
        return "1_of_2"
    elseif occursin("2 of 2", s)
        return "2_of_2"
    elseif occursin("1 of 3", s)
        return "1_of_3"
    elseif occursin("2 of 3", s)
        return "2_of_3"
    elseif occursin("3 of 3", s)
        return "3_of_3"
    elseif occursin("1 of 1", s)
        return "1_of_1"
    else
        return "tech_flagrant"
    end
end

function _classify_shot_zone(pa::Int, cx::Float64, cy::Float64, dist::Float64)::String
    pa == 1 && return "Free Throw"
    dist > 35.0 && return "Backcourt/Heave"
    if pa == 3
        if !isnan(cx) && !isnan(cy) && abs(cx) >= 21.0 && cy <= 14.0
            return "Corner 3"
        else
            return "Above-the-Break 3"
        end
    end
    dist < 4.0 && return "Restricted Area"
    dist < 12.0 && return "In The Paint"
    return "Mid-Range"
end

function _tighten_pbp_shots!(df::DataFrame)::DataFrame
    str_cols = (
        :game_id,
        :game_date,
        :team_id,
        :team_abbrev,
        :opp_team_abbrev,
        :player_id,
        :player_name,
        :shot_type,
        :shot_category,
        :ft_slot,
        :shot_zone,
    )
    int_cols = (
        :season,
        :season_type,
        :play_order,
        :period,
        :points_attempted,
        :score_margin,
    )
    float_cols = (
        :sec_remaining_qtr,
        :sec_remaining_game,
        :coord_x,
        :coord_y,
        :shot_dist,
    )
    bool_cols = (:is_home, :made, :is_blocked, :is_assisted)

    for c in str_cols
        hasproperty(df, c) && (df[!, c] = String.(coalesce.(df[!, c], "")))
    end
    for c in int_cols
        hasproperty(df, c) && (df[!, c] = Int[_safe_int(v, 0) for v in df[!, c]])
    end
    for c in float_cols
        if hasproperty(df, c)
            vals = Vector{Float64}(undef, nrow(df))
            for i in 1:nrow(df)
                v = df[i, c]
                vals[i] = ismissing(v) ? NaN : Float64(v)
            end
            df[!, c] = vals
        end
    end
    for c in bool_cols
        hasproperty(df, c) && (df[!, c] = Bool.(coalesce.(df[!, c], false)))
    end
    return df
end

"""
    validate_pbp_shots(df::AbstractDataFrame) -> Bool

Validate that `df` conforms to the canonical play-by-play shot schema:
all required columns present, unique `(game_id, play_order)` keys, valid
`points_attempted in (1, 2, 3)`, and non-negative `shot_dist`.
"""
function validate_pbp_shots(df::AbstractDataFrame)::Bool
    miss = [c for c in REQUIRED_PBP_SHOT_COLS if !hasproperty(df, c)]
    isempty(miss) || throw(ArgumentError("PBP shots missing required columns: $(join(miss, ", "))"))

    nrow(df) == 0 && return true

    seen = Set{Tuple{String, Int}}()
    sizehint!(seen, nrow(df))
    for i in 1:nrow(df)
        k = (String(df.game_id[i]), Int(df.play_order[i]))
        (k in seen) && throw(ArgumentError("Duplicate (game_id, play_order) key: $k"))
        push!(seen, k)

        pa = df.points_attempted[i]
        (pa in (1, 2, 3)) || throw(ArgumentError("Invalid points_attempted=$pa at row $i"))

        d = df.shot_dist[i]
        (isnan(d) || d < 0.0) && throw(ArgumentError("Invalid shot_dist=$d at row $i"))
    end
    return true
end

"""
    save_pbp_shots(path::AbstractString, df::AbstractDataFrame) -> String

Validate and save a canonical play-by-play shot `DataFrame` to Parquet at `path`.
"""
function save_pbp_shots(path::AbstractString, df::AbstractDataFrame)::String
    validate_pbp_shots(df)
    dir = dirname(abspath(path))
    isdir(dir) || mkpath(dir)
    Parquet2.writefile(path, _materialize_for_parquet(df))
    return String(path)
end

"""
    load_pbp_shots(path::AbstractString) -> DataFrame

Load a canonical play-by-play shot Parquet file via memory-buffered `Parquet2.Dataset(read(path))`
(safe against Windows mmap locks) and enforce concrete column types.
"""
function load_pbp_shots(path::AbstractString)::DataFrame
    isfile(path) || throw(ArgumentError("PBP shots Parquet file does not exist: $path"))
    ds = Parquet2.Dataset(read(path))
    df = DataFrame(ds; copycols = true)
    close(ds)
    _tighten_pbp_shots!(df)
    validate_pbp_shots(df)
    return df
end

function _process_raw_pbp_shots(raw::DataFrame; season::Int, season_type::Int)::DataFrame
    sub = filter(raw) do r
        coalesce(r.season_type, -1) == season_type
    end
    nrow(sub) == 0 && throw(ArgumentError("No PBP rows found for season=$season, season_type=$season_type"))

    # Exclude All-Star / non-NBA exhibition games: keep teams appearing in >= 40 distinct games
    # (or all games if the provided dataset is smaller, e.g. a small test excerpt)
    total_games = length(unique(sub.game_id))
    if total_games >= 100
        team_games = Dict{String, Set{String}}()
        for i in 1:nrow(sub)
            gid = _norm_id_str(sub.game_id[i])
            hid = _norm_id_str(sub.home_team_id[i])
            aid = _norm_id_str(sub.away_team_id[i])
            !isempty(hid) && push!(get!(Set{String}, team_games, hid), gid)
            !isempty(aid) && push!(get!(Set{String}, team_games, aid), gid)
        end
        valid_teams = Set(k for (k, gset) in team_games if length(gset) >= 40)
        filter!(sub) do r
            hid = _norm_id_str(r.home_team_id)
            aid = _norm_id_str(r.away_team_id)
            (hid in valid_teams) && (aid in valid_teams)
        end
    end

    # Keep valid shooting plays with known shooter & 1/2/3 points attempted
    filter!(sub) do r
        coalesce(r.shooting_play, false) &&
            !ismissing(r.athlete_id_1) &&
            !ismissing(r.points_attempted) &&
            (r.points_attempted in (1, 2, 3))
    end

    # Sort chronologically within each game
    sub._gid_sort = [_norm_id_str(v) for v in sub.game_id]
    sub._gpn_sort = Int[_safe_int(v, 0) for v in sub.game_play_number]
    sub._seq_sort = Int[_safe_int(v, 0) for v in sub.sequence_number]
    sort!(sub, [:_gid_sort, :_gpn_sort, :_seq_sort])

    n = nrow(sub)
    game_id_v = Vector{String}(undef, n)
    game_date_v = Vector{String}(undef, n)
    season_v = fill(season, n)
    season_type_v = fill(season_type, n)
    play_order_v = Vector{Int}(undef, n)
    period_v = Vector{Int}(undef, n)
    sec_qtr_v = Vector{Float64}(undef, n)
    sec_game_v = Vector{Float64}(undef, n)
    team_id_v = Vector{String}(undef, n)
    team_abbrev_v = Vector{String}(undef, n)
    opp_abbrev_v = Vector{String}(undef, n)
    is_home_v = Vector{Bool}(undef, n)
    player_id_v = Vector{String}(undef, n)
    player_name_v = Vector{String}(undef, n)
    pa_v = Vector{Int}(undef, n)
    made_v = Vector{Bool}(undef, n)
    shot_type_v = Vector{String}(undef, n)
    shot_cat_v = Vector{String}(undef, n)
    ft_slot_v = Vector{String}(undef, n)
    is_blk_v = Vector{Bool}(undef, n)
    is_ast_v = Vector{Bool}(undef, n)
    cx_v = Vector{Float64}(undef, n)
    cy_v = Vector{Float64}(undef, n)
    dist_v = Vector{Float64}(undef, n)
    zone_v = Vector{String}(undef, n)
    margin_v = Vector{Int}(undef, n)

    prev_gid = ""
    order_counter = 0

    for i in 1:n
        gid = sub._gid_sort[i]
        if gid != prev_gid
            prev_gid = gid
            order_counter = 1
        else
            order_counter += 1
        end

        game_id_v[i] = gid
        game_date_v[i] = ismissing(sub.game_date[i]) ? "" : string(sub.game_date[i])
        play_order_v[i] = order_counter
        period_v[i] = max(1, _safe_int(sub.period_number[i], 1))
        sec_qtr_v[i] = clamp(_safe_float(sub.start_quarter_seconds_remaining[i], 0.0), 0.0, 720.0)
        sec_game_v[i] = _safe_float(sub.start_game_seconds_remaining[i], 0.0)

        tid = _norm_id_str(sub.team_id[i])
        hid = _norm_id_str(sub.home_team_id[i])
        h_ab = String(coalesce(sub.home_team_abbrev[i], ""))
        a_ab = String(coalesce(sub.away_team_abbrev[i], ""))
        is_h = (tid == hid)
        team_id_v[i] = tid
        is_home_v[i] = is_h
        team_abbrev_v[i] = is_h ? h_ab : a_ab
        opp_abbrev_v[i] = is_h ? a_ab : h_ab

        player_id_v[i] = _norm_id_str(sub.athlete_id_1[i])
        player_name_v[i] = strip(String(coalesce(sub.athlete_name_1[i], "")))

        pa = _safe_int(sub.points_attempted[i], 2)
        mk = Bool(coalesce(sub.scoring_play[i], false))
        pa_v[i] = pa
        made_v[i] = mk

        ttxt = strip(String(coalesce(sub.type_text[i], "")))
        full_txt = String(coalesce(sub.text[i], ""))
        low_txt = lowercase(full_txt)
        shot_type_v[i] = ttxt
        shot_cat_v[i] = _classify_shot_category(pa, ttxt)
        ft_slot_v[i] = _classify_ft_slot(pa, ttxt)
        is_blk_v[i] = (pa > 1) && occursin("blocks", low_txt)
        is_ast_v[i] = (pa > 1) && mk && occursin("assists", low_txt)

        if pa == 1
            cx_v[i] = 0.0
            cy_v[i] = 15.0
            dist_v[i] = 15.0
        else
            rx = ismissing(sub.coordinate_x_raw[i]) ? NaN : Float64(sub.coordinate_x_raw[i])
            ry = ismissing(sub.coordinate_y_raw[i]) ? NaN : Float64(sub.coordinate_y_raw[i])
            if !isnan(rx) && !isnan(ry) && (0.0 <= rx <= 50.0) && (-5.0 <= ry <= 94.0)
                cx = rx - 25.0
                cy = ry - 1.0
                d = clamp(hypot(cx, cy), 0.0, 90.0)
            else
                cx = NaN
                cy = NaN
                parsed_d = _parse_shot_dist_text(full_txt)
                d = isnan(parsed_d) ? (pa == 3 ? 24.5 : 8.0) : clamp(parsed_d, 0.0, 90.0)
            end
            cx_v[i] = cx
            cy_v[i] = cy
            dist_v[i] = d
        end
        zone_v[i] = _classify_shot_zone(pa, cx_v[i], cy_v[i], dist_v[i])

        hs = _safe_int(sub.home_score[i], 0)
        as = _safe_int(sub.away_score[i], 0)
        raw_margin = is_h ? (hs - as) : (as - hs)
        margin_v[i] = mk ? (raw_margin - pa) : raw_margin
    end

    out = DataFrame(
        game_id = game_id_v,
        game_date = game_date_v,
        season = season_v,
        season_type = season_type_v,
        play_order = play_order_v,
        period = period_v,
        sec_remaining_qtr = sec_qtr_v,
        sec_remaining_game = sec_game_v,
        team_id = team_id_v,
        team_abbrev = team_abbrev_v,
        opp_team_abbrev = opp_abbrev_v,
        is_home = is_home_v,
        player_id = player_id_v,
        player_name = player_name_v,
        points_attempted = pa_v,
        made = made_v,
        shot_type = shot_type_v,
        shot_category = shot_cat_v,
        ft_slot = ft_slot_v,
        is_blocked = is_blk_v,
        is_assisted = is_ast_v,
        coord_x = cx_v,
        coord_y = cy_v,
        shot_dist = dist_v,
        shot_zone = zone_v,
        score_margin = margin_v,
    )
    validate_pbp_shots(out)
    return out
end

"""
    fetch_nba_pbp_shots(; season=2025, season_type=2, cache_dir=default_cache_dir(),
                        force=false, parquet_path=nothing) -> DataFrame

Fetch, clean, and locally cache SportsDataverse ESPN NBA play-by-play shot records
(`play_by_play_<season>.parquet`) for a single NBA season (default `season = 2025`,
the 2024–25 season, `season_type = 2` Regular Season). Excludes All-Star exhibition games,
computes pre-shot score margin, court coordinates, shot distance, shot zone, and FT slot.
"""
function fetch_nba_pbp_shots(;
    season::Int = 2025,
    season_type::Int = 2,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    parquet_path::Union{Nothing, AbstractString} = nothing,
)::DataFrame
    if !isnothing(parquet_path)
        isfile(parquet_path) || throw(ArgumentError("Provided PBP Parquet path does not exist: $parquet_path"))
        raw = _read_parquet_mem(parquet_path)
        if all(c -> hasproperty(raw, c), REQUIRED_PBP_SHOT_COLS)
            _tighten_pbp_shots!(raw)
            validate_pbp_shots(raw)
            return raw
        end
        return _process_raw_pbp_shots(raw; season = season, season_type = season_type)
    end

    mkpath(cache_dir)
    cleaned_path = joinpath(cache_dir, "nba_pbp_shots_$(season)_st$(season_type).parquet")
    if isfile(cleaned_path) && !force
        return load_pbp_shots(cleaned_path)
    end

    raw_dir = joinpath(cache_dir, "pbp_raw")
    mkpath(raw_dir)
    raw_file = joinpath(raw_dir, "play_by_play_$(season).parquet")
    _download_if_missing(PBP_BASE_URL * "play_by_play_$(season).parquet", raw_file; force = force)

    @info "Processing NBA play-by-play shots from $(basename(raw_file))..."
    raw = _read_parquet_mem(raw_file)
    cleaned = _process_raw_pbp_shots(raw; season = season, season_type = season_type)
    save_pbp_shots(cleaned_path, cleaned)
    return cleaned
end

"""
    simulate_hothand_season(; n_players=36, n_games_per_player=25, shots_per_game=14,
                            ft_trips_per_game=2, hot_effect_logit=0.0, ft_hot_logit=0.0,
                            heat_check_logit=-0.15, game_sd_logit=0.0,
                            ar1_phi=0.0, ar1_sigma=0.0, rng=MersenneTwister(42)) -> DataFrame

Generate a realistic synthetic single-season NBA shot-by-shot dataset conforming to
`REQUIRED_PBP_SHOT_COLS` with known ground-truth parameters for statistical validation
and offline tests. Includes `"Stephen Curry"` (`player_id="3975"`) and
`"Giannis Antetokounmpo"` (`player_id="3032977"`).
"""
function simulate_hothand_season(;
    n_players::Int = 36,
    n_games_per_player::Int = 25,
    shots_per_game::Int = 14,
    ft_trips_per_game::Int = 2,
    season::Int = 2025,
    hot_effect_logit::Float64 = 0.0,
    ft_hot_logit::Float64 = 0.0,
    heat_check_logit::Float64 = -0.15,
    game_sd_logit::Float64 = 0.0,
    ar1_phi::Float64 = 0.0,
    ar1_sigma::Float64 = 0.0,
    rng::AbstractRNG = MersenneTwister(42),
)::DataFrame
    rows = NamedTuple[]
    # Deterministic team abbreviations for pairing
    teams = ["GSW", "MIL", "BOS", "DEN", "OKC", "CLE", "NYK", "LAL", "MIN", "DAL"]

    for p in 1:n_players
        pid = p == 1 ? "3975" : (p == 2 ? "3032977" : "sim_p_" * lpad(p, 3, '0'))
        pname = p == 1 ? "Stephen Curry" : (p == 2 ? "Giannis Antetokounmpo" : "Sim Player " * lpad(p, 3, '0'))
        team_ab = p == 1 ? "GSW" : (p == 2 ? "MIL" : teams[mod1(p, length(teams))])
        tid = string(100 + mod1(p, length(teams)))

        # Player archetypes: Curry = high 3PT & elite FT; Giannis = heavy rim & low FT
        p_3par = p == 1 ? 0.62 : (p == 2 ? 0.06 : clamp(0.38 + 0.12 * randn(rng), 0.08, 0.72))
        skill_fg_logit = p == 1 ? 0.28 : (p == 2 ? 0.45 : 0.22 * randn(rng))
        ft_base_logit = p == 1 ? 2.45 : (p == 2 ? 0.55 : clamp(1.25 + 0.45 * randn(rng), 0.3, 2.2))

        for g in 1:n_games_per_player
            # Unique game_id per player-game simulation to avoid cross-player collisions in unit tests
            gid = "sim_$(season)_p$(lpad(p, 3, '0'))_g$(lpad(g, 3, '0'))"
            opp_ab = teams[mod1(p + g, length(teams))]
            is_h = iseven(g)
            gdate = string(Date(season - 1, 10, 22) + Day(2 * g))
            u_game = game_sd_logit > 0.0 ? game_sd_logit * randn(rng) : 0.0
            z_ar = ar1_sigma > 0.0 ? ar1_sigma * randn(rng) : 0.0

            n_fg = max(4, shots_per_game + rand(rng, -3:3))
            n_ft_trips = max(1, (p == 2 ? ft_trips_per_game + 2 : ft_trips_per_game) + rand(rng, -1:1))
            total_events = n_fg + 2 * n_ft_trips
            ft_positions = Set(randperm(rng, total_events)[1:n_ft_trips])

            play_order = 0
            prev_fg_made = -1
            prev_ft_made = -1
            margin = rand(rng, -8:8)

            for ev in 1:total_events
                period = clamp(ceil(Int, 4 * ev / total_events), 1, 4)
                frac_rem = 1.0 - (ev - 1) / total_events
                sec_game = round(2880.0 * frac_rem; digits = 1)
                sec_qtr = clamp(mod(sec_game, 720.0), 5.0, 715.0)

                if ev in ft_positions
                    # Two-shot FT trip
                    trip_prev = -1
                    for slot_i in 1:2
                        play_order += 1
                        ft_slot = slot_i == 1 ? "1_of_2" : "2_of_2"
                        # Known empirical ~+3.5pp calibration jump on shot 2 of 2
                        slot_boost = slot_i == 2 ? 0.18 : 0.0
                        seq_boost = prev_ft_made == 1 ? ft_hot_logit : (prev_ft_made == 0 ? -0.5 * ft_hot_logit : 0.0)
                        eta_ft = ft_base_logit + slot_boost + seq_boost + u_game
                        mk_ft = rand(rng) < logistic(eta_ft)
                        push!(
                            rows,
                            (
                                game_id = gid,
                                game_date = gdate,
                                season = season,
                                season_type = 2,
                                play_order = play_order,
                                period = period,
                                sec_remaining_qtr = sec_qtr,
                                sec_remaining_game = sec_game,
                                team_id = tid,
                                team_abbrev = team_ab,
                                opp_team_abbrev = opp_ab,
                                is_home = is_h,
                                player_id = pid,
                                player_name = pname,
                                points_attempted = 1,
                                made = mk_ft,
                                shot_type = slot_i == 1 ? "Free Throw - 1 of 2" : "Free Throw - 2 of 2",
                                shot_category = "Free Throw",
                                ft_slot = ft_slot,
                                is_blocked = false,
                                is_assisted = false,
                                coord_x = 0.0,
                                coord_y = 15.0,
                                shot_dist = 15.0,
                                shot_zone = "Free Throw",
                                score_margin = margin,
                            ),
                        )
                        if mk_ft
                            margin += 1
                        end
                        prev_ft_made = mk_ft ? 1 : 0
                        trip_prev = prev_ft_made
                    end
                else
                    play_order += 1
                    if ar1_sigma > 0.0
                        z_ar = ar1_phi * z_ar + ar1_sigma * randn(rng)
                    end

                    # Observable Heat Check: after a make, shooter takes more 3s, deeper shots, and pullups
                    hc_active = (prev_fg_made == 1) && (heat_check_logit < 0.0)
                    hc_scale = hc_active ? clamp(abs(heat_check_logit) / 0.15, 0.5, 2.0) : 0.0
                    is_3 = rand(rng) < clamp(p_3par + 0.08 * hc_scale, 0.02, 0.90)
                    pa = is_3 ? 3 : 2
                    if is_3
                        dist = clamp(24.5 + 1.5 * hc_scale + 1.8 * randn(rng), 22.0, 33.0)
                        is_corner = rand(rng) < (hc_active ? 0.15 : 0.25)
                        if is_corner
                            cx = (rand(rng) < 0.5 ? -1.0 : 1.0) * 22.5
                            cy = clamp(3.0 + 4.0 * rand(rng), 0.0, 12.0)
                        else
                            ang = (rand(rng) - 0.5) * 1.8
                            cx = dist * sin(ang)
                            cy = dist * cos(ang)
                        end
                        cat = rand(rng) < clamp((p == 1 ? 0.55 : 0.30) + 0.18 * hc_scale, 0.0, 0.90) ? "Pullup/Stepback" : "Jump Shot"
                        zone = _classify_shot_zone(3, cx, cy, dist)
                        base_eta = -0.55 + skill_fg_logit + (is_corner ? 0.16 : 0.0) - 0.06 * (dist - 24.0) - (cat == "Pullup/Stepback" ? 0.24 : 0.0)
                    else
                        is_rim = rand(rng) < clamp((p == 2 ? 0.78 : 0.52) - 0.08 * hc_scale, 0.15, 0.90)
                        if is_rim
                            dist = clamp(1.8 + 1.5 * rand(rng), 0.5, 4.5)
                            cx = (rand(rng) - 0.5) * 2.5
                            cy = sqrt(max(0.1, dist^2 - cx^2))
                            cat = "Rim/Layup/Dunk"
                            base_eta = 0.62 + skill_fg_logit - 0.08 * dist
                        else
                            dist = clamp(9.5 + 1.5 * hc_scale + 4.5 * rand(rng), 4.5, 20.0)
                            ang = (rand(rng) - 0.5) * 2.0
                            cx = dist * sin(ang)
                            cy = dist * cos(ang)
                            cat = dist < 11.0 ? "Paint/Floater/Hook" : "Pullup/Stepback"
                            base_eta = -0.25 + skill_fg_logit - 0.03 * (dist - 10.0)
                        end
                        zone = _classify_shot_zone(2, cx, cy, dist)
                    end

                    # Sequential hot hand (excluding first shot)
                    hot_shift = prev_fg_made == 1 ? hot_effect_logit : (prev_fg_made == 0 ? -0.5 * hot_effect_logit : 0.0)
                    eta = base_eta + hot_shift + u_game + z_ar
                    mk = rand(rng) < logistic(eta)

                    push!(
                        rows,
                        (
                            game_id = gid,
                            game_date = gdate,
                            season = season,
                            season_type = 2,
                            play_order = play_order,
                            period = period,
                            sec_remaining_qtr = sec_qtr,
                            sec_remaining_game = sec_game,
                            team_id = tid,
                            team_abbrev = team_ab,
                            opp_team_abbrev = opp_ab,
                            is_home = is_h,
                            player_id = pid,
                            player_name = pname,
                            points_attempted = pa,
                            made = mk,
                            shot_type = cat,
                            shot_category = cat,
                            ft_slot = "none",
                            is_blocked = (!mk) && (pa == 2) && (rand(rng) < 0.08),
                            is_assisted = mk && (rand(rng) < 0.55),
                            coord_x = cx,
                            coord_y = cy,
                            shot_dist = dist,
                            shot_zone = zone,
                            score_margin = margin,
                        ),
                    )
                    if mk
                        margin += pa
                    end
                    prev_fg_made = mk ? 1 : 0
                end
            end
        end
    end

    df = DataFrame(rows)
    validate_pbp_shots(df)
    return df
end
