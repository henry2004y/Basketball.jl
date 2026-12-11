# Empirical Regression Models (Shot Quality Pressure, Lineup Interaction, Star Games)

function _tidy_glm(model, model_name::AbstractString, outcome::AbstractString)::DataFrame
    ct = coeftable(model)
    names_vec = String.(ct.rownms)
    est = Float64.(ct.cols[1])
    se = Float64.(ct.cols[2])
    stat = Float64.(ct.cols[3])
    pval = Float64.(ct.cols[4])
    return DataFrame(
        model = fill(String(model_name), length(names_vec)),
        outcome = fill(String(outcome), length(names_vec)),
        term = names_vec,
        estimate = est,
        se = se,
        stat = stat,
        p_value = pval,
        ci_low = est .- 1.96 .* se,
        ci_high = est .+ 1.96 .* se,
    )
end

function _tidy_lmm(model, model_name::AbstractString, outcome::AbstractString)::DataFrame
    ct = coeftable(model)
    names_vec = String.(ct.rownms)
    est = Float64.(ct.cols[1])
    se = Float64.(ct.cols[2])
    zval = Float64.(ct.cols[3])
    pval = Float64.(ct.cols[4])
    return DataFrame(
        model = fill(String(model_name), length(names_vec)),
        outcome = fill(String(outcome), length(names_vec)),
        term = names_vec,
        estimate = est,
        se = se,
        stat = zval,
        p_value = pval,
        ci_low = est .- 1.96 .* se,
        ci_high = est .+ 1.96 .* se,
    )
end

function _wls_r2(y::AbstractVector, yhat::AbstractVector, w::AbstractVector)::Float64
    yv = Float64[ismissing(v) ? NaN : Float64(v) for v in y]
    yh = Float64[ismissing(v) ? NaN : Float64(v) for v in yhat]
    wv = Float64[ismissing(v) ? 0.0 : Float64(v) for v in w]
    mask = isfinite.(yv) .& isfinite.(yh) .& (wv .> 0.0)
    any(mask) || return 0.0
    ym, yhm, wm = yv[mask], yh[mask], wv[mask]
    wsum = sum(wm)
    wsum <= 0 && return 0.0
    ybar = sum(wm .* ym) / wsum
    sst = sum(wm .* (ym .- ybar).^2)
    ssr = sum(wm .* (ym .- yhm).^2)
    return sst > 0 ? 1.0 - ssr / sst : 0.0
end

"""
    fit_shot_quality_pressure_models(player_panel::DataFrame; min_fga=150)

Estimate defender-pressure decay curves using official NBA×AWS `Shot Quality` data
(weighted by field-goal attempts), quantifying how defender pressure score and ball
distance compress expected shot quality (`avg_shot_quality`, `avg_shot_quality_3pt`)
and how high-gravity stars resist efficiency collapse (`fg_pct_above_expected`).
"""
function fit_shot_quality_pressure_models(player_panel::DataFrame; min_fga::Int = 150)
    sq_df = player_panel[(player_panel.season_type .== "regular") .&
                         (player_panel.sq_observed .== true) .&
                         (player_panel.sq_fga .>= min_fga), :]
    nrow(sq_df) >= 12 || throw(ArgumentError("Insufficient shot-quality rows: $(nrow(sq_df))"))

    df = copy(sq_df)
    df.w_fga = Float64.(df.sq_fga)
    df.w_fg3a = Float64.(max.(df.sq_fg3a, 1))
    df.press_c = df.avg_defender_pressure_score .- mean(df.avg_defender_pressure_score)
    df.dist_c = df.avg_defender_ball_distance .- mean(df.avg_defender_ball_distance)
    df.speed_c = df.avg_shooter_speed .- mean(df.avg_shooter_speed)
    df.grav_c = df.gravity_eff .- mean(df.gravity_eff)
    df.fg3_rate_c = df.fg3a_rate .- mean(df.fg3a_rate)

    m_sq_all = lm(@formula(avg_shot_quality ~ press_c + dist_c + speed_c + fg3_rate_c), df; wts = df.w_fga)
    df3 = df[df.sq_fg3a .>= max(40, div(min_fga, 3)), :]
    m_sq_3pt = lm(@formula(avg_shot_quality_3pt ~ press_c + dist_c + speed_c), df3; wts = df3.w_fg3a)
    m_above = lm(@formula(fg_pct_above_expected ~ press_c + grav_c + fg3_rate_c), df; wts = df.w_fga)
    m_above_3pt = lm(@formula(fg3_pct_above_expected ~ press_c + grav_c), df3; wts = df3.w_fg3a)

    coefs = vcat(
        _tidy_glm(m_sq_all, "SQ_All", "avg_shot_quality"),
        _tidy_glm(m_sq_3pt, "SQ_3PT", "avg_shot_quality_3pt"),
        _tidy_glm(m_above, "OverExpected_FG", "fg_pct_above_expected"),
        _tidy_glm(m_above_3pt, "OverExpected_3PT", "fg3_pct_above_expected"),
    )

    r2_sq = _wls_r2(df.avg_shot_quality, predict(m_sq_all, df), df.w_fga)
    r2_sq3 = _wls_r2(df3.avg_shot_quality_3pt, predict(m_sq_3pt, df3), df3.w_fg3a)
    r2_abv = _wls_r2(df.fg_pct_above_expected, predict(m_above, df), df.w_fga)

    # Simple bivariate pressure->shot_quality slope for calibration & plotting
    m_biv = lm(@formula(avg_shot_quality ~ avg_defender_pressure_score), df; wts = df.w_fga)
    m_biv3 = lm(@formula(avg_shot_quality_3pt ~ avg_defender_pressure_score), df3; wts = df3.w_fg3a)

    # Tough-shot resilience leaderboard (high pressure + positive FG% above expected)
    leaders = sort(
        select(
            df,
            :season,
            :player_id,
            :player_name,
            :team_abbreviation,
            :sq_fga,
            :sq_fg3a,
            :gravity_eff,
            :gravity_observed,
            :avg_shot_quality,
            :avg_shot_quality_3pt,
            :fg_pct_above_expected,
            :fg3_pct_above_expected,
            :avg_defender_ball_distance,
            :avg_defender_pressure_score,
        ),
        :avg_defender_pressure_score;
        rev = true,
    )

    return (
        data = df,
        data_3pt = df3,
        coefs = coefs,
        r2 = (sq_all = r2_sq, sq_3pt = r2_sq3, over_exp = r2_abv),
        biv_all_slope = coef(m_biv)[2],
        biv_3pt_slope = coef(m_biv3)[2],
        biv_all_intercept = coef(m_biv)[1],
        biv_3pt_intercept = coef(m_biv3)[1],
        leaders = leaders,
    )
end

"""
    fit_lineup_gravity_models(lineup_df::DataFrame)

Fit possession-weighted WLS regressions on 5-man lineups testing:
- `M1`: Additive total gravity (`sum_gravity`)
- `M2`: Peak + Weakest-Link + Spread (`max_gravity + min_gravity + gravity_sd`)
- `M3`: Black-Hole / Playmaking-Void interaction (`max_gravity * neg_playmaker_pot_ast`)
- `M4`: Four-Factors channels (`efg_pct`, `ast_pct`, `tm_tov_pct`)
- `M3_obs`: Strictly 100%-observed-gravity lineups (`all_observed == true`) robustness check.
"""
function fit_lineup_gravity_models(lineup_df::DataFrame)
    nrow(lineup_df) >= 20 || throw(ArgumentError("Insufficient 5-man lineups: $(nrow(lineup_df))"))
    df = copy(lineup_df)
    df.w = Float64.(max.(df.poss, 1.0))
    df.season_f = String.(string.(df.season))
    df.max_g_c = df.max_gravity .- mean(df.max_gravity)
    df.min_g_c = df.min_gravity .- mean(df.min_gravity)
    df.sum_g_c = df.sum_gravity .- mean(df.sum_gravity)
    df.sd_g_c = df.gravity_sd .- mean(df.gravity_sd)
    df.neg_past_c = df.neg_playmaker_pot_ast .- mean(df.neg_playmaker_pot_ast)
    df.efg_100 = 100.0 .* df.efg_pct
    df.ast_100 = 100.0 .* df.ast_pct
    df.tov_100 = 100.0 .* df.tm_tov_pct

    has_multi_season = length(unique(df.season)) > 1
    m1 = has_multi_season ?
        lm(@formula(off_rating ~ sum_g_c + season_f), df; wts = df.w) :
        lm(@formula(off_rating ~ sum_g_c), df; wts = df.w)
    m2 = has_multi_season ?
        lm(@formula(off_rating ~ max_g_c + min_g_c + sd_g_c + season_f), df; wts = df.w) :
        lm(@formula(off_rating ~ max_g_c + min_g_c + sd_g_c), df; wts = df.w)
    m3 = has_multi_season ?
        lm(@formula(off_rating ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c + season_f), df; wts = df.w) :
        lm(@formula(off_rating ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c), df; wts = df.w)

    m_efg = has_multi_season ?
        lm(@formula(efg_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c + season_f), df; wts = df.w) :
        lm(@formula(efg_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c), df; wts = df.w)
    m_ast = has_multi_season ?
        lm(@formula(ast_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c + season_f), df; wts = df.w) :
        lm(@formula(ast_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c), df; wts = df.w)
    m_tov = has_multi_season ?
        lm(@formula(tov_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c + season_f), df; wts = df.w) :
        lm(@formula(tov_100 ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c), df; wts = df.w)

    # 100%-observed subset robustness check
    df_obs = df[df.all_observed .== true, :]
    obs_multi = length(unique(df_obs.season)) > 1
    m3_obs = nrow(df_obs) >= 20 ? (
        obs_multi ?
        lm(@formula(off_rating ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c + season_f), df_obs; wts = df_obs.w) :
        lm(@formula(off_rating ~ max_g_c + min_g_c + neg_past_c + max_g_c & neg_past_c), df_obs; wts = df_obs.w)
    ) : nothing

    coefs = vcat(
        _tidy_glm(m1, "M1_Additive", "off_rating"),
        _tidy_glm(m2, "M2_PeakWeakLink", "off_rating"),
        _tidy_glm(m3, "M3_VoidInteraction", "off_rating"),
        _tidy_glm(m_efg, "M4_eFG", "efg_100"),
        _tidy_glm(m_ast, "M4_AST", "ast_100"),
        _tidy_glm(m_tov, "M4_TOV", "tov_100"),
        isnothing(m3_obs) ? DataFrame() : _tidy_glm(m3_obs, "M3_ObservedOnly", "off_rating"),
    )

    # 4-cell archetype summary on lineups: (High Max Gravity vs Other) x (Has Negative Playmaker vs Rim Void vs No Void)
    q75_max = quantile(df.max_gravity, 0.65)
    cells = NamedTuple[]
    for (label, mask) in (
        ("High Gravity + 4v3 Playmaking Void", (df.max_gravity .>= q75_max) .& (df.has_neg_playmaker .== true)),
        ("High Gravity + Rim/Non-Playmaking Void", (df.max_gravity .>= q75_max) .& (df.n_neg_gravity .> 0) .& (df.has_neg_playmaker .== false)),
        ("High Gravity + 5-Out Spacing (No Void)", (df.max_gravity .>= q75_max) .& (df.n_neg_gravity .== 0)),
        ("Balanced / Low Peak Gravity Lineups", df.max_gravity .< q75_max),
    )
        sub = df[mask, :]
        if nrow(sub) > 0
            ws = sub.w
            wsum = sum(ws)
            push!(
                cells,
                (
                    regime = label,
                    n_lineups = nrow(sub),
                    total_poss = wsum,
                    mean_ortg = sum(ws .* sub.off_rating) / wsum,
                    mean_efg = sum(ws .* sub.efg_100) / wsum,
                    mean_ast = sum(ws .* sub.ast_100) / wsum,
                    mean_tov = sum(ws .* sub.tov_100) / wsum,
                    mean_max_grav = sum(ws .* sub.max_gravity) / wsum,
                    mean_min_grav = sum(ws .* sub.min_gravity) / wsum,
                ),
            )
        end
    end

    return (
        data = df,
        n_lineups = nrow(df),
        n_observed_only = nrow(df_obs),
        coefs = coefs,
        r2 = (
            m1 = _wls_r2(df.off_rating, predict(m1, df), df.w),
            m2 = _wls_r2(df.off_rating, predict(m2, df), df.w),
            m3 = _wls_r2(df.off_rating, predict(m3, df), df.w),
            m3_obs = isnothing(m3_obs) ? NaN : _wls_r2(df_obs.off_rating, predict(m3_obs, df_obs), df_obs.w),
        ),
        regime_summary = DataFrame(cells),
    )
end

"""
    fit_game_strategy_models(star_games::DataFrame)

Fit within-player mixed-effects regressions (`(1 | player_id)`) testing whether games
where a high-gravity star is forced into playmaking/passing (`star_ast_to_fga`, low `star_fga_share`)
produce different `team_ortg`, `teammate_efg`, and win probability than high-volume solo
scoring games (`star_fga_share` high, `star_ast_to_fga` low). Also performs a matchup-verified
coverage test (`switches_per_100`, `help_fga_rate`) and a dedicated Stephen Curry split.
"""
function fit_game_strategy_models(star_games::DataFrame)
    nrow(star_games) >= 25 || throw(ArgumentError("Insufficient star games: $(nrow(star_games))"))
    df = copy(star_games)

    σ_fga = max(std(df.star_fga_share), 1e-6)
    σ_ast = max(std(df.star_ast_to_fga), 1e-6)
    σ_ts = max(std(df.star_ts), 1e-6)
    df.z_fga_share = (df.star_fga_share .- mean(df.star_fga_share)) ./ σ_fga
    df.z_ast_to_fga = (df.star_ast_to_fga .- mean(df.star_ast_to_fga)) ./ σ_ast
    df.z_star_ts = (df.star_ts .- mean(df.star_ts)) ./ σ_ts
    df.won_int = Float64.(df.won)
    df.player_f = String.(string.(df.player_id))
    df.season_f = String.(string.(df.season))
    df.teammate_efg_100 = 100.0 .* df.teammate_efg

    multi_season = length(unique(df.season)) > 1
    multi_player = length(unique(df.player_id)) > 1

    m_ortg = multi_player ?
        fit(MixedModel, multi_season ? @formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_star_ts + season_f + (1 | player_f)) : @formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_star_ts + (1 | player_f)), df; progress = false) :
        lm(@formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_star_ts), df)

    m_tm_efg = multi_player ?
        fit(MixedModel, multi_season ? @formula(teammate_efg_100 ~ z_fga_share + z_ast_to_fga + z_star_ts + season_f + (1 | player_f)) : @formula(teammate_efg_100 ~ z_fga_share + z_ast_to_fga + z_star_ts + (1 | player_f)), df; progress = false) :
        lm(@formula(teammate_efg_100 ~ z_fga_share + z_ast_to_fga + z_star_ts), df)

    m_win = glm(
        multi_player ? @formula(won_int ~ z_fga_share + z_ast_to_fga + z_star_ts + player_f) : @formula(won_int ~ z_fga_share + z_ast_to_fga + z_star_ts),
        df,
        Binomial(),
        LogitLink(),
    )

    # Matchup-verified stress subset
    df_mu = df[.!isnan.(df.switches_per_100) .& .!isnan.(df.help_fga_rate), :]
    m_mu = if nrow(df_mu) >= 25 && std(df_mu.switches_per_100) > 1e-6 && std(df_mu.help_fga_rate) > 1e-6
        df_mu = copy(df_mu)
        df_mu.z_sw = (df_mu.switches_per_100 .- mean(df_mu.switches_per_100)) ./ std(df_mu.switches_per_100)
        df_mu.z_help = (df_mu.help_fga_rate .- mean(df_mu.help_fga_rate)) ./ std(df_mu.help_fga_rate)
        length(unique(df_mu.player_id)) > 1 ?
            fit(MixedModel, @formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_sw + z_help + (1 | player_f)), df_mu; progress = false) :
            lm(@formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_sw + z_help), df_mu)
    elseif nrow(df_mu) >= 25 && std(df_mu.switches_per_100) > 1e-6
        df_mu = copy(df_mu)
        df_mu.z_sw = (df_mu.switches_per_100 .- mean(df_mu.switches_per_100)) ./ std(df_mu.switches_per_100)
        length(unique(df_mu.player_id)) > 1 ?
            fit(MixedModel, @formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_sw + (1 | player_f)), df_mu; progress = false) :
            lm(@formula(team_ortg ~ z_fga_share + z_ast_to_fga + z_sw), df_mu)
    else
        nothing
    end

    coefs = vcat(
        multi_player ? _tidy_lmm(m_ortg, "LMM_TeamORtg", "team_ortg") : _tidy_glm(m_ortg, "OLS_TeamORtg", "team_ortg"),
        multi_player ? _tidy_lmm(m_tm_efg, "LMM_TeammateEFG", "teammate_efg_100") : _tidy_glm(m_tm_efg, "OLS_TeammateEFG", "teammate_efg_100"),
        _tidy_glm(m_win, "Logit_Win", "won"),
        isnothing(m_mu) ? DataFrame() : (length(unique(df_mu.player_id)) > 1 ? _tidy_lmm(m_mu, "LMM_MatchupStress", "team_ortg") : _tidy_glm(m_mu, "OLS_MatchupStress", "team_ortg")),
    )

    # Within-player tertile classification: Solo Scoring vs Balanced vs Playmaking/Pass-Out
    df.solo_index = df.z_fga_share .- df.z_ast_to_fga
    q_low = quantile(df.solo_index, 1.0 / 3.0)
    q_high = quantile(df.solo_index, 2.0 / 3.0)
    df.game_regime = String[
        df.solo_index[i] >= q_high ? "Solo Scoring (Single-Cov Proxy)" :
        (df.solo_index[i] <= q_low ? "Pass-Out / Playmaking (Double Proxy)" : "Balanced Coverage")
        for i in 1:nrow(df)
    ]

    regime_tbl = combine(
        groupby(df, :game_regime),
        nrow => :n_games,
        :pts => mean => :mean_star_pts,
        :fga => mean => :mean_star_fga,
        :ast => mean => :mean_star_ast,
        :star_ts => (x -> 100.0 * mean(x)) => :mean_star_ts_pct,
        :teammate_efg_100 => mean => :mean_teammate_efg_pct,
        :team_ortg => mean => :mean_team_ortg,
        :won_int => (x -> 100.0 * mean(x)) => :win_pct,
    )

    # Curry 2025-26 game-level split (by median solo_index within Curry's games)
    curry_df = df[df.player_id .== "201939", :]
    curry_split = if nrow(curry_df) >= 6
        c_med = median(curry_df.solo_index)
        c_copy = copy(curry_df)
        c_copy.curry_regime = String[
            c_copy.solo_index[i] >= c_med ? "High-FGA Solo Scoring" : "High-Assist Pass-Out"
            for i in 1:nrow(c_copy)
        ]
        combine(
            groupby(c_copy, :curry_regime),
            nrow => :n_games,
            :pts => mean => :mean_pts,
            :fga => mean => :mean_fga,
            :ast => mean => :mean_ast,
            :star_ts => (x -> 100.0 * mean(x)) => :mean_ts_pct,
            :teammate_efg_100 => mean => :mean_teammate_efg_pct,
            :team_ortg => mean => :mean_team_ortg,
            :won_int => (x -> 100.0 * mean(x)) => :win_pct,
        )
    else
        DataFrame()
    end

    return (
        data = df,
        coefs = coefs,
        regime_summary = regime_tbl,
        curry_split = curry_split,
        n_games = nrow(df),
        n_stars = length(unique(df.player_id)),
    )
end
