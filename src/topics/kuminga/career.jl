# Career trajectory, stint splits, Synergy playtype evolution, and AWS Shot Quality / Gravity profile

function _team_baseline_map(data)::Dict{Tuple{Int, String, String}, NamedTuple{(:ortg, :drtg, :net), Tuple{Float64, Float64, Float64}}}
    out = Dict{Tuple{Int, String, String}, NamedTuple{(:ortg, :drtg, :net), Tuple{Float64, Float64, Float64}}}()
    # Map (season, team_id) -> team_abbreviation from player_base & team_game_logs
    tid_to_abb = Dict{Tuple{Int, String}, String}()
    for r in eachrow(data.player_base)
        !isempty(r.team_id) && !isempty(r.team_abbreviation) && (tid_to_abb[(r.season, r.team_id)] = r.team_abbreviation)
    end
    for r in eachrow(data.team_game_logs)
        !isempty(r.team_id) && !isempty(r.team_abbreviation) && (tid_to_abb[(r.season, r.team_id)] = r.team_abbreviation)
    end

    for r in eachrow(data.team_adv)
        abb = get(tid_to_abb, (r.season, r.team_id), "")
        isempty(abb) && continue
        out[(r.season, r.season_type, abb)] = (ortg = r.off_rating, drtg = r.def_rating, net = r.net_rating)
    end

    # Fallback from team_game_logs for any missing (season, season_type, team_abbreviation)
    tgl_grp = groupby(data.team_game_logs, [:season, :season_type, :team_abbreviation])
    for sdf in tgl_grp
        k = (sdf.season[1], sdf.season_type[1], sdf.team_abbreviation[1])
        haskey(out, k) && continue
        poss = sum(sdf.fga .+ 0.44 .* sdf.fta .- sdf.oreb .+ sdf.tov)
        poss <= 0.0 && continue
        pts = sum(sdf.pts)
        pm = sum(sdf.plus_minus)
        ortg = 100.0 * pts / poss
        drtg = 100.0 * (pts - pm) / poss
        out[k] = (ortg = ortg, drtg = drtg, net = ortg - drtg)
    end
    return out
end

function _safe_div(num::Real, den::Real, default::Float64 = 0.0)::Float64
    d = Float64(den)
    return d > 0.0 ? Float64(num) / d : default
end

"""
    build_kuminga_stint_splits(data; player_id=KUMINGA_PLAYER_ID) -> DataFrame

Construct a chronological 8-stint career table (`2021–22 GSW` through `2026–27 MIN`), using
game logs to cleanly separate the `2025–26 GSW` and `2025–26 ATL` mid-season trade stints and
attaching team baseline ratings, tracking touch tempo, and catch-and-shoot / pull-up splits.
"""
function build_kuminga_stint_splits(data; player_id::AbstractString = KUMINGA_PLAYER_ID)::DataFrame
    tbase = _team_baseline_map(data)

    pb_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.player_base)
        r.player_id == player_id && (pb_map[(r.season, r.season_type)] = r)
    end
    pa_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.player_adv)
        r.player_id == player_id && (pa_map[(r.season, r.season_type)] = r)
    end
    tp_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.tracking_poss)
        r.player_id == player_id && (tp_map[(r.season, r.season_type)] = r)
    end
    cs_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.tracking_cs)
        r.player_id == player_id && (cs_map[(r.season, r.season_type)] = r)
    end
    pu_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.tracking_pu)
        r.player_id == player_id && (pu_map[(r.season, r.season_type)] = r)
    end
    drv_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.tracking_drives)
        r.player_id == player_id && (drv_map[(r.season, r.season_type)] = r)
    end
    sc_map = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(data.player_scoring)
        r.player_id == player_id && (sc_map[(r.season, r.season_type)] = r)
    end

    stint_specs = [
        (2022, "regular", "GSW", "2021-22 GSW", false),
        (2023, "regular", "GSW", "2022-23 GSW", false),
        (2024, "regular", "GSW", "2023-24 GSW", false),
        (2025, "regular", "GSW", "2024-25 GSW", false),
        (2026, "regular", "GSW", "2025-26 GSW", true),
        (2026, "regular", "ATL", "2025-26 ATL (Reg)", true),
        (2026, "playoffs", "ATL", "2025-26 ATL (PO)", true),
        (2027, "regular", "MIN", "2026-27 MIN", false),
    ]

    rows = NamedTuple[]
    for (idx, (yr, st, tm, label, split_from_logs)) in enumerate(stint_specs)
        logs = filter(
            r -> r.season == yr && r.season_type == st && r.player_id == player_id && r.team_abbreviation == tm,
            data.player_game_logs,
        )
        pb = get(pb_map, (yr, st), nothing)
        pa = get(pa_map, (yr, st), nothing)

        # Skip stint only if neither base/adv nor logs exist
        if isnothing(pb) && isnothing(pa) && nrow(logs) == 0
            continue
        end

        use_logs = split_from_logs && nrow(logs) > 0
        gp = use_logs ? nrow(logs) : (!isnothing(pb) ? pb.gp : pa.gp)
        tot_min = use_logs ? sum(logs.min) : (!isnothing(pb) ? pb.total_min : pa.total_min)
        mpg = _safe_div(tot_min, gp)

        fgm = use_logs ? sum(logs.fgm) : (!isnothing(pb) ? pb.fgm : 0.0)
        fga = use_logs ? sum(logs.fga) : (!isnothing(pb) ? pb.fga : 0.0)
        fg3m = use_logs ? sum(logs.fg3m) : (!isnothing(pb) ? pb.fg3m : 0.0)
        fg3a = use_logs ? sum(logs.fg3a) : (!isnothing(pb) ? pb.fg3a : 0.0)
        ftm = use_logs ? sum(logs.ftm) : (!isnothing(pb) ? pb.ftm : 0.0)
        fta = use_logs ? sum(logs.fta) : (!isnothing(pb) ? pb.fta : 0.0)
        pts = use_logs ? sum(logs.pts) : (!isnothing(pb) ? pb.pts : 0.0)
        ast = use_logs ? sum(logs.ast) : (!isnothing(pb) ? pb.ast : 0.0)
        tov = use_logs ? sum(logs.tov) : (!isnothing(pb) ? pb.tov : 0.0)
        reb = if use_logs && hasproperty(logs, :reb)
            sum(logs.reb)
        elseif use_logs
            # player_game_logs schema omits reb; prorate from season total if available
            isnothing(pb) ? 0.0 : pb.reb * (tot_min / max(pb.total_min, 1.0))
        else
            !isnothing(pb) ? pb.reb : 0.0
        end
        pm_tot = use_logs ? sum(logs.plus_minus) : (!isnothing(pb) ? pb.plus_minus : (isnothing(pa) ? 0.0 : pa.net_rating * tot_min / 48.0))

        ppg = _safe_div(pts, gp)
        pts_per36 = _safe_div(36.0 * pts, tot_min)
        reb_per36 = _safe_div(36.0 * reb, tot_min)
        ast_per36 = _safe_div(36.0 * ast, tot_min)
        tov_per36 = _safe_div(36.0 * tov, tot_min)
        fg3a_per36 = _safe_div(36.0 * fg3a, tot_min)
        fta_per36 = _safe_div(36.0 * fta, tot_min)
        pm_per_game = _safe_div(pm_tot, gp)
        pm_per36 = _safe_div(36.0 * pm_tot, tot_min)

        fg_pct = _safe_div(fgm, fga)
        fg3_pct = _safe_div(fg3m, fg3a)
        ft_pct = _safe_div(ftm, fta)
        fg3_rate = _safe_div(fg3a, fga)
        efg_pct = _safe_div(fgm + 0.5 * fg3m, fga)
        ts_pct = _safe_div(pts, 2.0 * (fga + 0.44 * fta))

        tbase_row = get(tbase, (yr, st, tm), (ortg = 113.0, drtg = 113.0, net = 0.0))

        # For split regular-season stints (2026 GSW vs ATL), derive stint NetRtg from game-log +/- per 100 poss
        # (~2.04 possessions per minute) and approximate usage from shot/FTA/TOV volume.
        if split_from_logs && st == "regular"
            approx_poss = max(tot_min * 2.04, 1.0)
            net_rtg = 100.0 * pm_tot / approx_poss
            ortg = tbase_row.ortg
            drtg = ortg - net_rtg
            usg_pct = clamp((fga + 0.44 * fta + tov) / max(tot_min * 1.92, 1.0), 0.10, 0.38)
            tov_pct = _safe_div(tov, fga + 0.44 * fta + tov)
            ast_pct = isnothing(pa) ? 0.14 : pa.ast_pct
            pie = isnothing(pa) ? 0.10 : pa.pie
        else
            ortg = !isnothing(pa) ? pa.off_rating : tbase_row.ortg
            drtg = !isnothing(pa) ? pa.def_rating : tbase_row.drtg
            net_rtg = !isnothing(pa) ? pa.net_rating : 100.0 * pm_tot / max(tot_min * 2.04, 1.0)
            usg_pct = !isnothing(pa) ? pa.usg_pct : 0.20
            tov_pct = !isnothing(pa) ? pa.tm_tov_pct : _safe_div(tov, fga + 0.44 * fta + tov)
            ast_pct = !isnothing(pa) ? pa.ast_pct : 0.12
            pie = !isnothing(pa) ? pa.pie : 0.09
        end

        tp = get(tp_map, (yr, st), nothing)
        cs = get(cs_map, (yr, st), nothing)
        pu = get(pu_map, (yr, st), nothing)
        drv = get(drv_map, (yr, st), nothing)
        sc = get(sc_map, (yr, st), nothing)

        pb_tot_min = isnothing(pb) ? tot_min : max(pb.total_min, 1.0)
        touches_per36 = isnothing(tp) ? NaN : _safe_div(36.0 * tp.touches, pb_tot_min)
        sec_per_touch = isnothing(tp) ? NaN : tp.avg_sec_per_touch
        drib_per_touch = isnothing(tp) ? NaN : tp.avg_drib_per_touch
        cs_fg3_pct = isnothing(cs) ? NaN : _safe_div(cs.cs_fg3m, cs.cs_fg3a)
        cs_efg_pct = isnothing(cs) ? NaN : cs.cs_efg_pct
        cs_share_3pa = isnothing(cs) || isnothing(pb) ? NaN : _safe_div(cs.cs_fg3a, pb.fg3a)
        pu_efg_pct = isnothing(pu) ? NaN : pu.pu_efg_pct
        pu_share_fga = isnothing(pu) || isnothing(pb) ? NaN : _safe_div(pu.pu_fga, pb.fga)
        drives_per36 = isnothing(drv) ? NaN : _safe_div(36.0 * drv.drives, pb_tot_min)
        pct_ast_fgm = isnothing(sc) ? NaN : sc.pct_ast_fgm
        pct_pts_paint = isnothing(sc) ? NaN : sc.pct_pts_paint

        push!(
            rows,
            (
                stint_order = idx,
                season = yr,
                season_type = st,
                team_abbreviation = tm,
                stint_label = label,
                is_split_stint = split_from_logs && st == "regular",
                gp = gp,
                total_min = tot_min,
                mpg = mpg,
                ppg = ppg,
                pts_per36 = pts_per36,
                reb_per36 = reb_per36,
                ast_per36 = ast_per36,
                tov_per36 = tov_per36,
                fg3a_per36 = fg3a_per36,
                fta_per36 = fta_per36,
                pm_per_game = pm_per_game,
                pm_per36 = pm_per36,
                total_pm = pm_tot,
                fg_pct = fg_pct,
                fg3_pct = fg3_pct,
                ft_pct = ft_pct,
                fg3_rate = fg3_rate,
                efg_pct = efg_pct,
                ts_pct = ts_pct,
                usg_pct = usg_pct,
                ast_pct = ast_pct,
                tov_pct = tov_pct,
                pie = pie,
                off_rating = ortg,
                def_rating = drtg,
                net_rating = net_rtg,
                team_off_rating = tbase_row.ortg,
                team_def_rating = tbase_row.drtg,
                team_net_rating = tbase_row.net,
                rel_net_rating = net_rtg - tbase_row.net,
                rel_def_rating = drtg - tbase_row.drtg,
                touches_per36 = touches_per36,
                sec_per_touch = sec_per_touch,
                drib_per_touch = drib_per_touch,
                cs_fg3_pct = cs_fg3_pct,
                cs_efg_pct = cs_efg_pct,
                cs_share_3pa = cs_share_3pa,
                pu_efg_pct = pu_efg_pct,
                pu_share_fga = pu_share_fga,
                drives_per36 = drives_per36,
                pct_ast_fgm = pct_ast_fgm,
                pct_pts_paint = pct_pts_paint,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    build_playtype_evolution(data; player_id=KUMINGA_PLAYER_ID) -> NamedTuple

Analyze Kuminga's Synergy offensive play-type diet (`2022–2027`), decomposing tracked
possessions into Self-Creation (`Isolation + P&R Ball-Handler + Post-Up`) vs. Play-Finishing /
Off-Ball (`Transition + Spot-Up + Cut + Off-Rebound`) shares and PPP.
"""
function build_playtype_evolution(data; player_id::AbstractString = KUMINGA_PLAYER_ID)
    sub = filter(r -> r.player_id == player_id && r.season_type == "regular", data.synergy_off)
    sort!(sub, [:season, :poss]; rev = [false, true])

    self_create_keys = Set(["isolation", "prballhandler", "postup"])
    finisher_keys = Set(["transition", "spotup", "cut", "offrebound"])

    detail_rows = NamedTuple[]
    summary_rows = NamedTuple[]

    for sdf in groupby(sub, :season)
        yr = sdf.season[1]
        tot_poss = sum(sdf.poss)
        sc_poss = 0.0
        sc_pts = 0.0
        fin_poss = 0.0
        fin_pts = 0.0

        for r in eachrow(sdf)
            share = _safe_div(r.poss, tot_poss)
            bucket = if r.play_type_key in self_create_keys
                "Self-Creation"
            elseif r.play_type_key in finisher_keys
                "Off-Ball / Finishing"
            else
                "Motion / Screen"
            end
            if bucket == "Self-Creation"
                sc_poss += r.poss
                sc_pts += r.pts
            elseif bucket == "Off-Ball / Finishing"
                fin_poss += r.poss
                fin_pts += r.pts
            end
            push!(
                detail_rows,
                (
                    season = yr,
                    team_abbreviation = r.team_abbreviation,
                    play_type_key = r.play_type_key,
                    play_type = r.play_type,
                    bucket = bucket,
                    poss = r.poss,
                    poss_share = share,
                    pts = r.pts,
                    ppp = r.ppp,
                    percentile = r.percentile,
                    efg_pct = r.efg_pct,
                    tov_poss_pct = r.tov_poss_pct,
                ),
            )
        end
        push!(
            summary_rows,
            (
                season = yr,
                team_abbreviation = sdf.team_abbreviation[1],
                total_poss = tot_poss,
                self_creation_share = _safe_div(sc_poss, tot_poss),
                self_creation_ppp = _safe_div(sc_pts, sc_poss),
                finishing_share = _safe_div(fin_poss, tot_poss),
                finishing_ppp = _safe_div(fin_pts, fin_poss),
                overall_ppp = _safe_div(sum(sdf.pts), tot_poss),
            ),
        )
    end
    return (details = DataFrame(detail_rows), summary = DataFrame(summary_rows))
end

"""
    build_kuminga_shot_gravity_profile(data; player_id=KUMINGA_PLAYER_ID) -> NamedTuple

Compile Kuminga's 2022–2027 Catch-and-Shoot vs. Pull-Up shot diet alongside his 2026–27
NBA×AWS Shot Quality (expected vs. actual 2PT and 3PT finishing) and Gravity percentiles
among qualified regular-season players.
"""
function build_kuminga_shot_gravity_profile(data; player_id::AbstractString = KUMINGA_PLAYER_ID)
    pb_reg = filter(r -> r.player_id == player_id && r.season_type == "regular", data.player_base)
    cs_reg = filter(r -> r.player_id == player_id && r.season_type == "regular", data.tracking_cs)
    pu_reg = filter(r -> r.player_id == player_id && r.season_type == "regular", data.tracking_pu)
    sc_reg = filter(r -> r.player_id == player_id && r.season_type == "regular", data.player_scoring)

    pb_m = Dict(r.season => r for r in eachrow(pb_reg))
    cs_m = Dict(r.season => r for r in eachrow(cs_reg))
    pu_m = Dict(r.season => r for r in eachrow(pu_reg))
    sc_m = Dict(r.season => r for r in eachrow(sc_reg))

    diet_rows = NamedTuple[]
    for yr in sort(collect(keys(pb_m)))
        pb = pb_m[yr]
        cs = get(cs_m, yr, nothing)
        pu = get(pu_m, yr, nothing)
        sc = get(sc_m, yr, nothing)
        push!(
            diet_rows,
            (
                season = yr,
                team_abbreviation = pb.team_abbreviation,
                fga = pb.fga,
                fg3a = pb.fg3a,
                cs_fga = isnothing(cs) ? 0.0 : cs.cs_fga,
                cs_fg3a = isnothing(cs) ? 0.0 : cs.cs_fg3a,
                cs_fg3m = isnothing(cs) ? 0.0 : cs.cs_fg3m,
                cs_fg3_pct = isnothing(cs) ? 0.0 : _safe_div(cs.cs_fg3m, cs.cs_fg3a),
                cs_efg_pct = isnothing(cs) ? 0.0 : cs.cs_efg_pct,
                cs_share_3pa = isnothing(cs) ? 0.0 : _safe_div(cs.cs_fg3a, pb.fg3a),
                pu_fga = isnothing(pu) ? 0.0 : pu.pu_fga,
                pu_fg3a = isnothing(pu) ? 0.0 : pu.pu_fg3a,
                pu_efg_pct = isnothing(pu) ? 0.0 : pu.pu_efg_pct,
                pu_share_fga = isnothing(pu) ? 0.0 : _safe_div(pu.pu_fga, pb.fga),
                pct_ast_3pm = isnothing(sc) ? 0.0 : sc.pct_ast_3pm,
                pct_ast_fgm = isnothing(sc) ? 0.0 : sc.pct_ast_fgm,
                pct_pts_paint = isnothing(sc) ? 0.0 : sc.pct_pts_paint,
            ),
        )
    end

    # 2026-27 NBAxAWS Shot Quality & Gravity percentiles
    sq27_all = filter(r -> r.season == 2027 && r.season_type == "regular" && r.fga >= 100, data.shot_quality)
    sq27_k = filter(r -> r.player_id == player_id && r.season == 2027 && r.season_type == "regular", data.shot_quality)
    g27_all = filter(r -> r.season == 2027 && r.season_type == "regular", data.gravity)
    g27_k = filter(r -> r.player_id == player_id && r.season == 2027 && r.season_type == "regular", data.gravity)

    pct_rank(vec, val) = isempty(vec) ? NaN : count(<=(val), vec) / length(vec)

    sq_summary = if nrow(sq27_k) > 0
        r = sq27_k[1, :]
        fg2_pct = _safe_div(r.fg2m, r.fg2a)
        fg2_oe = fg2_pct - r.avg_shot_quality_2pt
        (
            observed = true,
            fga = r.fga,
            fg_pct = r.fg_pct,
            avg_shot_quality = r.avg_shot_quality,
            fg_pct_above_expected = r.fg_pct_above_expected,
            fg3a = r.fg3a,
            fg3_pct = r.fg3_pct,
            avg_shot_quality_3pt = r.avg_shot_quality_3pt,
            fg3_pct_above_expected = r.fg3_pct_above_expected,
            fg2a = r.fg2a,
            fg2_pct = fg2_pct,
            avg_shot_quality_2pt = r.avg_shot_quality_2pt,
            fg2_pct_above_expected = fg2_oe,
            defender_pressure = r.avg_defender_pressure_score,
            defender_dist = r.avg_defender_ball_distance,
            sq_pct_rank = pct_rank(sq27_all.avg_shot_quality, r.avg_shot_quality),
            sq3_pct_rank = pct_rank(sq27_all.avg_shot_quality_3pt, r.avg_shot_quality_3pt),
            pressure_pct_rank = pct_rank(sq27_all.avg_defender_pressure_score, r.avg_defender_pressure_score),
        )
    else
        (observed = false,)
    end

    grav_summary = if nrow(g27_k) > 0
        r = g27_k[1, :]
        (
            observed = true,
            n_qualified = nrow(g27_all),
            gravity_score = r.gravity_score,
            on_ball_perimeter = r.on_ball_perimeter_gravity_score,
            off_ball_perimeter = r.off_ball_perimeter_gravity_score,
            on_ball_interior = r.on_ball_interior_gravity_score,
            off_ball_interior = r.off_ball_interior_gravity_score,
            gravity_pct_rank = pct_rank(g27_all.gravity_score, r.gravity_score),
            on_perim_pct_rank = pct_rank(g27_all.on_ball_perimeter_gravity_score, r.on_ball_perimeter_gravity_score),
            off_perim_pct_rank = pct_rank(g27_all.off_ball_perimeter_gravity_score, r.off_ball_perimeter_gravity_score),
            on_int_pct_rank = pct_rank(g27_all.on_ball_interior_gravity_score, r.on_ball_interior_gravity_score),
        )
    else
        (observed = false,)
    end

    return (shot_diet = DataFrame(diet_rows), shot_quality_2027 = sq_summary, gravity_2027 = grav_summary)
end
