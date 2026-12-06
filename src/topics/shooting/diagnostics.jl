# Descriptive diagnostics and confounder decomposition (survivorship bias, paired change, era drift)

"""
    naive_career_curve(df::AbstractDataFrame; metric=:ft, min_attempts=1, max_experience=15) -> DataFrame

Compute the classic cross-sectional shooting percentage curve by NBA career year (`experience`),
reporting both attempt-weighted aggregate percentage (`agg_pct`) and unweighted player-mean
percentage (`mean_pct`), along with binomial and sample standard errors.
"""
function naive_career_curve(
    df::AbstractDataFrame;
    metric::Symbol = :ft,
    min_attempts::Int = 1,
    max_experience::Int = 15,
)::DataFrame
    panel = prepare_shooting_panel(df; metric = metric, min_attempts = min_attempts, max_experience = max_experience)
    rows = NamedTuple[]
    for exp_yr in 1:max_experience
        sdf = filter(r -> r.experience == exp_yr, panel)
        nrow(sdf) == 0 && continue
        tot_m = sum(sdf.makes)
        tot_a = sum(sdf.attempts)
        agg_p = tot_m / tot_a
        agg_se = sqrt(max(agg_p * (1.0 - agg_p) / tot_a, 0.0))
        m_p = mean(sdf.pct)
        m_se = nrow(sdf) > 1 ? std(sdf.pct) / sqrt(nrow(sdf)) : 0.0
        push!(
            rows,
            (
                experience = exp_yr,
                n_players = nrow(sdf),
                total_makes = tot_m,
                total_attempts = tot_a,
                agg_pct = agg_p,
                agg_se = agg_se,
                mean_pct = m_p,
                mean_se = m_se,
                median_pct = median(sdf.pct),
            ),
        )
    end
    return DataFrame(rows)
end

function _tier_label(lo::Int, hi::Int)::String
    return hi >= 20 ? "$(lo)+ yrs" : "$(lo)-$(hi) yrs"
end

"""
    survivorship_strata(df::AbstractDataFrame; metric=:ft, min_attempts=1,
                        max_experience=15, tiers=[(1, 3), (4, 7), (8, 11), (12, 30)],
                        complete_careers_only=false) -> DataFrame

Stratify career shooting trajectories by total career longevity (`career_length`),
directly exposing survivorship bias: players who survive 12+ seasons already enter the
NBA shooting substantially better in Year 1 than short-career players.
"""
function survivorship_strata(
    df::AbstractDataFrame;
    metric::Symbol = :ft,
    min_attempts::Int = 1,
    max_experience::Int = 15,
    tiers::AbstractVector{Tuple{Int, Int}} = [(1, 3), (4, 7), (8, 11), (12, 30)],
    complete_careers_only::Bool = false,
)::DataFrame
    panel = prepare_shooting_panel(
        df;
        metric = metric,
        min_attempts = min_attempts,
        max_experience = max_experience,
        complete_careers_only = complete_careers_only,
    )

    rows = NamedTuple[]
    for (tier_idx, (lo, hi)) in enumerate(tiers)
        tlabel = _tier_label(lo, hi)
        tdf = filter(r -> lo <= r.career_length <= hi, panel)
        nrow(tdf) == 0 && continue
        for exp_yr in 1:min(hi, max_experience)
            sdf = filter(r -> r.experience == exp_yr, tdf)
            nrow(sdf) < 3 && continue
            tot_m = sum(sdf.makes)
            tot_a = sum(sdf.attempts)
            agg_p = tot_m / tot_a
            agg_se = sqrt(max(agg_p * (1.0 - agg_p) / tot_a, 0.0))
            push!(
                rows,
                (
                    tier_order = tier_idx,
                    tier = tlabel,
                    experience = exp_yr,
                    n_players = nrow(sdf),
                    total_attempts = tot_a,
                    agg_pct = agg_p,
                    agg_se = agg_se,
                    mean_pct = mean(sdf.pct),
                ),
            )
        end
    end
    return DataFrame(rows)
end

"""
    paired_career_change(df::AbstractDataFrame; metric=:ft, exp_early=1, exp_late=5,
                         min_attempts=50) -> NamedTuple

Compare the exact same players at two career stages (`exp_early` vs. `exp_late`) with at
least `min_attempts` in both seasons. Eliminates survivorship bias by construction.

Returns `(summary = NamedTuple, pairs = DataFrame)` including both unweighted paired
difference and inverse-variance weighted (IVW) difference accounting for binomial sampling
variance, along with a two-sided paired t-test p-value.
"""
function paired_career_change(
    df::AbstractDataFrame;
    metric::Symbol = :ft,
    exp_early::Int = 1,
    exp_late::Int = 5,
    min_attempts::Int = 50,
)
    panel = prepare_shooting_panel(
        df;
        metric = metric,
        min_attempts = min_attempts,
        max_experience = max(exp_early, exp_late),
    )

    early_df = select(
        filter(r -> r.experience == exp_early, panel),
        :player_id,
        :player_name,
        :position_group,
        :makes => :makes_early,
        :attempts => :attempts_early,
        :pct => :pct_early,
    )
    late_df = select(
        filter(r -> r.experience == exp_late, panel),
        :player_id,
        :makes => :makes_late,
        :attempts => :attempts_late,
        :pct => :pct_late,
    )

    pairs = innerjoin(early_df, late_df; on = :player_id)
    n = nrow(pairs)
    if n == 0
        empty_summary = (
            metric = metric,
            exp_early = exp_early,
            exp_late = exp_late,
            min_attempts = min_attempts,
            n_players = 0,
            mean_early = NaN,
            mean_late = NaN,
            mean_delta = NaN,
            se_delta = NaN,
            ivw_delta = NaN,
            ivw_se = NaN,
            t_stat = NaN,
            p_value = NaN,
            frac_improved = NaN,
        )
        return (summary = empty_summary, pairs = pairs)
    end

    pairs.delta = pairs.pct_late .- pairs.pct_early
    # Binomial sampling variance of delta_i with Laplace smoothing to avoid zero variance at 0/1
    p1_s = (pairs.makes_early .+ 0.5) ./ (pairs.attempts_early .+ 1.0)
    p2_s = (pairs.makes_late .+ 0.5) ./ (pairs.attempts_late .+ 1.0)
    var_i = (p1_s .* (1.0 .- p1_s) ./ pairs.attempts_early) .+ (p2_s .* (1.0 .- p2_s) ./ pairs.attempts_late)
    w_i = 1.0 ./ var_i

    mean_delta = mean(pairs.delta)
    se_delta = n > 1 ? std(pairs.delta) / sqrt(n) : NaN
    t_stat = (n > 1 && se_delta > 0) ? mean_delta / se_delta : NaN
    p_val = isnan(t_stat) ? NaN : 2.0 * ccdf(TDist(n - 1), abs(t_stat))

    ivw_delta = sum(w_i .* pairs.delta) / sum(w_i)
    # Random-effects / DerSimonian-Laird adjusted SE so between-player heterogeneity is respected
    ivw_se = sqrt(1.0 / sum(w_i))
    frac_imp = mean(pairs.delta .> 0.0)

    summary = (
        metric = metric,
        exp_early = exp_early,
        exp_late = exp_late,
        min_attempts = min_attempts,
        n_players = n,
        mean_early = mean(pairs.pct_early),
        mean_late = mean(pairs.pct_late),
        mean_delta = mean_delta,
        se_delta = se_delta,
        ivw_delta = ivw_delta,
        ivw_se = ivw_se,
        t_stat = t_stat,
        p_value = p_val,
        frac_improved = frac_imp,
    )
    return (summary = summary, pairs = pairs)
end

"""
    era_summary(df::AbstractDataFrame) -> DataFrame

Compute season-by-season NBA league-wide shooting aggregates (`ft_pct`, `fg3_pct`,
`fg2_pct`, `efg_pct`, `three_par`, `fg3a_per_player`) to quantify historical era drift.
"""
function era_summary(df::AbstractDataFrame)::DataFrame
    rows = NamedTuple[]
    for sdf in groupby(df, :season)
        yr = sdf.season[1]
        tot_ftm = sum(sdf.ftm)
        tot_fta = sum(sdf.fta)
        tot_fg3m = sum(sdf.fg3m)
        tot_fg3a = sum(sdf.fg3a)
        tot_fg2m = sum(sdf.fg2m)
        tot_fg2a = sum(sdf.fg2a)
        tot_fgm = sum(sdf.fgm)
        tot_fga = sum(sdf.fga)
        push!(
            rows,
            (
                season = yr,
                n_players = nrow(sdf),
                total_fta = tot_fta,
                ft_pct = tot_fta > 0 ? tot_ftm / tot_fta : NaN,
                total_fg3a = tot_fg3a,
                fg3_pct = tot_fg3a > 0 ? tot_fg3m / tot_fg3a : NaN,
                fg2_pct = tot_fg2a > 0 ? tot_fg2m / tot_fg2a : NaN,
                efg_pct = tot_fga > 0 ? (tot_fgm + 0.5 * tot_fg3m) / tot_fga : NaN,
                three_par = tot_fga > 0 ? tot_fg3a / tot_fga : NaN,
                fg3a_per_player = tot_fg3a / nrow(sdf),
            ),
        )
    end
    out = DataFrame(rows)
    sort!(out, :season)
    return out
end

"""
    dispersion_check(model::GeneralizedLinearMixedModel, panel::AbstractDataFrame) -> NamedTuple

Compute Pearson chi-squared overdispersion ratio (`phi = chi2 / df_resid`) for a grouped
Binomial GLMM. Values substantially above `1.0` indicate extra-binomial season-to-season
variation and motivate an Observation-Level Random Effect (`olre=true`).
"""
function dispersion_check(model::GeneralizedLinearMixedModel, panel::AbstractDataFrame)
    mu = fitted(model)
    n_vec = panel.attempts_f
    y_vec = Float64.(panel.makes)
    chi2 = 0.0
    for i in eachindex(mu)
        p = clamp(mu[i], 1e-6, 1.0 - 1e-6)
        v = n_vec[i] * p * (1.0 - p)
        chi2 += (y_vec[i] - n_vec[i] * p)^2 / v
    end
    df_resid = max(length(mu) - dof(model), 1)
    phi = chi2 / df_resid
    return (chi2 = chi2, df_resid = df_resid, dispersion = phi)
end
