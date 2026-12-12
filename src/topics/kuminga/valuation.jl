# NBA 2026-27 salary valuation models (Ridge on log Cap% with Duan smearing),
# CBA rookie-scale discount estimation, nearest-neighbor comparables, and Kuminga valuation ladder

struct RidgeSalaryModel
    model_name::String
    features::Vector{Symbol}
    means::Vector{Float64}
    stds::Vector{Float64}
    intercept::Float64
    beta::Vector{Float64}
    smearing::Float64
    sigma_log::Float64
    cap_usd::Float64
end

function _fit_ridge_salary(
    df::AbstractDataFrame,
    features::Vector{Symbol},
    model_name::AbstractString;
    lambda::Float64 = 8.0,
    cap_usd::Float64 = NBA_SALARY_CAP_2027,
)::RidgeSalaryModel
    n = nrow(df)
    p = length(features)
    X_raw = Matrix{Float64}(undef, n, p)
    for (j, f) in enumerate(features)
        X_raw[:, j] = Float64.(df[!, f])
    end
    y = Float64.(df.log_cap_pct)

    means = vec(mean(X_raw; dims = 1))
    stds = vec(std(X_raw; dims = 1))
    stds = Float64[s > 1e-8 ? s : 1.0 for s in stds]

    Z = (X_raw .- means') ./ stds'
    y_bar = mean(y)
    yc = y .- y_bar

    # Closed-form standardized Ridge with unpenalized intercept
    A = Z' * Z + lambda * Matrix{Float64}(I, p, p)
    beta = A \ (Z' * yc)
    intercept = y_bar

    y_hat = intercept .+ Z * beta
    resid = y .- y_hat
    smear = mean(exp.(resid))
    sigma_log = sqrt(sum(resid .^ 2) / max(n - p - 1, 1))

    return RidgeSalaryModel(
        String(model_name),
        features,
        means,
        stds,
        intercept,
        beta,
        smear,
        sigma_log,
        cap_usd,
    )
end

function _predict_ridge_salary(m::RidgeSalaryModel, df::AbstractDataFrame)
    n = nrow(df)
    p = length(m.features)
    X_raw = Matrix{Float64}(undef, n, p)
    for (j, f) in enumerate(m.features)
        X_raw[:, j] = Float64.(df[!, f])
    end
    Z = (X_raw .- m.means') ./ m.stds'
    log_cap_hat = m.intercept .+ Z * m.beta
    cap_pct_hat = clamp.(m.smearing .* exp.(log_cap_hat), 0.004, 0.45)
    sal_m_hat = cap_pct_hat .* (m.cap_usd / 1e6)
    z80 = 1.2815515655446004
    ci80_low_m = clamp.(m.smearing .* exp.(log_cap_hat .- z80 * m.sigma_log), 0.004, 0.45) .* (m.cap_usd / 1e6)
    ci80_high_m = clamp.(m.smearing .* exp.(log_cap_hat .+ z80 * m.sigma_log), 0.004, 0.45) .* (m.cap_usd / 1e6)
    return (
        log_cap_hat = log_cap_hat,
        cap_pct_hat = cap_pct_hat,
        salary_m_hat = sal_m_hat,
        ci80_low_m = ci80_low_m,
        ci80_high_m = ci80_high_m,
    )
end

function _cv_ridge_salary(
    df::AbstractDataFrame,
    features::Vector{Symbol},
    model_name::AbstractString;
    k_folds::Int = 5,
    lambda::Float64 = 8.0,
    cap_usd::Float64 = NBA_SALARY_CAP_2027,
    rng::AbstractRNG = MersenneTwister(2027),
)
    n = nrow(df)
    k = min(k_folds, max(2, n))
    perm = randperm(rng, n)
    oof_log = Vector{Float64}(undef, n)
    oof_sal_m = Vector{Float64}(undef, n)

    for fold in 1:k
        val_idx = perm[fold:k:n]
        tr_mask = trues(n)
        tr_mask[val_idx] .= false
        tr_df = df[tr_mask, :]
        val_df = df[val_idx, :]
        m_fold = _fit_ridge_salary(tr_df, features, model_name; lambda = lambda, cap_usd = cap_usd)
        pr = _predict_ridge_salary(m_fold, val_df)
        oof_log[val_idx] = pr.log_cap_hat
        oof_sal_m[val_idx] = pr.salary_m_hat
    end

    y_log = Float64.(df.log_cap_pct)
    y_sal = Float64.(df.salary_m)
    ss_tot_log = sum((y_log .- mean(y_log)) .^ 2)
    ss_res_log = sum((y_log .- oof_log) .^ 2)
    r2_log_cv = ss_tot_log > 0.0 ? 1.0 - ss_res_log / ss_tot_log : NaN

    ss_tot_sal = sum((y_sal .- mean(y_sal)) .^ 2)
    ss_res_sal = sum((y_sal .- oof_sal_m) .^ 2)
    r2_dollar_cv = ss_tot_sal > 0.0 ? 1.0 - ss_res_sal / ss_tot_sal : NaN
    mae_m_cv = mean(abs.(y_sal .- oof_sal_m))
    rmse_m_cv = sqrt(mean((y_sal .- oof_sal_m) .^ 2))

    full_m = _fit_ridge_salary(df, features, model_name; lambda = lambda, cap_usd = cap_usd)
    return (
        model = full_m,
        k_folds = k,
        r2_log_cv = r2_log_cv,
        r2_dollar_cv = r2_dollar_cv,
        mae_m_cv = mae_m_cv,
        rmse_m_cv = rmse_m_cv,
    )
end

function _build_season_salary_panel(
    data,
    contracts::DataFrame,
    yr::Int;
    min_minutes::Float64,
    min_gp::Int,
    cap_2027::Float64,
)::DataFrame
    pb = filter(r -> r.season == yr && r.season_type == "regular" && r.total_min >= min_minutes && r.gp >= min_gp, data.player_base)
    pa = filter(r -> r.season == yr && r.season_type == "regular", data.player_adv)
    bio = filter(r -> r.season == yr, data.player_bio)

    df = innerjoin(
        pb,
        select(pa, :player_id, :off_rating, :def_rating, :net_rating, :ast_pct, :tm_tov_pct, :efg_pct, :ts_pct, :usg_pct, :pie, :poss),
        on = :player_id,
    )
    df = leftjoin(
        df,
        select(bio, :player_id, :height_inches, :weight_lbs, :draft_year, :draft_round, :draft_number),
        on = :player_id,
    )

    df.name_key = String[normalize_player_name(n) for n in df.player_name]
    c_clean = select(contracts, :name_key, :bref_id, :team_abbreviation => :contract_team, :salary_y1, :salary_y2, :guaranteed, :y2_option)
    unique!(c_clean, :name_key)

    merged = innerjoin(df, c_clean; on = :name_key)
    filter!(r -> r.salary_y1 > 0.0, merged)

    max_gp = max(maximum(merged.gp; init = 1), 1)
    norm_gp_den = yr == 2027 ? Float64(max_gp) : 82.0

    merged.height_in = Float64[ismissing(r.height_inches) || r.height_inches <= 0 ? 78.0 : Float64(r.height_inches) for r in eachrow(merged)]
    merged.draft_yr = Int[ismissing(r.draft_year) ? 0 : Int(r.draft_year) for r in eachrow(merged)]
    merged.draft_rd = Int[ismissing(r.draft_round) ? 0 : Int(r.draft_round) for r in eachrow(merged)]
    merged.is_rookie_scale_bool = (merged.draft_rd .== 1) .& (merged.draft_yr .>= 2023) .& (merged.draft_yr .<= 2026)
    merged.is_rookie_scale = Float64.(merged.is_rookie_scale_bool)

    merged.salary_m = Float64.(merged.salary_y1) ./ 1e6
    merged.cap_pct = clamp.(Float64.(merged.salary_y1) ./ cap_2027, 0.005, 0.45)
    merged.log_cap_pct = log.(merged.cap_pct)

    merged.pts_per36 = 36.0 .* merged.pts ./ max.(merged.total_min, 1.0)
    merged.ast_per36 = 36.0 .* merged.ast ./ max.(merged.total_min, 1.0)
    merged.reb_per36 = 36.0 .* merged.reb ./ max.(merged.total_min, 1.0)
    merged.stl_blk_per36 = 36.0 .* (merged.stl .+ merged.blk) ./ max.(merged.total_min, 1.0)
    merged.fg3a_per36 = 36.0 .* merged.fg3a ./ max.(merged.total_min, 1.0)
    merged.fg3_pct = Float64[r.fg3a > 0 ? r.fg3m / r.fg3a : 0.0 for r in eachrow(merged)]
    merged.tov_pct = Float64.(merged.tm_tov_pct)
    merged.gp_share = clamp.(Float64.(merged.gp) ./ norm_gp_den, 0.0, 1.0)
    merged.age_f = Float64.(merged.age)
    merged.age_sq = (merged.age_f .- 26.0) .^ 2
    merged.is_wing = (merged.height_in .>= 76.0) .& (merged.height_in .<= 82.0)

    return merged
end

"""
    build_salary_modeling_panel(data, contracts; cap_2027=NBA_SALARY_CAP_2027) -> NamedTuple

Join 2025–26 (`panel_2026`, `min >= 400`, `gp >= 20`) and 2026–27 (`panel_2027`, `min >= 200`,
`gp >= 10`) NBA player statistics with 2026–27 official contracts, flagging CBA 1st-round
rookie-scale contracts (`draft_year in 2023:2026`) so free-market veteran pricing is isolated cleanly.
"""
function build_salary_modeling_panel(data, contracts::DataFrame; cap_2027::Float64 = NBA_SALARY_CAP_2027)
    p26 = _build_season_salary_panel(data, contracts, 2026; min_minutes = 400.0, min_gp = 20, cap_2027 = cap_2027)
    p27 = _build_season_salary_panel(data, contracts, 2027; min_minutes = 200.0, min_gp = 10, cap_2027 = cap_2027)
    return (
        panel_2026 = p26,
        panel_2027 = p27,
        n_contracts = nrow(contracts),
        n_matched_2026 = nrow(p26),
        n_vet_2026 = count(!, p26.is_rookie_scale_bool),
        n_matched_2027 = nrow(p27),
        n_vet_2027 = count(!, p27.is_rookie_scale_bool),
    )
end

"""
    fit_salary_valuation_models(panels; k_folds=5, lambda=8.0, cap_2027=NBA_SALARY_CAP_2027, rng=MersenneTwister(2027)) -> NamedTuple

Fit and 5-fold cross-validate Ridge salary valuation models on `log(Cap%)` with Duan smearing
retransformation across:
1. `vet_2026`: 2025–26 veteran production pricing 2026–27 contracts (primary market benchmark),
2. `vet_2027`: 2026–27 live veteran production pricing 2026–27 contracts,
3. `full_league_2026`: all 2025–26 players controlling for CBA rookie-scale contracts.
"""
function fit_salary_valuation_models(
    panels;
    k_folds::Int = 5,
    lambda::Float64 = 8.0,
    cap_2027::Float64 = NBA_SALARY_CAP_2027,
    rng::AbstractRNG = MersenneTwister(2027),
)
    f_vet26 = [:mpg, :gp_share, :pts_per36, :ast_per36, :reb_per36, :ts_pct, :usg_pct, :pie, :net_rating, :fg3a_per36, :age_f, :age_sq, :height_in]
    f_vet27 = [:mpg, :pts_per36, :ast_per36, :reb_per36, :ts_pct, :usg_pct, :pie, :net_rating, :def_rating, :fg3a_per36, :tov_pct, :age_f, :age_sq]
    f_full26 = vcat(f_vet26, [:is_rookie_scale])

    vet26_df = filter(r -> !r.is_rookie_scale_bool, panels.panel_2026)
    vet27_df = filter(r -> !r.is_rookie_scale_bool, panels.panel_2027)
    full26_df = panels.panel_2026

    cv_v26 = _cv_ridge_salary(vet26_df, f_vet26, "Vet_2026_Pricing"; k_folds = k_folds, lambda = lambda, cap_usd = cap_2027, rng = rng)
    cv_v27 = _cv_ridge_salary(vet27_df, f_vet27, "Vet_2027_Live"; k_folds = k_folds, lambda = lambda, cap_usd = cap_2027, rng = rng)
    cv_full = _cv_ridge_salary(full26_df, f_full26, "Full_2026_RookieCtrl"; k_folds = k_folds, lambda = lambda, cap_usd = cap_2027, rng = rng)

    cv_summary = DataFrame(
        model = [cv_v26.model.model_name, cv_v27.model.model_name, cv_full.model.model_name],
        n_players = [nrow(vet26_df), nrow(vet27_df), nrow(full26_df)],
        k_folds = [cv_v26.k_folds, cv_v27.k_folds, cv_full.k_folds],
        r2_log_cv = [cv_v26.r2_log_cv, cv_v27.r2_log_cv, cv_full.r2_log_cv],
        r2_dollar_cv = [cv_v26.r2_dollar_cv, cv_v27.r2_dollar_cv, cv_full.r2_dollar_cv],
        mae_m_cv = [cv_v26.mae_m_cv, cv_v27.mae_m_cv, cv_full.mae_m_cv],
        rmse_m_cv = [cv_v26.rmse_m_cv, cv_v27.rmse_m_cv, cv_full.rmse_m_cv],
        sigma_log = [cv_v26.model.sigma_log, cv_v27.model.sigma_log, cv_full.model.sigma_log],
        smearing_factor = [cv_v26.model.smearing, cv_v27.model.smearing, cv_full.model.smearing],
    )

    # Feature weights table (standardized beta)
    w_rows = NamedTuple[]
    for m in (cv_v26.model, cv_v27.model)
        for (f, b) in zip(m.features, m.beta)
            push!(w_rows, (model = m.model_name, feature = String(f), std_beta = b, abs_beta = abs(b)))
        end
    end
    weights_df = DataFrame(w_rows)
    sort!(weights_df, [:model, :abs_beta]; rev = [false, true])

    # Rookie-scale CBA discount from unstandardized coefficient on is_rookie_scale
    rk_idx = findfirst(==(:is_rookie_scale), cv_full.model.features)
    rk_log_coef = cv_full.model.beta[rk_idx] / cv_full.model.stds[rk_idx]
    rk_discount_pct = 1.0 - exp(rk_log_coef)

    # Predictions on 2026 & 2027 veterans
    function build_pred_df(df_sub, mod)
        pr = _predict_ridge_salary(mod, df_sub)
        out = DataFrame(
            player_id = String.(df_sub.player_id),
            player_name = String.(df_sub.player_name),
            team_abbreviation = String.(df_sub.team_abbreviation),
            age = Int.(df_sub.age),
            mpg = Float64.(df_sub.mpg),
            pts_per36 = Float64.(df_sub.pts_per36),
            usg_pct = Float64.(df_sub.usg_pct),
            ts_pct = Float64.(df_sub.ts_pct),
            pie = Float64.(df_sub.pie),
            net_rating = Float64.(df_sub.net_rating),
            actual_salary_m = Float64.(df_sub.salary_m),
            actual_cap_pct = Float64.(df_sub.cap_pct),
            pred_salary_m = pr.salary_m_hat,
            pred_cap_pct = pr.cap_pct_hat,
            ci80_low_m = pr.ci80_low_m,
            ci80_high_m = pr.ci80_high_m,
            surplus_m = pr.salary_m_hat .- Float64.(df_sub.salary_m),
            is_kuminga = df_sub.player_id .== KUMINGA_PLAYER_ID,
        )
        sort!(out, :surplus_m; rev = true)
        return out
    end

    pred26 = build_pred_df(vet26_df, cv_v26.model)
    pred27 = build_pred_df(vet27_df, cv_v27.model)

    return (
        cv_summary = cv_summary,
        feature_weights = weights_df,
        rookie_discount = (
            coef_log = rk_log_coef,
            discount_pct = rk_discount_pct,
            r2_log_cv = cv_full.r2_log_cv,
            n_all = nrow(full26_df),
        ),
        predictions_2026 = pred26,
        predictions_2027 = pred27,
        models_raw = (vet_2026 = cv_v26.model, vet_2027 = cv_v27.model, full_2026 = cv_full.model),
    )
end

"""
    find_salary_comparables(panel_2027; player_id=KUMINGA_PLAYER_ID, k=12) -> NamedTuple

Identify the `k` closest non-rookie-scale veteran wing/forward comparables in `2026–27`
using weighted standardized Euclidean distance over role, volume, efficiency, and age.
"""
function find_salary_comparables(panel_2027::DataFrame; player_id::AbstractString = KUMINGA_PLAYER_ID, k::Int = 12)
    target_df = filter(r -> r.player_id == player_id, panel_2027)
    nrow(target_df) > 0 || throw(ArgumentError("Target player_id '$player_id' not found in 2026–27 salary panel."))
    tgt = target_df[1, :]

    pool = filter(
        r -> !r.is_rookie_scale_bool && r.player_id != player_id && r.mpg >= 20.0 &&
             21 <= r.age <= 30 && 75.0 <= r.height_in <= 83.0,
        panel_2027,
    )
    if nrow(pool) < k
        pool = filter(r -> !r.is_rookie_scale_bool && r.player_id != player_id && r.mpg >= 16.0, panel_2027)
    end

    cols = [:mpg, :pts_per36, :reb_per36, :ast_per36, :usg_pct, :ts_pct, :fg3_pct, :pie, :net_rating, :age_f]
    wts = [1.5, 1.4, 0.8, 0.8, 1.4, 1.3, 0.8, 1.4, 0.7, 1.0]

    X = Matrix{Float64}(undef, nrow(pool), length(cols))
    t_vec = Vector{Float64}(undef, length(cols))
    for (j, c) in enumerate(cols)
        X[:, j] = Float64.(pool[!, c])
        t_vec[j] = Float64(tgt[c])
    end

    stds = vec(std(X; dims = 1))
    stds = Float64[s > 1e-8 ? s : 1.0 for s in stds]
    dists = Float64[
        sqrt(sum(wts[j] * ((X[i, j] - t_vec[j]) / stds[j])^2 for j in eachindex(cols)))
        for i in 1:nrow(pool)
    ]

    comps = DataFrame(
        player_id = String.(pool.player_id),
        player_name = String.(pool.player_name),
        team_abbreviation = String.(pool.team_abbreviation),
        age = Int.(pool.age),
        height_in = Float64.(pool.height_in),
        mpg = Float64.(pool.mpg),
        ppg = Float64[r.pts / max(r.gp, 1) for r in eachrow(pool)],
        pts_per36 = Float64.(pool.pts_per36),
        usg_pct = Float64.(pool.usg_pct),
        ts_pct = Float64.(pool.ts_pct),
        fg3_pct = Float64.(pool.fg3_pct),
        pie = Float64.(pool.pie),
        net_rating = Float64.(pool.net_rating),
        salary_m = Float64.(pool.salary_m),
        cap_pct = Float64.(pool.cap_pct),
        y2_salary_m = Float64.(pool.salary_y2) ./ 1e6,
        distance = dists,
    )
    sort!(comps, :distance)
    top_k = first(comps, min(k, nrow(comps)))

    sals = sort(top_k.salary_m)
    return (
        comparables = top_k,
        n_pool = nrow(pool),
        median_salary_m = median(sals),
        mean_salary_m = mean(sals),
        q25_salary_m = quantile(sals, 0.25),
        q75_salary_m = quantile(sals, 0.75),
        median_cap_pct = median(top_k.cap_pct),
    )
end

"""
    evaluate_kuminga_valuations(models, comps, stints, panels; cap_2027=NBA_SALARY_CAP_2027) -> DataFrame

Score Kuminga's fair market salary (`\$M`, `% of cap`, `80% prediction interval`, and Surplus
Value vs. his actual `\$6.064M` 2026–27 salary) across four career/counterfactual profiles:
1. `2023–24 GSW Breakout (Peak Efficiency)`,
2. `2024–25 GSW Over-Usage Dip`,
3. `2026–27 MIN Current Production (Actual)` — evaluated by both `Vet_2026_Pricing`,
   `Vet_2027_Live`, `Comp Median`, and their Triangulated Consensus,
4. `2026–27 MIN Ceiling (Finishing Reversion to Expected SQ)`.
"""
function evaluate_kuminga_valuations(
    models,
    comps,
    stints::DataFrame,
    panels;
    cap_2027::Float64 = NBA_SALARY_CAP_2027,
)::DataFrame
    m26 = models.models_raw.vet_2026
    m27 = models.models_raw.vet_2027
    actual_sal_m = 6.064
    atl_opt_m = 24.30
    gsw_ask_m = 30.00

    k27_row = filter(r -> r.player_id == KUMINGA_PLAYER_ID, panels.panel_2027)
    k26_row = filter(r -> r.player_id == KUMINGA_PLAYER_ID, panels.panel_2026)

    function row_from_stint(stint_lbl, age_val, gp_share_val, height_val)
        s = filter(r -> r.stint_label == stint_lbl, stints)
        nrow(s) > 0 || return nothing
        r = s[1, :]
        return DataFrame(
            mpg = [r.mpg],
            gp_share = [gp_share_val],
            pts_per36 = [r.pts_per36],
            ast_per36 = [r.ast_per36],
            reb_per36 = [r.reb_per36],
            ts_pct = [r.ts_pct],
            usg_pct = [r.usg_pct],
            pie = [r.pie],
            net_rating = [r.net_rating],
            def_rating = [r.def_rating],
            fg3a_per36 = [r.fg3a_per36],
            tov_pct = [r.tov_pct],
            age_f = [Float64(age_val)],
            age_sq = [(Float64(age_val) - 26.0)^2],
            height_in = [Float64(height_val)],
        )
    end

    rows = NamedTuple[]
    function add_eval!(scenario, method, pr; is_consensus = false)
        fmv = pr.salary_m_hat[1]
        push!(
            rows,
            (
                scenario = scenario,
                method = method,
                is_consensus = is_consensus,
                fair_salary_m = fmv,
                cap_pct = pr.cap_pct_hat[1],
                ci80_low_m = pr.ci80_low_m[1],
                ci80_high_m = pr.ci80_high_m[1],
                actual_salary_m = actual_sal_m,
                surplus_m = fmv - actual_sal_m,
                vs_atl_option_m = fmv - atl_opt_m,
                vs_gsw_ask_m = fmv - gsw_ask_m,
            ),
        )
    end

    # 1. 2023-24 GSW Breakout (74 GP -> gp_share = 74/82)
    df24 = row_from_stint("2023-24 GSW", 21.0, 74.0 / 82.0, 79.0)
    if !isnothing(df24)
        add_eval!("1. 2023-24 GSW Breakout", "Vet_2026_Pricing", _predict_ridge_salary(m26, df24); is_consensus = true)
    end

    # 2. 2024-25 GSW Over-Usage Dip (47 GP -> gp_share = 47/82)
    df25 = row_from_stint("2024-25 GSW", 22.0, 47.0 / 82.0, 79.0)
    if !isnothing(df25)
        add_eval!("2. 2024-25 GSW Over-Usage Dip", "Vet_2026_Pricing", _predict_ridge_salary(m26, df25); is_consensus = true)
    end

    # 3. 2025-26 Combined (GSW+ATL) pre-FA market baseline
    if nrow(k26_row) > 0
        add_eval!("2b. 2025-26 Combined (Pre-FA)", "Vet_2026_Pricing", _predict_ridge_salary(m26, k26_row[1:1, :]); is_consensus = false)
    end

    # 4. 2026-27 MIN Current Production (Actual)
    if nrow(k27_row) > 0
        df27_actual = copy(k27_row[1:1, :])
        pr_a = _predict_ridge_salary(m26, df27_actual)
        pr_b = _predict_ridge_salary(m27, df27_actual)
        add_eval!("3. 2026-27 MIN Current (Actual)", "Vet_2026_Pricing", pr_a)
        add_eval!("3. 2026-27 MIN Current (Actual)", "Vet_2027_Live", pr_b)
        push!(
            rows,
            (
                scenario = "3. 2026-27 MIN Current (Actual)",
                method = "Comp_Median_12",
                is_consensus = false,
                fair_salary_m = comps.median_salary_m,
                cap_pct = comps.median_cap_pct,
                ci80_low_m = comps.q25_salary_m,
                ci80_high_m = comps.q75_salary_m,
                actual_salary_m = actual_sal_m,
                surplus_m = comps.median_salary_m - actual_sal_m,
                vs_atl_option_m = comps.median_salary_m - atl_opt_m,
                vs_gsw_ask_m = comps.median_salary_m - gsw_ask_m,
            ),
        )
        cons_m = (pr_a.salary_m_hat[1] + pr_b.salary_m_hat[1] + comps.median_salary_m) / 3.0
        cons_lo = min(pr_a.ci80_low_m[1], pr_b.ci80_low_m[1], comps.q25_salary_m)
        cons_hi = max(pr_a.ci80_high_m[1], pr_b.ci80_high_m[1], comps.q75_salary_m)
        push!(
            rows,
            (
                scenario = "3. 2026-27 MIN Current (Actual)",
                method = "Triangulated_Consensus",
                is_consensus = true,
                fair_salary_m = cons_m,
                cap_pct = cons_m * 1e6 / cap_2027,
                ci80_low_m = cons_lo,
                ci80_high_m = cons_hi,
                actual_salary_m = actual_sal_m,
                surplus_m = cons_m - actual_sal_m,
                vs_atl_option_m = cons_m - atl_opt_m,
                vs_gsw_ask_m = cons_m - gsw_ask_m,
            ),
        )

        # 5. 2026-27 MIN Ceiling (if 2PT finishing reverts from 47.9% to 59.4% Expected SQ: +38.8 pts in 765 min)
        df27_ceil = copy(df27_actual)
        df27_ceil.ts_pct .= 0.580
        df27_ceil.pie .= 0.105
        df27_ceil.pts_per36 .= df27_actual.pts_per36 .+ 1.83
        df27_ceil.net_rating .= df27_actual.net_rating .+ 2.5
        pr_ca = _predict_ridge_salary(m26, df27_ceil)
        pr_cb = _predict_ridge_salary(m27, df27_ceil)
        add_eval!("4. 2026-27 MIN Ceiling (SQ Reversion)", "Vet_2026_Pricing", pr_ca)
        add_eval!("4. 2026-27 MIN Ceiling (SQ Reversion)", "Vet_2027_Live", pr_cb)
        ceil_cons = 0.5 * (pr_ca.salary_m_hat[1] + pr_cb.salary_m_hat[1])
        push!(
            rows,
            (
                scenario = "4. 2026-27 MIN Ceiling (SQ Reversion)",
                method = "Model_Consensus",
                is_consensus = true,
                fair_salary_m = ceil_cons,
                cap_pct = ceil_cons * 1e6 / cap_2027,
                ci80_low_m = 0.5 * (pr_ca.ci80_low_m[1] + pr_cb.ci80_low_m[1]),
                ci80_high_m = 0.5 * (pr_ca.ci80_high_m[1] + pr_cb.ci80_high_m[1]),
                actual_salary_m = actual_sal_m,
                surplus_m = ceil_cons - actual_sal_m,
                vs_atl_option_m = ceil_cons - atl_opt_m,
                vs_gsw_ask_m = ceil_cons - gsw_ask_m,
            ),
        )
    end

    return DataFrame(rows)
end
