# Team ecosystem comparison, WOWY lineup audit, LMM role-efficiency models,
# Oaxaca-Blinder game-level decomposition, and league team-changers benchmark

function _glm_coef_table(model_name::AbstractString, mod)::DataFrame
    ct = coeftable(mod)
    names_col = String.(ct.rownms)
    ests = Float64.(ct.cols[1])
    ses = Float64.(ct.cols[2])
    stats = Float64.(ct.cols[3])
    pvals = Float64.(ct.cols[4])
    return DataFrame(
        model = fill(String(model_name), length(names_col)),
        term = names_col,
        estimate = ests,
        std_error = ses,
        stat = stats,
        p_value = pvals,
    )
end

function _lmm_coef_table(model_name::AbstractString, mod)::DataFrame
    ct = coeftable(mod)
    names_col = String.(ct.rownms)
    ests = Float64.(ct.cols[1])
    ses = Float64.(ct.cols[2])
    zvals = Float64.(ct.cols[3])
    pvals = Float64.(ct.cols[4])
    return DataFrame(
        model = fill(String(model_name), length(names_col)),
        term = names_col,
        estimate = ests,
        std_error = ses,
        stat = zvals,
        p_value = pvals,
    )
end

"""
    build_team_ecosystem_comparison(data; player_id=KUMINGA_PLAYER_ID) -> NamedTuple

Compare Kuminga's three NBA team ecosystems (`GSW 2022–2026`, `ATL 2026`, `MIN 2027`),
including team ratings, game-log With/Without splits, and the 2026–27 Timberwolves
rotation peer table.
"""
function build_team_ecosystem_comparison(data; player_id::AbstractString = KUMINGA_PLAYER_ID)
    tbase = _team_baseline_map(data)
    ta_reg = filter(r -> r.season_type == "regular", data.team_adv)

    # Team history across GSW 2022..2026, ATL 2026, MIN 2027
    hist_specs = [
        (2022, "GSW"), (2023, "GSW"), (2024, "GSW"), (2025, "GSW"), (2026, "GSW"),
        (2026, "ATL"), (2027, "MIN"),
    ]
    tid_map = Dict{Tuple{Int, String}, String}()
    for r in eachrow(data.team_game_logs)
        !isempty(r.team_id) && !isempty(r.team_abbreviation) && (tid_map[(r.season, r.team_abbreviation)] = r.team_id)
    end
    for r in eachrow(data.player_base)
        !isempty(r.team_id) && !isempty(r.team_abbreviation) && (tid_map[(r.season, r.team_abbreviation)] = r.team_id)
    end

    hist_rows = NamedTuple[]
    for (yr, tm) in hist_specs
        tid = get(tid_map, (yr, tm), "")
        ta_sub = filter(r -> r.season == yr && r.team_id == tid, ta_reg)
        tb = get(tbase, (yr, "regular", tm), (ortg = NaN, drtg = NaN, net = NaN))
        tgl_sub = filter(r -> r.season == yr && r.season_type == "regular" && r.team_abbreviation == tm, data.team_game_logs)
        w = nrow(ta_sub) > 0 ? ta_sub.w[1] : count(==("W"), tgl_sub.wl)
        l = nrow(ta_sub) > 0 ? ta_sub.l[1] : count(==("L"), tgl_sub.wl)
        gp = w + l
        ast_pct = nrow(ta_sub) > 0 ? ta_sub.ast_pct[1] : NaN
        pace = nrow(ta_sub) > 0 ? ta_sub.pace[1] : NaN
        push!(
            hist_rows,
            (
                season = yr,
                team_abbreviation = tm,
                gp = gp,
                w = w,
                l = l,
                win_pct = _safe_div(w, gp),
                off_rating = tb.ortg,
                def_rating = tb.drtg,
                net_rating = tb.net,
                ast_pct = ast_pct,
                pace = pace,
            ),
        )
    end

    # Game-log With vs Without splits
    ww_rows = NamedTuple[]
    for (yr, tm) in hist_specs
        p_logs = filter(
            r -> r.season == yr && r.season_type == "regular" && r.player_id == player_id && r.team_abbreviation == tm,
            data.player_game_logs,
        )
        t_logs = filter(
            r -> r.season == yr && r.season_type == "regular" && r.team_abbreviation == tm,
            data.team_game_logs,
        )
        nrow(t_logs) == 0 && continue
        k_gids = Set(p_logs.game_id)
        t_with = filter(r -> r.game_id in k_gids, t_logs)
        t_wo = filter(r -> !(r.game_id in k_gids), t_logs)
        w_with = count(==("W"), t_with.wl)
        w_wo = count(==("W"), t_wo.wl)
        push!(
            ww_rows,
            (
                season = yr,
                team_abbreviation = tm,
                gp_with = nrow(t_with),
                w_with = w_with,
                l_with = nrow(t_with) - w_with,
                win_pct_with = _safe_div(w_with, nrow(t_with)),
                team_pm_with = nrow(t_with) > 0 ? mean(t_with.plus_minus) : NaN,
                player_pm_with = nrow(p_logs) > 0 ? mean(p_logs.plus_minus) : NaN,
                player_mpg_with = nrow(p_logs) > 0 ? mean(p_logs.min) : NaN,
                gp_without = nrow(t_wo),
                w_without = w_wo,
                l_without = nrow(t_wo) - w_wo,
                win_pct_without = _safe_div(w_wo, nrow(t_wo)),
                team_pm_without = nrow(t_wo) > 0 ? mean(t_wo.plus_minus) : NaN,
            ),
        )
    end

    # 2026-27 MIN rotation peers
    pb27 = filter(r -> r.season == 2027 && r.season_type == "regular" && r.team_abbreviation == "MIN", data.player_base)
    pa27 = filter(r -> r.season == 2027 && r.season_type == "regular", data.player_adv)
    min27 = innerjoin(pb27, select(pa27, :player_id, :off_rating, :def_rating, :net_rating, :usg_pct, :ts_pct, :ast_pct, :tm_tov_pct, :pie), on = :player_id)
    sort!(min27, :total_min; rev = true)
    min_peers = DataFrame(
        player_id = String.(min27.player_id),
        player_name = String.(min27.player_name),
        gp = Int.(min27.gp),
        total_min = Float64.(min27.total_min),
        mpg = Float64.(min27.mpg),
        ppg = Float64[r.gp > 0 ? r.pts / r.gp : 0.0 for r in eachrow(min27)],
        usg_pct = Float64.(min27.usg_pct),
        ts_pct = Float64.(min27.ts_pct),
        off_rating = Float64.(min27.off_rating),
        def_rating = Float64.(min27.def_rating),
        net_rating = Float64.(min27.net_rating),
        pie = Float64.(min27.pie),
        plus_minus = Float64.(min27.plus_minus),
        pm_per_game = Float64[r.gp > 0 ? r.plus_minus / r.gp : 0.0 for r in eachrow(min27)],
    )

    return (
        team_history = DataFrame(hist_rows),
        with_without = DataFrame(ww_rows),
        min_peers = first(min_peers, min(12, nrow(min_peers))),
    )
end

function _short_last_name(full_name::AbstractString)::String
    parts = split(strip(String(full_name)))
    isempty(parts) && return ""
    last_tok = parts[end]
    if last_tok in ("Jr.", "Sr.", "II", "III", "IV", "Jr", "Sr") && length(parts) >= 2
        return parts[end - 1]
    end
    return last_tok
end

"""
    build_wowy_lineup_audit(data; player_id=KUMINGA_PLAYER_ID, min_poss_duo=100.0, min_poss_5man=30.0) -> NamedTuple

Audit Kuminga's 2-man pairings and 5-man lineups across `GSW (2024–26)`, `ATL (2026)`, and
`MIN (2027)`, and fit a league-wide partner-adjusted 2-man Net Rating model (`2025–2027`) to
separate partner quality from Kuminga's pairing residual.
"""
function build_wowy_lineup_audit(
    data;
    player_id::AbstractString = KUMINGA_PLAYER_ID,
    min_poss_duo::Float64 = 100.0,
    min_poss_5man::Float64 = 30.0,
)
    tbase = _team_baseline_map(data)

    # Build lookup from (season, team_abbreviation, short_name/full_name) -> partner net_rating
    pa_reg = filter(r -> r.season_type == "regular", data.player_adv)
    pb_reg = filter(r -> r.season_type == "regular", data.player_base)
    p_info = innerjoin(
        select(pb_reg, :season, :player_id, :player_name, :team_abbreviation),
        select(pa_reg, :season, :player_id, :net_rating, :def_rating, :off_rating),
        on = [:season, :player_id],
    )
    partner_net_by_id = Dict{Tuple{Int, String}, Float64}()
    partner_net_by_name = Dict{Tuple{Int, String, String}, Float64}()
    for r in eachrow(p_info)
        partner_net_by_id[(r.season, r.player_id)] = r.net_rating
        partner_net_by_name[(r.season, r.team_abbreviation, lowercase(_short_last_name(r.player_name)))] = r.net_rating
        # Also store first-initial + last-name key (e.g. "S. Curry")
        parts = split(strip(r.player_name))
        if length(parts) >= 2
            fi = string(first(parts[1]), ". ", join(parts[2:end], " "))
            partner_net_by_name[(r.season, r.team_abbreviation, lowercase(fi))] = r.net_rating
        end
    end

    function parse_group_pids(gid::AbstractString)
        return [String(s) for s in split(strip(String(gid), '-'), '-') if !isempty(s)]
    end

    # League 2-man baseline model for 2025..2027
    lin2 = filter(
        r -> r.season >= 2025 && r.season_type == "regular" && r.group_quantity == 2 && r.poss >= min_poss_duo,
        data.lineups_adv,
    )
    duo_rows = NamedTuple[]
    for r in eachrow(lin2)
        pids = parse_group_pids(r.group_id)
        length(pids) == 2 || continue
        n1 = get(partner_net_by_id, (r.season, pids[1]), NaN)
        n2 = get(partner_net_by_id, (r.season, pids[2]), NaN)
        (isnan(n1) || isnan(n2)) && continue
        tb = get(tbase, (r.season, "regular", r.team_abbreviation), (ortg = 113.0, drtg = 113.0, net = 0.0))
        push!(
            duo_rows,
            (
                season = r.season,
                team_abbreviation = r.team_abbreviation,
                group_id = r.group_id,
                group_name = r.group_name,
                poss = r.poss,
                off_rating = r.off_rating,
                def_rating = r.def_rating,
                net_rating = r.net_rating,
                sum_player_net = n1 + n2,
                mean_player_net = 0.5 * (n1 + n2),
                team_net = tb.net,
                has_kuminga = (player_id in pids) || occursin("Kuminga", r.group_name),
            ),
        )
    end
    duo_df = DataFrame(duo_rows)
    duo_model_coefs = DataFrame()
    duo_r2 = NaN
    if nrow(duo_df) >= 15
        m_duo = lm(@formula(net_rating ~ 1 + mean_player_net + team_net), duo_df)
        duo_r2 = r2(m_duo)
        duo_model_coefs = _glm_coef_table("Duo_NetRtg", m_duo)
        duo_df.pred_net = predict(m_duo, duo_df)
        duo_df.residual_net = duo_df.net_rating .- duo_df.pred_net
    else
        duo_df.pred_net = copy(duo_df.team_net)
        duo_df.residual_net = duo_df.net_rating .- duo_df.team_net
    end

    # Kuminga 2-man pairings across 2024:2027
    k_lin2_raw = filter(
        r -> r.season >= 2024 && r.season_type == "regular" && r.group_quantity == 2 &&
             r.poss >= min_poss_duo && (occursin(player_id, r.group_id) || occursin("Kuminga", r.group_name)),
        data.lineups_adv,
    )
    k_duo_rows = NamedTuple[]
    pred_map = Dict((r.season, r.team_abbreviation, r.group_name) => (r.pred_net, r.residual_net) for r in eachrow(duo_df))
    for r in eachrow(k_lin2_raw)
        tb = get(tbase, (r.season, "regular", r.team_abbreviation), (ortg = 113.0, drtg = 113.0, net = 0.0))
        # Identify partner name
        seg_names = strip.(split(r.group_name, " - "))
        partner_name = ""
        for sn in seg_names
            if !occursin("Kuminga", sn)
                partner_name = String(sn)
                break
            end
        end
        partner_net = get(
            partner_net_by_name,
            (r.season, r.team_abbreviation, lowercase(partner_name)),
            get(partner_net_by_name, (r.season, r.team_abbreviation, lowercase(_short_last_name(partner_name))), NaN),
        )
        pr = get(pred_map, (r.season, r.team_abbreviation, r.group_name), (tb.net, r.net_rating - tb.net))
        push!(
            k_duo_rows,
            (
                season = r.season,
                team_abbreviation = r.team_abbreviation,
                group_name = r.group_name,
                partner_name = isempty(partner_name) ? r.group_name : partner_name,
                gp = r.gp,
                poss = r.poss,
                off_rating = r.off_rating,
                def_rating = r.def_rating,
                net_rating = r.net_rating,
                efg_pct = r.efg_pct,
                team_net = tb.net,
                net_vs_team = r.net_rating - tb.net,
                partner_net = partner_net,
                pred_duo_net = pr[1],
                partner_adj_residual = pr[2],
            ),
        )
    end
    k_duos = DataFrame(k_duo_rows)
    if nrow(k_duos) > 0
        sort!(k_duos, [:season, :team_abbreviation, :poss]; rev = [false, false, true])
    end

    # Team summary of Kuminga's 2-man pairings (poss-weighted)
    stint_duo_rows = NamedTuple[]
    if nrow(k_duos) > 0
        for sdf in groupby(k_duos, [:season, :team_abbreviation])
            w = sdf.poss
            sw = sum(w)
            sw <= 0.0 && continue
            push!(
                stint_duo_rows,
                (
                    season = sdf.season[1],
                    team_abbreviation = sdf.team_abbreviation[1],
                    n_duos = nrow(sdf),
                    total_poss = sw,
                    wtd_off_rating = sum(w .* sdf.off_rating) / sw,
                    wtd_def_rating = sum(w .* sdf.def_rating) / sw,
                    wtd_net_rating = sum(w .* sdf.net_rating) / sw,
                    wtd_net_vs_team = sum(w .* sdf.net_vs_team) / sw,
                    wtd_residual = sum(w .* sdf.partner_adj_residual) / sw,
                ),
            )
        end
    end

    # Top 5-man lineups with Kuminga (2025-2027)
    k_lin5 = filter(
        r -> r.season >= 2025 && r.season_type == "regular" && r.group_quantity == 5 &&
             r.poss >= min_poss_5man && (occursin(player_id, r.group_id) || occursin("Kuminga", r.group_name)),
        data.lineups_adv,
    )
    if nrow(k_lin5) > 0
        sort!(k_lin5, [:season, :poss]; rev = [true, true])
    end

    return (
        kuminga_duos = k_duos,
        kuminga_duo_summary = DataFrame(stint_duo_rows),
        kuminga_5man = first(
            select(k_lin5, :season, :team_abbreviation, :group_name, :gp, :poss, :off_rating, :def_rating, :net_rating, :efg_pct, :ast_pct),
            min(15, nrow(k_lin5)),
        ),
        duo_model_coefs = duo_model_coefs,
        duo_model_r2 = duo_r2,
        n_league_duos = nrow(duo_df),
    )
end

"""
    fit_role_efficiency_models(data; seasons=2022:2027, min_minutes=400.0) -> NamedTuple

Fit multi-season Linear Mixed-Effects Models (`(1 | player_id)`) on NBA rotation players
(`2022–2027`) to quantify the within-player usage-efficiency curve (`ts_pct` vs. `usg_pct`,
`avg_sec_per_touch`, `fg3_rate`) and the drivers of team-relative on-court impact
(`rel_net_rating`), plus Kuminga's GSW over-usage vs. MIN compressed-role expectations.
"""
function fit_role_efficiency_models(data; seasons = 2022:2027, min_minutes::Float64 = 400.0)
    tbase = _team_baseline_map(data)
    s_set = Set(Int.(seasons))

    pb = filter(r -> r.season in s_set && r.season_type == "regular", data.player_base)
    pa = filter(r -> r.season in s_set && r.season_type == "regular", data.player_adv)
    tp = filter(r -> r.season in s_set && r.season_type == "regular", data.tracking_poss)
    bio = filter(r -> r.season in s_set, data.player_bio)

    df = innerjoin(
        select(pb, :season, :player_id, :player_name, :team_abbreviation, :gp, :total_min, :mpg, :fga, :fg3a, :fta, :pts, :ast, :tov),
        select(pa, :season, :player_id, :off_rating, :def_rating, :net_rating, :ts_pct, :usg_pct, :ast_pct, :tm_tov_pct, :pie),
        on = [:season, :player_id],
    )
    df = innerjoin(df, select(tp, :season, :player_id, :avg_sec_per_touch, :avg_drib_per_touch), on = [:season, :player_id])
    df = leftjoin(df, select(bio, :season, :player_id, :height_inches), on = [:season, :player_id])

    filter!(r -> r.total_min >= (r.season == 2027 ? min(min_minutes, 180.0) : min_minutes) && r.fga >= 40.0, df)

    df.team_net = Float64[
        get(tbase, (r.season, "regular", r.team_abbreviation), (ortg = 113.0, drtg = 113.0, net = 0.0)).net
        for r in eachrow(df)
    ]
    df.rel_net_rating = df.net_rating .- df.team_net
    df.fg3_rate = Float64[r.fga > 0 ? r.fg3a / r.fga : 0.0 for r in eachrow(df)]
    df.height_in = Int[ismissing(r.height_inches) || r.height_inches <= 0 ? 78 : Int(r.height_inches) for r in eachrow(df)]
    df.is_wing = (df.height_in .>= 76) .& (df.height_in .<= 82)

    # Centered predictors (1 unit = 10pp for usage/fg3_rate/ts, 1s for touch time)
    df.usg_10 = (df.usg_pct .- 0.20) .* 10.0
    df.usg_10_sq = df.usg_10 .^ 2
    df.sec_c = df.avg_sec_per_touch .- 2.8
    df.fg3_10 = (df.fg3_rate .- 0.36) .* 10.0
    df.season_c = Float64.(df.season) .- 2024.5
    df.ts_pp = (df.ts_pct .- 0.57) .* 100.0
    df.tov_pp = (df.tm_tov_pct .- 0.12) .* 100.0
    df.ast_pp = (df.ast_pct .- 0.14) .* 100.0
    df.ts_pct_pp = df.ts_pct .* 100.0
    df.pid_cat = string.(df.player_id)

    m_ts_all = fit(
        LinearMixedModel,
        @formula(ts_pct_pp ~ 1 + usg_10 + usg_10_sq + sec_c + fg3_10 + season_c + (1 | pid_cat)),
        df;
        progress = false,
    )

    wings = df[df.is_wing, :]
    m_ts_wing = if nrow(wings) >= 60 && length(unique(wings.pid_cat)) >= 20
        fit(
            LinearMixedModel,
            @formula(ts_pct_pp ~ 1 + usg_10 + usg_10_sq + sec_c + fg3_10 + season_c + (1 | pid_cat)),
            wings;
            progress = false,
        )
    else
        m_ts_all
    end

    m_rel = fit(
        LinearMixedModel,
        @formula(rel_net_rating ~ 1 + ts_pp + usg_10 + tov_pp + ast_pp + (1 | pid_cat)),
        df;
        progress = false,
    )

    coefs = vcat(
        _lmm_coef_table("LMM_TS_All", m_ts_all),
        _lmm_coef_table("LMM_TS_Wings", m_ts_wing),
        _lmm_coef_table("LMM_RelNetRtg", m_rel),
    )

    # Compute predicted TS% curve across usage levels (holding sec=2.8, fg3_rate=0.36, season=2026)
    b_w = fixef(m_ts_wing)
    vc_w = vcov(m_ts_wing)
    usg_grid = collect(0.14:0.02:0.32)
    curve_rows = NamedTuple[]
    for u in usg_grid
        u10 = (u - 0.20) * 10.0
        x = [1.0, u10, u10^2, 0.0, 0.0, 1.5]
        pred = dot(b_w, x)
        se = sqrt(max(dot(x, vc_w * x), 0.0))
        push!(curve_rows, (usg_pct = u, pred_ts_pct = pred / 100.0, ci_low = (pred - 1.96 * se) / 100.0, ci_high = (pred + 1.96 * se) / 100.0))
    end

    re_sd_ts = try
        Float64(VarCorr(m_ts_all).σρ[:pid_cat].σ[1])
    catch
        NaN
    end
    re_sd_net = try
        Float64(VarCorr(m_rel).σρ[:pid_cat].σ[1])
    catch
        NaN
    end

    return (
        n_obs = nrow(df),
        n_players = length(unique(df.pid_cat)),
        n_wings_obs = nrow(wings),
        coefficients = coefs,
        usage_ts_curve = DataFrame(curve_rows),
        re_sd_ts_pp = re_sd_ts,
        re_sd_rel_net = re_sd_net,
    )
end

"""
    fit_kuminga_game_decomposition(data; player_id=KUMINGA_PLAYER_ID) -> NamedTuple

Analyze all regular-season games played by Kuminga (`2022–2027`) joined with team game logs,
fit game-level regressions for Plus-Minus and True Shooting, and perform an exact
Oaxaca–Blinder decomposition of his Plus-Minus leap from `2025–26 GSW` (and `2022–26 GSW`)
to `2026–27 MIN`.
"""
function fit_kuminga_game_decomposition(data; player_id::AbstractString = KUMINGA_PLAYER_ID)
    pgl = filter(r -> r.player_id == player_id && r.season_type == "regular" && r.min >= 8.0, data.player_game_logs)
    tgl = filter(r -> r.season_type == "regular", data.team_game_logs)
    tgl_clean = select(tgl, :season, :game_id, :team_abbreviation, :pts => :team_pts, :plus_minus => :team_pm, :wl => :team_wl)

    gdf = innerjoin(pgl, tgl_clean; on = [:season, :game_id, :team_abbreviation])
    sort!(gdf, [:season, :game_date, :game_id])

    gdf.off_court_min = max.(48.0 .- gdf.min, 8.0)
    gdf.team_off_margin_per16 = 16.0 .* (gdf.team_pm .- gdf.plus_minus) ./ gdf.off_court_min
    gdf.usage_proxy = 36.0 .* (gdf.fga .+ 0.44 .* gdf.fta .+ gdf.tov) ./ gdf.min
    gdf.fg3a_share = Float64[r.fga > 0 ? r.fg3a / r.fga : 0.0 for r in eachrow(gdf)]
    gdf.tov_per36 = 36.0 .* gdf.tov ./ gdf.min
    gdf.game_ts = Float64[(r.fga + 0.44 * r.fta) > 0 ? r.pts / (2.0 * (r.fga + 0.44 * r.fta)) : 0.50 for r in eachrow(gdf)]
    gdf.game_ts_pp = gdf.game_ts .* 100.0
    gdf.is_atl = Float64.(gdf.team_abbreviation .== "ATL")
    gdf.is_min = Float64.(gdf.team_abbreviation .== "MIN")

    m_pm = lm(@formula(plus_minus ~ 1 + team_off_margin_per16 + usage_proxy + fg3a_share + tov_per36 + game_ts_pp + is_atl + is_min), gdf)
    m_ts = lm(@formula(game_ts_pp ~ 1 + usage_proxy + fg3a_share + is_atl + is_min), gdf)

    coefs = vcat(_glm_coef_table("Game_PM", m_pm), _glm_coef_table("Game_TS", m_ts))

    # Exact Oaxaca-Blinder decomposition: 2026 GSW -> 2027 MIN (and full GSW 2022-26 -> 2027 MIN)
    b = coef(m_pm)
    # Term order: Intercept, team_off_margin_per16, usage_proxy, fg3a_share, tov_per36, game_ts_pp, is_atl, is_min
    g_min = gdf[gdf.team_abbreviation .== "MIN", :]
    g_gsw26 = gdf[(gdf.team_abbreviation .== "GSW") .& (gdf.season .== 2026), :]
    g_gsw_all = gdf[gdf.team_abbreviation .== "GSW", :]

    function oaxaca_rows(ref_df, target_df, comparison_label)
        (nrow(ref_df) == 0 || nrow(target_df) == 0) && return NamedTuple[]
        mean_ref = mean(ref_df.plus_minus)
        mean_tgt = mean(target_df.plus_minus)
        total_diff = mean_tgt - mean_ref

        c_eco = b[2] * (mean(target_df.team_off_margin_per16) - mean(ref_df.team_off_margin_per16))
        c_role = b[3] * (mean(target_df.usage_proxy) - mean(ref_df.usage_proxy)) +
                 b[4] * (mean(target_df.fg3a_share) - mean(ref_df.fg3a_share)) +
                 b[5] * (mean(target_df.tov_per36) - mean(ref_df.tov_per36))
        c_ts = b[6] * (mean(target_df.game_ts_pp) - mean(ref_df.game_ts_pp))
        c_fit = b[8] * (mean(target_df.is_min) - mean(ref_df.is_min)) +
                b[7] * (mean(target_df.is_atl) - mean(ref_df.is_atl))

        return [
            (comparison = comparison_label, component = "1. Reference Baseline (GSW)", value = mean_ref, share_of_jump = NaN),
            (comparison = comparison_label, component = "2. Team Ecosystem (Off-Court Strength)", value = c_eco, share_of_jump = _safe_div(c_eco, total_diff)),
            (comparison = comparison_label, component = "3. Role & Shot-Diet Compression", value = c_role, share_of_jump = _safe_div(c_role, total_diff)),
            (comparison = comparison_label, component = "4. Scoring Efficiency (Game TS%)", value = c_ts, share_of_jump = _safe_div(c_ts, total_diff)),
            (comparison = comparison_label, component = "5. Pure MIN Tactical Fit Residual", value = c_fit, share_of_jump = _safe_div(c_fit, total_diff)),
            (comparison = comparison_label, component = "6. Target Observed (2026-27 MIN)", value = mean_tgt, share_of_jump = 1.0),
        ]
    end

    decomp_df = DataFrame(vcat(
        oaxaca_rows(g_gsw26, g_min, "2026_GSW_to_2027_MIN"),
        oaxaca_rows(g_gsw_all, g_min, "2022_26_GSW_to_2027_MIN"),
    ))

    # Stint-level game averages summary
    stint_game_rows = NamedTuple[]
    for (lbl, sub) in (
        ("2022-25 GSW", gdf[(gdf.team_abbreviation .== "GSW") .& (gdf.season .<= 2025), :]),
        ("2025-26 GSW", g_gsw26),
        ("2025-26 ATL", gdf[gdf.team_abbreviation .== "ATL", :]),
        ("2026-27 MIN", g_min),
    )
        nrow(sub) == 0 && continue
        push!(
            stint_game_rows,
            (
                stint = lbl,
                n_games = nrow(sub),
                mean_min = mean(sub.min),
                mean_player_pm = mean(sub.plus_minus),
                mean_team_off_margin16 = mean(sub.team_off_margin_per16),
                mean_usage_proxy = mean(sub.usage_proxy),
                mean_fg3a_share = mean(sub.fg3a_share),
                mean_tov_per36 = mean(sub.tov_per36),
                mean_game_ts = mean(sub.game_ts),
            ),
        )
    end

    return (
        n_games = nrow(gdf),
        r2_pm = r2(m_pm),
        r2_ts = r2(m_ts),
        coefficients = coefs,
        decomposition = decomp_df,
        stint_averages = DataFrame(stint_game_rows),
    )
end

"""
    analyze_league_team_changers(data; seasons=2022:2027, min_minutes_prev=400.0, min_minutes_curr=200.0) -> NamedTuple

Benchmark every NBA rotation player who changed teams between consecutive seasons (`2022–2027`)
on changes in Usage (`ΔUSG%`), True Shooting (`ΔTS%`), Raw Net Rating (`ΔNetRtg`), and
Team-Adjusted Relative Net Rating (`ΔRelNetRtg`), locating Kuminga's transition (`GSW -> MIN`
and `ATL -> MIN`) inside the league distribution.
"""
function analyze_league_team_changers(
    data;
    seasons = 2022:2027,
    min_minutes_prev::Float64 = 400.0,
    min_minutes_curr::Float64 = 200.0,
)
    tbase = _team_baseline_map(data)
    s_set = Set(Int.(seasons))
    pa = filter(r -> r.season in s_set && r.season_type == "regular", data.player_adv)
    pb = filter(r -> r.season in s_set && r.season_type == "regular", data.player_base)

    df = innerjoin(
        select(pb, :season, :player_id, :player_name, :team_abbreviation, :gp, :total_min, :mpg, :fg3m, :fg3a),
        select(pa, :season, :player_id, :off_rating, :def_rating, :net_rating, :ts_pct, :usg_pct, :pie),
        on = [:season, :player_id],
    )
    df.fg3_pct = Float64[r.fg3a > 0 ? r.fg3m / r.fg3a : 0.0 for r in eachrow(df)]
    df.team_net = Float64[
        get(tbase, (r.season, "regular", r.team_abbreviation), (ortg = 113.0, drtg = 113.0, net = 0.0)).net
        for r in eachrow(df)
    ]
    df.rel_net = df.net_rating .- df.team_net

    by_ps = Dict((r.player_id, r.season) => r for r in eachrow(df))
    rows = NamedTuple[]
    for r_curr in eachrow(df)
        r_prev = get(by_ps, (r_curr.player_id, r_curr.season - 1), nothing)
        isnothing(r_prev) && continue
        r_curr.team_abbreviation == r_prev.team_abbreviation && continue
        (r_prev.total_min >= min_minutes_prev && r_curr.total_min >= min_minutes_curr) || continue
        push!(
            rows,
            (
                player_id = r_curr.player_id,
                player_name = r_curr.player_name,
                season_prev = r_prev.season,
                season_curr = r_curr.season,
                team_prev = r_prev.team_abbreviation,
                team_curr = r_curr.team_abbreviation,
                usg_prev = r_prev.usg_pct,
                usg_curr = r_curr.usg_pct,
                delta_usg = r_curr.usg_pct - r_prev.usg_pct,
                delta_ts = r_curr.ts_pct - r_prev.ts_pct,
                delta_fg3 = r_curr.fg3_pct - r_prev.fg3_pct,
                net_prev = r_prev.net_rating,
                net_curr = r_curr.net_rating,
                delta_net = r_curr.net_rating - r_prev.net_rating,
                delta_def = r_curr.def_rating - r_prev.def_rating,
                delta_team_net = r_curr.team_net - r_prev.team_net,
                rel_net_prev = r_prev.rel_net,
                rel_net_curr = r_curr.rel_net,
                delta_rel_net = r_curr.rel_net - r_prev.rel_net,
                is_kuminga = r_curr.player_id == KUMINGA_PLAYER_ID,
            ),
        )
    end
    changers = DataFrame(rows)

    # Also compute Kuminga's explicit 2026-GSW-stint -> 2027-MIN shift from stints
    stints = build_kuminga_stint_splits(data; player_id = KUMINGA_PLAYER_ID)
    gsw26 = filter(r -> r.stint_label == "2025-26 GSW", stints)
    min27 = filter(r -> r.stint_label == "2026-27 MIN", stints)

    kum_gsw_to_min = if nrow(gsw26) > 0 && nrow(min27) > 0
        r1 = gsw26[1, :]
        r2 = min27[1, :]
        d_net = r2.net_rating - r1.net_rating
        d_rel = r2.rel_net_rating - r1.rel_net_rating
        d_usg = r2.usg_pct - r1.usg_pct
        d_ts = r2.ts_pct - r1.ts_pct
        pct_net = nrow(changers) > 0 ? count(<=(d_net), changers.delta_net) / nrow(changers) : NaN
        pct_rel = nrow(changers) > 0 ? count(<=(d_rel), changers.delta_rel_net) / nrow(changers) : NaN
        (
            delta_net = d_net,
            delta_rel_net = d_rel,
            delta_usg = d_usg,
            delta_ts = d_ts,
            delta_team_net = r2.team_net_rating - r1.team_net_rating,
            pct_rank_delta_net = pct_net,
            pct_rank_delta_rel_net = pct_rel,
        )
    else
        (delta_net = NaN, delta_rel_net = NaN, delta_usg = NaN, delta_ts = NaN, delta_team_net = NaN, pct_rank_delta_net = NaN, pct_rank_delta_rel_net = NaN)
    end

    sort!(changers, :delta_net; rev = true)
    return (
        changers = changers,
        n_changers = nrow(changers),
        corr_team_vs_player_net = nrow(changers) >= 5 ? cor(changers.delta_team_net, changers.delta_net) : NaN,
        corr_usg_vs_ts = nrow(changers) >= 5 ? cor(changers.delta_usg, changers.delta_ts) : NaN,
        median_delta_net = nrow(changers) > 0 ? median(changers.delta_net) : NaN,
        median_delta_rel_net = nrow(changers) > 0 ? median(changers.delta_rel_net) : NaN,
        kuminga_gsw_to_min = kum_gsw_to_min,
    )
end
