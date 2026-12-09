# Pre-shot Expected Field-Goal Percentage (xFG) model without outcome leakage

"""
    XFGModelResult

Container for the fitted pre-shot expected field-goal percentage (`xFG`) logistic model,
including Brier score, log-loss, decile calibration diagnostics, zone-level fit summary,
and regression coefficient table.
"""
struct XFGModelResult
    model::StatsModels.TableRegressionModel
    brier_score::Float64
    log_loss::Float64
    baseline_brier::Float64
    calibration_table::DataFrame
    zone_summary::DataFrame
    coef_table::DataFrame
    n_obs::Int
end

function _build_xfg_matrix_df(fg_df::DataFrame)::DataFrame
    n = nrow(fg_df)
    margin_clip = Float64[clamp(Float64(fg_df.score_margin[i]), -25.0, 25.0) for i in 1:n]
    dist_c = Float64[(clamp(fg_df.shot_dist[i], 0.0, 40.0) - 12.0) / 10.0 for i in 1:n]
    return DataFrame(
        y = Float64.(fg_df.made),
        is_three = Float64.(fg_df.is_three),
        dist_c = dist_c,
        dist_c_sq = dist_c .^ 2,
        three_x_dist = Float64.(fg_df.is_three) .* dist_c,
        shot_zone = String.(fg_df.shot_zone),
        shot_category = String.(fg_df.shot_category),
        is_home = Float64.(fg_df.is_home),
        margin_c = margin_clip ./ 10.0,
        is_clutch = Float64.(fg_df.is_clutch),
        is_end_of_qtr = Float64.(fg_df.is_end_of_qtr),
        logo_split_logit = Float64.(fg_df.logo_split_logit),
    )
end

"""
    fit_xfg_model!(fg_df::DataFrame) -> XFGModelResult

Fit a pre-shot expected field-goal percentage (`xFG`) logistic model on `fg_df` using
strictly pre-shot observable covariates (shot distance, zone, shot category, 2PT/3PT,
home/away, pre-shot score margin, clutch/end-of-quarter context, and leave-one-game-out
player shooting baseline).

Deliberately excludes outcome-leaking post-shot flags (`is_assisted`, `is_blocked`).
Populates `fg_df.xfg`, `fg_df.xfg_logit`, and `fg_df.resid = made - xfg` in place.
"""
function fit_xfg_model!(fg_df::DataFrame)::XFGModelResult
    nrow(fg_df) >= 20 || throw(ArgumentError("Need at least 20 FG attempts to fit xFG model"))

    mdf = _build_xfg_matrix_df(fg_df)
    n_zones = length(unique(mdf.shot_zone))
    n_cats = length(unique(mdf.shot_category))

    # Construct non-singular formula dynamically for synthetic or partial subsets
    rhs_terms = AbstractTerm[
        Term(:is_three),
        Term(:dist_c),
        Term(:dist_c_sq),
        Term(:three_x_dist),
        Term(:is_home),
        Term(:margin_c),
        Term(:is_clutch),
        Term(:is_end_of_qtr),
        Term(:logo_split_logit),
    ]
    n_zones >= 2 && push!(rhs_terms, Term(:shot_zone))
    n_cats >= 2 && push!(rhs_terms, Term(:shot_category))

    lhs = Term(:y)
    rhs = length(rhs_terms) == 1 ? rhs_terms[1] : sum(rhs_terms)
    fm = lhs ~ rhs

    mod = GLM.glm(fm, mdf, Binomial(), LogitLink())
    preds = Float64[clamp(p, 1e-5, 1.0 - 1e-5) for p in GLM.predict(mod, mdf)]
    logits = Float64[logit(p) for p in preds]
    y_vec = Float64.(fg_df.made)
    resid = y_vec .- preds

    fg_df.xfg = preds
    fg_df.xfg_logit = logits
    fg_df.resid = resid

    brier = mean((y_vec .- preds) .^ 2)
    p_bar = clamp(mean(y_vec), 1e-5, 1.0 - 1e-5)
    base_brier = mean((y_vec .- p_bar) .^ 2)
    ll = -mean(y_vec .* log.(preds) .+ (1.0 .- y_vec) .* log.(1.0 .- preds))

    # Decile calibration table
    n = length(preds)
    ord = sortperm(preds)
    n_bins = min(10, max(2, div(n, 25)))
    cal_rows = NamedTuple[]
    for b in 1:n_bins
        lo = fld((b - 1) * n, n_bins) + 1
        hi = fld(b * n, n_bins)
        lo > hi && continue
        idxs = ord[lo:hi]
        m_obs = mean(y_vec[idxs])
        m_pred = mean(preds[idxs])
        se_obs = sqrt(max(m_obs * (1.0 - m_obs), 1e-8) / length(idxs))
        push!(
            cal_rows,
            (
                decile = b,
                n_shots = length(idxs),
                mean_pred_xfg = m_pred,
                mean_obs_fg = m_obs,
                obs_se = se_obs,
                calib_error = m_obs - m_pred,
            ),
        )
    end
    cal_df = DataFrame(cal_rows)

    # Zone summary
    zone_rows = NamedTuple[]
    for gdf in groupby(fg_df, :shot_zone)
        push!(
            zone_rows,
            (
                shot_zone = String(gdf.shot_zone[1]),
                n_shots = nrow(gdf),
                share = nrow(gdf) / n,
                mean_dist = mean(gdf.shot_dist),
                obs_fg_pct = mean(gdf.made),
                mean_xfg = mean(gdf.xfg),
                mean_resid = mean(gdf.resid),
            ),
        )
    end
    zone_df = DataFrame(zone_rows)
    sort!(zone_df, :n_shots; rev = true)

    ct = coeftable(mod)
    cnames = String.(ct.rownms)
    est = Float64.(ct.cols[1])
    se = Float64.(ct.cols[2])
    zstat = Float64.(ct.cols[3])
    pval = Float64.(ct.cols[4])
    coef_df = DataFrame(
        term = cnames,
        estimate = est,
        std_error = se,
        z_value = zstat,
        p_value = pval,
    )

    return XFGModelResult(mod, brier, ll, base_brier, cal_df, zone_df, coef_df, n)
end
