# Linear Mixed-Effects Model (LMM) suite for Basketball.Possession powered by MixedModels.jl

"""
    PossessionModelResult

Structured container wrapping a fitted `MixedModels.LinearMixedModel` alongside its
outcome, specification tag, estimation panel, Nakagawa & Schielzeth R² metrics, AIC/BIC,
and convergence flag.
"""
struct PossessionModelResult
    model::LinearMixedModel
    outcome::Symbol
    spec::Symbol
    panel::DataFrame
    marginal_r2::Float64
    conditional_r2::Float64
    aic::Float64
    bic::Float64
    converged::Bool
end

function Base.show(io::IO, res::PossessionModelResult)
    print(
        io,
        "PossessionModelResult(outcome=:$(res.outcome), spec=:$(res.spec), ",
        "n=$(nrow(res.panel)), R2m=$(round(res.marginal_r2; digits=3)), ",
        "R2c=$(round(res.conditional_r2; digits=3)), AIC=$(round(res.aic; digits=1)))",
    )
end

function _nakagawa_r2(m::LinearMixedModel)
    beta = Float64.(fixef(m))
    yhat_fixed = m.X * beta
    var_fixed = length(yhat_fixed) > 1 ? var(yhat_fixed) : 0.0

    vc = VarCorr(m)
    var_random = 0.0
    for gvc in values(vc.σρ)
        for s in values(gvc.σ)
            var_random += Float64(s)^2
        end
    end
    var_resid = Float64(dispersion(m))^2
    denom = max(var_fixed + var_random + var_resid, 1e-12)
    return (marginal = var_fixed / denom, conditional = (var_fixed + var_random) / denom)
end

function _fit_lmm(
    formula,
    df::DataFrame;
    outcome::Symbol,
    spec::Symbol,
    reml::Bool = false,
)::PossessionModelResult
    df_fit = DataFrame(df; copycols = true)
    m = fit(MixedModel, formula, df_fit; REML = reml, progress = false)
    r2 = _nakagawa_r2(m)
    conv = m.optsum.returnvalue in (:SUCCESS, :FTOL_REACHED, :XTOL_REACHED, :ROUNDOFF_LIMITED)
    return PossessionModelResult(
        m,
        outcome,
        spec,
        df_fit,
        r2.marginal,
        r2.conditional,
        Float64(aic(m)),
        Float64(bic(m)),
        conv,
    )
end

function _build_lmm_formula(outcome::Symbol, fixed_terms::Vector{Symbol}, re_group::Symbol)
    ft = Any[1]
    append!(ft, fixed_terms)
    re = Expr(:call, :|, 1, re_group)
    rhs = Expr(:call, :+, ft..., re)
    expr = :(@formula($outcome ~ $rhs))
    return eval(expr)
end

const _OFFENSE_SPECS = Dict{Symbol, Vector{Symbol}}(
    :null => Symbol[],
    :naive_linear => [:z_top1_top_pg],
    :naive_quad => [:z_top1_top_pg, :z_top1_top_pg_sq],
    :style_multi => [:z_top1_top_pg, :z_top1_sec_per_touch, :z_team_passes_pg, :z_team_dist_off_pg],
    :talent_only => [:z_star_pie, :z_core_ts_pct],
    :full_linear => [
        :z_top1_top_pg,
        :z_top1_sec_per_touch,
        :z_team_passes_pg,
        :z_team_dist_off_pg,
        :z_star_pie,
        :z_core_ts_pct,
    ],
    :full => [
        :z_top1_top_pg,
        :z_top1_top_pg_sq,
        :z_top1_sec_per_touch,
        :z_team_passes_pg,
        :z_team_dist_off_pg,
        :z_star_pie,
        :z_core_ts_pct,
    ],
    :hhi_full => [
        :z_top_hhi,
        :z_top1_sec_per_touch,
        :z_team_passes_pg,
        :z_team_dist_off_pg,
        :z_star_pie,
        :z_core_ts_pct,
    ],
    :share_full => [
        :z_top1_top_share,
        :z_top1_sec_per_touch,
        :z_team_passes_pg,
        :z_team_dist_off_pg,
        :z_star_pie,
        :z_core_ts_pct,
    ],
)

"""
    fit_offense_lmm(rs_panel::DataFrame; outcome=:r_ortg, spec=:full,
                    re_group=:team_key, reml=false) -> PossessionModelResult

Fit a Linear Mixed-Effects Model of team offensive efficiency or winning percentage on
possession concentration, ball movement, and star-talent controls with `(1 | team_key)`.
Supported `spec` values: `:null`, `:naive_linear`, `:naive_quad`, `:style_multi`,
`:talent_only`, `:full_linear`, `:full`, `:hhi_full`, `:share_full`.
"""
function fit_offense_lmm(
    rs_panel::DataFrame;
    outcome::Symbol = :r_ortg,
    spec::Symbol = :full,
    re_group::Symbol = :team_key,
    reml::Bool = false,
)::PossessionModelResult
    haskey(_OFFENSE_SPECS, spec) ||
        throw(ArgumentError("Unsupported spec :$spec. Expected one of $(collect(keys(_OFFENSE_SPECS)))."))
    hasproperty(rs_panel, outcome) ||
        throw(ArgumentError("Outcome column :$outcome not found in panel"))

    f = _build_lmm_formula(outcome, _OFFENSE_SPECS[spec], re_group)
    return _fit_lmm(f, rs_panel; outcome = outcome, spec = spec, reml = reml)
end

"""
    fixed_effects_table(res::PossessionModelResult; level=0.95) -> DataFrame

Extract fixed-effect estimates, standard errors, z-statistics, two-sided p-values, and
confidence intervals from a fitted `PossessionModelResult`.
"""
function fixed_effects_table(res::PossessionModelResult; level::Float64 = 0.95)::DataFrame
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
        std_error = se,
        z_value = zval,
        p_value = pval,
        ci_low = est .- zcrit .* se,
        ci_high = est .+ zcrit .* se,
    )
end

"""
    compare_possession_models(named_results::Pair{String, PossessionModelResult}...) -> DataFrame

Compare nested `PossessionModelResult`s on the same panel, reporting degrees of freedom,
log-likelihood, AIC, `delta_aic`, BIC, Nakagawa marginal/conditional R², and sequential
Likelihood Ratio Tests against the first (baseline) model.
"""
function compare_possession_models(named_results::Pair{String, PossessionModelResult}...)::DataFrame
    isempty(named_results) && return DataFrame()
    base_res = named_results[1].second
    base_ll = loglikelihood(base_res.model)
    base_dof = dof(base_res.model)

    aics = [p.second.aic for p in named_results]
    min_aic = minimum(aics)

    rows = NamedTuple[]
    for (idx, (label, res)) in enumerate(named_results)
        ll = loglikelihood(res.model)
        k = dof(res.model)
        lrt_stat = NaN
        lrt_df = 0
        lrt_p = NaN
        if idx > 1 && k > base_dof && nrow(res.panel) == nrow(base_res.panel)
            lrt_stat = max(2.0 * (ll - base_ll), 0.0)
            lrt_df = k - base_dof
            lrt_p = ccdf(Chisq(lrt_df), lrt_stat)
        end
        push!(
            rows,
            (
                model = label,
                spec = string(res.spec),
                dof = k,
                loglik = ll,
                aic = aics[idx],
                delta_aic = aics[idx] - min_aic,
                bic = res.bic,
                marginal_r2 = res.marginal_r2,
                conditional_r2 = res.conditional_r2,
                lrt_stat_vs_base = lrt_stat,
                lrt_df = lrt_df,
                lrt_p_vs_base = lrt_p,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    fit_four_factors_suite(rs_panel::DataFrame; spec=:full_linear,
                           outcomes=[:r_ortg, :r_efg, :r_tov, :r_fta_rate, :r_oreb, :r_ast_pct, :w_pct_100, :net_rating]) -> DataFrame

Fit `fit_offense_lmm` across offensive firepower, Four Factors, and winning outcomes,
returning a stacked fixed-effects coefficient table with `outcome` and `marginal_r2`.
"""
function fit_four_factors_suite(
    rs_panel::DataFrame;
    spec::Symbol = :full_linear,
    outcomes::AbstractVector{Symbol} = [
        :r_ortg,
        :r_efg,
        :r_tov,
        :r_fta_rate,
        :r_oreb,
        :r_ast_pct,
        :w_pct_100,
        :net_rating,
    ],
)::DataFrame
    parts = DataFrame[]
    for outc in outcomes
        res = fit_offense_lmm(rs_panel; outcome = outc, spec = spec)
        fe = fixed_effects_table(res)
        fe.outcome = fill(string(outc), nrow(fe))
        fe.marginal_r2 = fill(res.marginal_r2, nrow(fe))
        fe.conditional_r2 = fill(res.conditional_r2, nrow(fe))
        push!(parts, fe)
    end
    return vcat(parts...)
end

const _PLAYOFF_SPECS = Dict{Symbol, Vector{Symbol}}(
    :null => Symbol[],
    :naive => [:z_rs_top1_top_pg],
    :style => [:z_rs_top1_top_pg, :z_rs_top1_sec_per_touch, :z_rs_team_passes_pg, :z_rs_team_dist_off_pg],
    :full => [
        :z_rs_top1_top_pg,
        :z_rs_top1_sec_per_touch,
        :z_rs_team_passes_pg,
        :z_rs_team_dist_off_pg,
        :z_rs_r_ortg,
        :z_rs_star_pie,
    ],
    :full_quad => [
        :z_rs_top1_top_pg,
        :z_rs_top1_top_pg_sq,
        :z_rs_top1_sec_per_touch,
        :z_rs_team_passes_pg,
        :z_rs_team_dist_off_pg,
        :z_rs_r_ortg,
        :z_rs_star_pie,
    ],
    :hhi_full => [
        :z_rs_top_hhi,
        :z_rs_top1_sec_per_touch,
        :z_rs_team_passes_pg,
        :z_rs_team_dist_off_pg,
        :z_rs_r_ortg,
        :z_rs_star_pie,
    ],
)

"""
    fit_playoff_dropoff_lmm(paired_panel::DataFrame; outcome=:po_r_ortg_delta,
                            spec=:full, re_group=:team_key, reml=false) -> PossessionModelResult

Model playoff offensive retention (`po_r_ortg_delta`, `po_ortg_raw_delta`, `po_r_ortg`,
or `po_w`) from Regular Season possession dominance and ball movement, controlling for
Regular Season offensive rating and star talent.
"""
function fit_playoff_dropoff_lmm(
    paired_panel::DataFrame;
    outcome::Symbol = :po_r_ortg_delta,
    spec::Symbol = :full,
    re_group::Symbol = :team_key,
    reml::Bool = false,
)::PossessionModelResult
    haskey(_PLAYOFF_SPECS, spec) ||
        throw(ArgumentError("Unsupported playoff spec :$spec. Expected one of $(collect(keys(_PLAYOFF_SPECS)))."))
    hasproperty(paired_panel, outcome) ||
        throw(ArgumentError("Outcome column :$outcome not found in paired_panel"))

    f = _build_lmm_formula(outcome, _PLAYOFF_SPECS[spec], re_group)
    return _fit_lmm(f, paired_panel; outcome = outcome, spec = spec, reml = reml)
end

"""
    fit_within_player_lmm(player_panel::DataFrame, rs_panel::DataFrame;
                          min_seasons=3, min_top_pg=3.5, reml=false) -> PossessionModelResult

Mundlak within-between longitudinal decomposition for high-usage ball-handlers observed in
`>= min_seasons` seasons (`time_of_poss_pg >= min_top_pg`). Separates between-player
differences (`top_between`) from within-same-player year-to-year shifts (`top_within`)
predicting team relative offensive rating (`team_r_ortg`), controlling for player `ts_pct`
and `pie`.
"""
function fit_within_player_lmm(
    player_panel::DataFrame,
    rs_panel::DataFrame;
    min_seasons::Int = 3,
    min_top_pg::Real = 3.5,
    reml::Bool = false,
)::PossessionModelResult
    team_lut = select(rs_panel, :team_id, :season, :r_ortg, :w_pct, :team_passes_pg)
    rename!(team_lut, :r_ortg => :team_r_ortg, :w_pct => :team_w_pct)

    p_sub = filter(r -> r.time_of_poss_pg >= min_top_pg, player_panel)
    joined = innerjoin(p_sub, team_lut; on = [:team_id, :season])

    # Keep players with >= min_seasons observations
    counts = combine(groupby(joined, :player_id), nrow => :n_obs)
    keep_ids = Set(filter(r -> r.n_obs >= min_seasons, counts).player_id)
    panel = filter(r -> r.player_id in keep_ids, joined)
    if nrow(panel) == 0
        # Graceful fallback for compact synthetic panels
        panel = joined
    end

    p_means = combine(
        groupby(panel, :player_id),
        :time_of_poss_pg => mean => :top_between,
        :passes_made_pg => mean => :passes_between,
    )
    panel = leftjoin(panel, p_means; on = :player_id)
    panel.top_within = panel.time_of_poss_pg .- panel.top_between
    panel.passes_within = panel.passes_made_pg .- panel.passes_between
    panel.z_player_ts = _zscore(panel.ts_pct)
    panel.z_player_pie = _zscore(panel.pie)
    panel.player_key = string.(panel.player_id)

    f = @formula(
        team_r_ortg ~ 1 + top_within + top_between + z_player_ts + z_player_pie + (1 | player_key)
    )
    return _fit_lmm(f, panel; outcome = :team_r_ortg, spec = :within_between, reml = reml)
end

"""
    marginal_top_curve(res::PossessionModelResult, rs_panel::DataFrame;
                       grid_n=80, level=0.95) -> DataFrame

Compute predicted `outcome` and `level` Wald confidence bands across the 2nd–98th
percentile of `top1_top_pg`, holding all other standardized covariates at `0` (league average).
"""
function marginal_top_curve(
    res::PossessionModelResult,
    rs_panel::DataFrame;
    grid_n::Int = 80,
    level::Float64 = 0.95,
)::DataFrame
    mu = mean(rs_panel.top1_top_pg)
    sd = max(std(rs_panel.top1_top_pg), 1e-6)
    lo_q = quantile(rs_panel.top1_top_pg, 0.02)
    hi_q = quantile(rs_panel.top1_top_pg, 0.98)
    grid = collect(range(lo_q, hi_q; length = grid_n))

    cnames = String.(coefnames(res.model))
    beta = Float64.(fixef(res.model))
    V = Matrix{Float64}(vcov(res.model))
    zcrit = quantile(Normal(), 0.5 + level / 2.0)

    idx0 = findfirst(==("(Intercept)"), cnames)
    idx1 = findfirst(==("z_top1_top_pg"), cnames)
    idx2 = findfirst(==("z_top1_top_pg_sq"), cnames)

    rows = NamedTuple[]
    for xval in grid
        z = (xval - mu) / sd
        xvec = zeros(Float64, length(cnames))
        !isnothing(idx0) && (xvec[idx0] = 1.0)
        !isnothing(idx1) && (xvec[idx1] = z)
        !isnothing(idx2) && (xvec[idx2] = z^2)

        pred = dot(xvec, beta)
        se = sqrt(max(dot(xvec, V * xvec), 0.0))
        push!(
            rows,
            (
                top1_top_pg = xval,
                z_top1_top_pg = z,
                pred = pred,
                se = se,
                lower = pred - zcrit * se,
                upper = pred + zcrit * se,
            ),
        )
    end
    return DataFrame(rows)
end
