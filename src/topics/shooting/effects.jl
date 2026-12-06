# Translating log-odds GLMM estimates into basketball probability-scale trajectories & BLUPs

function _coef_index(cnames::AbstractVector{<:AbstractString}, target::AbstractString)
    return findfirst(==(target), cnames)
end

function _grand_intercept(model::GeneralizedLinearMixedModel)::Float64
    beta = Float64.(fixef(model))
    cnames = String.(coefnames(model))
    idx0 = _coef_index(cnames, "(Intercept)")
    b0 = isnothing(idx0) ? 0.0 : beta[idx0]
    season_idxs = [i for (i, nm) in enumerate(cnames) if startswith(nm, "season_id:")]
    if !isempty(season_idxs)
        b0 += sum(beta[si] for si in season_idxs) / (length(season_idxs) + 1)
    end
    return b0
end

function _exp_contrast_vector(
    cnames::AbstractVector{<:AbstractString},
    shape::Symbol,
    exp_yr::Int;
    include_intercept::Bool = false,
)::Vector{Float64}
    x = zeros(Float64, length(cnames))
    if include_intercept
        idx0 = _coef_index(cnames, "(Intercept)")
        !isnothing(idx0) && (x[idx0] = 1.0)
        # If fixed season indicators are present, average equally over all seasons
        season_idxs = [i for (i, nm) in enumerate(cnames) if startswith(nm, "season_id:")]
        if !isempty(season_idxs)
            w_s = 1.0 / (length(season_idxs) + 1)
            for si in season_idxs
                x[si] = w_s
            end
        end
    end
    if shape == :log
        idx = _coef_index(cnames, "log_exp")
        !isnothing(idx) && (x[idx] = log(Float64(exp_yr)))
    elseif shape == :linear
        idx = _coef_index(cnames, "exp_c")
        !isnothing(idx) && (x[idx] = Float64(exp_yr - 1))
    elseif shape == :quadratic
        idx1 = _coef_index(cnames, "exp_c")
        idx2 = _coef_index(cnames, "exp_sq")
        !isnothing(idx1) && (x[idx1] = Float64(exp_yr - 1))
        !isnothing(idx2) && (x[idx2] = Float64(exp_yr - 1)^2)
    elseif shape == :factor
        if exp_yr > 1
            tag = "Y" * lpad(exp_yr, 2, '0')
            idx = findfirst(nm -> occursin("exp_factor", nm) && occursin(tag, nm), cnames)
            !isnothing(idx) && (x[idx] = 1.0)
        end
    end
    return x
end

"""
    fixed_effects_table(res::ShootingModelResult; level=0.95) -> DataFrame

Return a tidy fixed-effects coefficient table with estimate, standard error, z-value,
two-sided p-value, and odds ratio (`exp(estimate)`) with confidence bounds.
"""
function fixed_effects_table(res::ShootingModelResult; level::Float64 = 0.95)::DataFrame
    ct = coeftable(res.model)
    zcrit = quantile(Normal(), 0.5 + level / 2.0)
    names_col = String.(ct.rownms)
    est = Float64.(ct.cols[1])
    se = Float64.(ct.cols[2])
    zval = Float64.(ct.cols[3])
    pval = Float64.(ct.cols[4])
    return DataFrame(
        term = names_col,
        estimate = est,
        se = se,
        z = zval,
        p_value = pval,
        odds_ratio = exp.(est),
        or_lower = exp.(est .- zcrit .* se),
        or_upper = exp.(est .+ zcrit .* se),
    )
end

"""
    random_effects_summary(res::ShootingModelResult) -> NamedTuple

Extract player-level random-effect standard deviations (`sigma_intercept`, `sigma_slope`)
and intercept-slope correlation (`rho_intercept_slope`), plus season era SD (`sigma_season`)
and observation-level dispersion SD (`sigma_olre`) when present.
"""
function random_effects_summary(res::ShootingModelResult)
    vc = VarCorr(res.model)
    sigma_int = NaN
    sigma_slope = NaN
    rho_int_slope = NaN
    sigma_season = NaN
    sigma_olre = NaN

    for (gname, gvc) in pairs(vc.σρ)
        s = gvc.σ
        if gname == :player_id
            sigma_int = length(s) >= 1 ? Float64(s[1]) : NaN
            if length(s) >= 2
                sigma_slope = Float64(s[2])
                if hasproperty(gvc, :ρ) && !isempty(gvc.ρ)
                    rho_int_slope = Float64(first(gvc.ρ))
                end
            end
        elseif gname == :season_id
            sigma_season = length(s) >= 1 ? Float64(s[1]) : NaN
        elseif gname == :obs_id
            sigma_olre = length(s) >= 1 ? Float64(s[1]) : NaN
        end
    end

    return (
        sigma_intercept = sigma_int,
        sigma_slope = sigma_slope,
        rho_intercept_slope = rho_int_slope,
        sigma_season = sigma_season,
        sigma_olre = sigma_olre,
    )
end

"""
    marginal_trajectory(res::ShootingModelResult; experiences=1:15,
                        baseline_probs=[0.65, 0.75, 0.85], level=0.95) -> DataFrame

Translate fitted log-odds experience effects into interpretable shooting percentage
trajectories across `experiences` for:
1. Representative Year-1 rookie baseline shooters (`baseline_probs`), where confidence
   intervals reflect uncertainty in the within-player experience progression from Year 1.
2. `"Population Avg"` (using the fitted model intercept and full covariance matrix).
"""
function marginal_trajectory(
    res::ShootingModelResult;
    experiences::AbstractVector{<:Integer} = 1:15,
    baseline_probs::AbstractVector{<:Real} = [0.65, 0.75, 0.85],
    level::Float64 = 0.95,
)::DataFrame
    beta = Float64.(fixef(res.model))
    V = Matrix{Float64}(vcov(res.model))
    cnames = String.(coefnames(res.model))
    zcrit = quantile(Normal(), 0.5 + level / 2.0)

    x_ref = _exp_contrast_vector(cnames, res.shape, 1; include_intercept = false)
    rows = NamedTuple[]

    # 1. Population-average trajectory (intercept + experience effect)
    for e in experiences
        e_int = Int(e)
        x_full = _exp_contrast_vector(cnames, res.shape, e_int; include_intercept = true)
        x_full_ref = _exp_contrast_vector(cnames, res.shape, 1; include_intercept = true)
        eta = dot(x_full, beta)
        eta_ref = dot(x_full_ref, beta)
        se = sqrt(max(dot(x_full, V * x_full), 0.0))
        p_hat = logistic(eta)
        p_ref = logistic(eta_ref)
        push!(
            rows,
            (
                baseline_label = "Population Avg",
                baseline_prob = p_ref,
                experience = e_int,
                prob = p_hat,
                lower = logistic(eta - zcrit * se),
                upper = logistic(eta + zcrit * se),
                delta_pp = 100.0 * (p_hat - p_ref),
            ),
        )
    end

    # 2. Anchored Year-1 baseline tiers
    for p0 in baseline_probs
        p0_f = Float64(p0)
        eta0 = logit(p0_f)
        lbl = string(round(Int, 100 * p0_f), "% Rookie")
        for e in experiences
            e_int = Int(e)
            dx = _exp_contrast_vector(cnames, res.shape, e_int; include_intercept = false) .- x_ref
            d_eta = dot(dx, beta)
            se = sqrt(max(dot(dx, V * dx), 0.0))
            p_hat = logistic(eta0 + d_eta)
            p_lo = logistic(eta0 + d_eta - zcrit * se)
            p_hi = logistic(eta0 + d_eta + zcrit * se)
            push!(
                rows,
                (
                    baseline_label = lbl,
                    baseline_prob = p0_f,
                    experience = e_int,
                    prob = p_hat,
                    lower = p_lo,
                    upper = p_hi,
                    delta_pp = 100.0 * (p_hat - p0_f),
                ),
            )
        end
    end

    return DataFrame(rows)
end

"""
    position_trajectories(res::ShootingModelResult; experiences=1:12, level=0.95) -> DataFrame

Compute predicted within-player shooting percentage trajectories by `position_group`
(`"Guard"`, `"Wing"`, `"Big"`) from a model fit via [`fit_position_glmm`](@ref).
"""
function position_trajectories(
    res::ShootingModelResult;
    experiences::AbstractVector{<:Integer} = 1:12,
    level::Float64 = 0.95,
)::DataFrame
    res.spec == :position ||
        throw(ArgumentError("position_trajectories requires a model fit by fit_position_glmm."))

    beta = Float64.(fixef(res.model))
    V = Matrix{Float64}(vcov(res.model))
    cnames = String.(coefnames(res.model))
    zcrit = quantile(Normal(), 0.5 + level / 2.0)

    slope_name = res.shape == :log ? "log_exp" : "exp_c"
    groups = sort(unique(String.(res.panel.position_group)))
    rows = NamedTuple[]

    for grp in groups
        for e in experiences
            e_int = Int(e)
            s_val = res.shape == :log ? log(Float64(e_int)) : Float64(e_int - 1)
            x = zeros(Float64, length(cnames))
            idx_int = _coef_index(cnames, "(Intercept)")
            !isnothing(idx_int) && (x[idx_int] = 1.0)
            season_idxs = [i for (i, nm) in enumerate(cnames) if startswith(nm, "season_id:")]
            if !isempty(season_idxs)
                w_s = 1.0 / (length(season_idxs) + 1)
                for si in season_idxs
                    x[si] = w_s
                end
            end
            idx_s = _coef_index(cnames, slope_name)
            !isnothing(idx_s) && (x[idx_s] = s_val)

            idx_g = findfirst(nm -> occursin("position_group: $grp", nm) && !occursin("&", nm), cnames)
            !isnothing(idx_g) && (x[idx_g] = 1.0)

            idx_gs = findfirst(
                nm -> occursin("position_group: $grp", nm) && occursin(slope_name, nm) && occursin("&", nm),
                cnames,
            )
            !isnothing(idx_gs) && (x[idx_gs] = s_val)

            eta = dot(x, beta)
            se = sqrt(max(dot(x, V * x), 0.0))
            push!(
                rows,
                (
                    position_group = grp,
                    experience = e_int,
                    prob = logistic(eta),
                    lower = logistic(eta - zcrit * se),
                    upper = logistic(eta + zcrit * se),
                ),
            )
        end
    end
    return DataFrame(rows)
end

"""
    experience_gain_table(res::ShootingModelResult; from_exp=1, to_exps=[3, 5, 8, 10],
                          baseline_probs=[0.65, 0.75, 0.85], level=0.95) -> DataFrame

Summarize expected percentage-point shooting gains (`delta_pp`) with 95% confidence bounds
from career year `from_exp` to each target experience year in `to_exps`.
"""
function experience_gain_table(
    res::ShootingModelResult;
    from_exp::Int = 1,
    to_exps::AbstractVector{<:Integer} = [3, 5, 8, 10],
    baseline_probs::AbstractVector{<:Real} = [0.65, 0.75, 0.85],
    level::Float64 = 0.95,
)::DataFrame
    beta = Float64.(fixef(res.model))
    V = Matrix{Float64}(vcov(res.model))
    cnames = String.(coefnames(res.model))
    zcrit = quantile(Normal(), 0.5 + level / 2.0)

    x_from = _exp_contrast_vector(cnames, res.shape, from_exp; include_intercept = false)
    rows = NamedTuple[]

    for p0 in baseline_probs
        p0_f = Float64(p0)
        eta0 = logit(p0_f)
        for to_e in to_exps
            to_int = Int(to_e)
            dx = _exp_contrast_vector(cnames, res.shape, to_int; include_intercept = false) .- x_from
            d_eta = dot(dx, beta)
            se = sqrt(max(dot(dx, V * dx), 0.0))
            p_hat = logistic(eta0 + d_eta)
            p_lo = logistic(eta0 + d_eta - zcrit * se)
            p_hi = logistic(eta0 + d_eta + zcrit * se)
            push!(
                rows,
                (
                    baseline_pct = round(100.0 * p0_f; digits = 1),
                    from_exp = from_exp,
                    to_exp = to_int,
                    predicted_pct = 100.0 * p_hat,
                    delta_pp = 100.0 * (p_hat - p0_f),
                    ci_lower_pp = 100.0 * (p_lo - p0_f),
                    ci_upper_pp = 100.0 * (p_hi - p0_f),
                ),
            )
        end
    end
    return DataFrame(rows)
end

"""
    player_improvement_blups(res::ShootingModelResult; compare_exp=8) -> DataFrame

Extract Empirical Bayes conditional modes (BLUPs) for each player from a fitted GLMM.
For random-slope models (`fit_random_slope_glmm`), returns both baseline talent (`blup_intercept`)
and player-specific improvement rate (`blup_slope`), along with implied Year-1 vs. Year-`compare_exp`
shooting percentages and shrunk percentage-point gain (`implied_gain_pp`).
"""
function player_improvement_blups(
    res::ShootingModelResult;
    compare_exp::Int = 8,
)::DataFrame
    m = res.model
    re_tables = raneftables(m)
    hasproperty(re_tables, :player_id) ||
        throw(ArgumentError("Fitted model does not contain a player_id random effect."))

    re_df = DataFrame(re_tables.player_id)
    rename!(re_df, names(re_df)[1] => :player_id)
    re_df.player_id = String.(re_df.player_id)

    beta = Float64.(fixef(m))
    cnames = String.(coefnames(m))
    b0_pop = _grand_intercept(m)

    slope_col_name = res.shape == :log ? "log_exp" : "exp_c"
    idx_slope = _coef_index(cnames, slope_col_name)
    b1_pop = isnothing(idx_slope) ? 0.0 : beta[idx_slope]

    # Locate intercept and optional slope columns in raneftables
    re_names = names(re_df)
    int_col = Symbol(re_names[2])
    slope_re_col = length(re_names) >= 3 ? Symbol(re_names[3]) : nothing

    # Aggregate player career summaries from panel
    p_stats = combine(
        groupby(res.panel, :player_id),
        :player_name => first => :player_name,
        :position_group => first => :position_group,
        :rookie_season => first => :rookie_season,
        nrow => :panel_seasons,
        :experience => minimum => :min_exp,
        :experience => maximum => :max_exp,
        :makes => sum => :total_makes,
        :attempts => sum => :total_attempts,
    )
    p_stats.career_pct = p_stats.total_makes ./ Float64.(p_stats.total_attempts)

    joined = innerjoin(p_stats, re_df; on = :player_id)
    joined.blup_intercept = Float64.(joined[!, int_col])
    joined.blup_slope = isnothing(slope_re_col) ? zeros(Float64, nrow(joined)) : Float64.(joined[!, slope_re_col])

    x_cmp = res.shape == :log ? log(Float64(compare_exp)) : Float64(compare_exp - 1)
    eta_y1 = b0_pop .+ joined.blup_intercept
    eta_yc = eta_y1 .+ (b1_pop .+ joined.blup_slope) .* x_cmp

    joined.total_slope = b1_pop .+ joined.blup_slope
    joined.implied_y1_pct = logistic.(eta_y1)
    joined.implied_cmp_pct = logistic.(eta_yc)
    joined.implied_gain_pp = 100.0 .* (joined.implied_cmp_pct .- joined.implied_y1_pct)

    select!(
        joined,
        :player_id,
        :player_name,
        :position_group,
        :rookie_season,
        :panel_seasons,
        :min_exp,
        :max_exp,
        :total_makes,
        :total_attempts,
        :career_pct,
        :blup_intercept,
        :blup_slope,
        :total_slope,
        :implied_y1_pct,
        :implied_cmp_pct,
        :implied_gain_pp,
    )
    return joined
end

"""
    top_improvers(res::ShootingModelResult; n=15, min_career_attempts=500,
                  min_seasons=5, compare_exp=8, ascending=false) -> DataFrame

Rank the largest statistically shrunk career shooting improvers (or decliners when
`ascending=true`) based on Empirical Bayes random-slope BLUPs.
"""
function top_improvers(
    res::ShootingModelResult;
    n::Int = 15,
    min_career_attempts::Int = 500,
    min_seasons::Int = 5,
    compare_exp::Int = 8,
    ascending::Bool = false,
)::DataFrame
    blups = player_improvement_blups(res; compare_exp = compare_exp)
    filter!(r -> r.total_attempts >= min_career_attempts && r.panel_seasons >= min_seasons, blups)
    sort!(blups, :implied_gain_pp; rev = !ascending)
    return first(blups, min(n, nrow(blups)))
end
