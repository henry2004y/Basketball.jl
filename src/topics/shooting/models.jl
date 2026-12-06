# Longitudinal Binomial GLMM suite powered by MixedModels.jl

"""
    ShootingModelResult

Structured container wrapping a fitted `MixedModels.GeneralizedLinearMixedModel` for
longitudinal NBA shooting analysis alongside its metadata and dispersion diagnostic.
"""
struct ShootingModelResult
    model::GeneralizedLinearMixedModel
    metric::Symbol
    spec::Symbol
    shape::Symbol
    era_control::Symbol
    olre::Bool
    panel::DataFrame
    dispersion::Float64
    converged::Bool
end

function Base.show(io::IO, res::ShootingModelResult)
    n_obs = nrow(res.panel)
    n_players = length(unique(res.panel.player_id))
    print(
        io,
        "ShootingModelResult(metric=:$(res.metric), spec=:$(res.spec), shape=:$(res.shape), ",
        "era=:$(res.era_control), olre=$(res.olre), n_obs=$n_obs, n_players=$n_players, ",
        "AIC=$(round(aic(res.model); digits=1)), phi=$(round(res.dispersion; digits=2)))",
    )
end

dispersion_check(res::ShootingModelResult) = dispersion_check(res.model, res.panel)

function _build_formula(
    fixed_terms::Vector{Any},
    re_terms::Vector{Any},
    era_control::Symbol,
    olre::Bool,
)
    ft = copy(fixed_terms)
    rt = copy(re_terms)

    if era_control == :fixed
        push!(ft, :season_id)
    elseif era_control == :random
        push!(rt, :(1 | season_id))
    elseif era_control == :linear
        push!(ft, :season_c)
    elseif era_control != :none
        throw(ArgumentError("Unsupported era_control :$era_control. Expected :fixed, :random, :linear, or :none."))
    end

    if olre
        push!(rt, :(1 | obs_id))
    end

    rhs_terms = vcat(ft, rt)
    rhs = Expr(:call, :+, rhs_terms...)
    expr = :(@formula(pct ~ $rhs))
    return eval(expr)
end

function _fit_glmm(
    formula,
    panel::DataFrame;
    metric::Symbol,
    spec::Symbol,
    shape::Symbol,
    era_control::Symbol,
    olre::Bool,
    fast::Bool = false,
)::ShootingModelResult
    # Keep a fresh copy to avoid mutating caller DataFrame
    df_fit = DataFrame(panel; copycols = true)
    gm = fit(
        GeneralizedLinearMixedModel,
        formula,
        df_fit,
        Binomial(),
        LogitLink();
        weights = df_fit.attempts_f,
        fast = fast,
        progress = false,
    )
    disp = dispersion_check(gm, df_fit).dispersion
    conv = gm.optsum.returnvalue in (:SUCCESS, :FTOL_REACHED, :XTOL_REACHED)
    return ShootingModelResult(gm, metric, spec, shape, era_control, olre, df_fit, disp, conv)
end

"""
    fit_null_glmm(panel::DataFrame; metric=:ft, era_control=:fixed, olre=false, fast=false) -> ShootingModelResult

Fit the null longitudinal Binomial GLMM with no experience or age progression:

    pct ~ 1 + (1 | player_id) [+ era_control] [+ (1 | obs_id)]

Serves as the nested baseline for Likelihood Ratio Tests against shooting-improvement models.
"""
function fit_null_glmm(
    panel::DataFrame;
    metric::Symbol = :ft,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    f = _build_formula(Any[1], Any[:(1 | player_id)], era_control, olre)
    return _fit_glmm(
        f,
        panel;
        metric = metric,
        spec = :null,
        shape = :none,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    fit_experience_glmm(panel::DataFrame; metric=:ft, shape=:log, era_control=:fixed,
                        olre=false, fast=false) -> ShootingModelResult

Fit a random-intercept longitudinal Binomial GLMM estimating the average within-player
shooting trajectory across NBA career years:

- `shape = :log` (default): `log(experience)` (diminishing returns to early-career practice)
- `shape = :linear`: `experience - 1`
- `shape = :quadratic`: `(experience - 1) + (experience - 1)^2` (peak and decline)
- `shape = :factor`: non-parametric year-by-year factor (`exp_factor`, reference = Year 1)
"""
function fit_experience_glmm(
    panel::DataFrame;
    metric::Symbol = :ft,
    shape::Symbol = :log,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    fixed = if shape == :log
        Any[1, :log_exp]
    elseif shape == :linear
        Any[1, :exp_c]
    elseif shape == :quadratic
        Any[1, :exp_c, :exp_sq]
    elseif shape == :factor
        Any[1, :exp_factor]
    else
        throw(ArgumentError("Unsupported shape :$shape. Expected :log, :linear, :quadratic, or :factor."))
    end

    f = _build_formula(fixed, Any[:(1 | player_id)], era_control, olre)
    return _fit_glmm(
        f,
        panel;
        metric = metric,
        spec = :experience,
        shape = shape,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    fit_random_slope_glmm(panel::DataFrame; metric=:ft, shape=:log, era_control=:fixed,
                          olre=false, fast=false) -> ShootingModelResult

Fit a random-intercept, random-slope Binomial GLMM:

    pct ~ 1 + f(experience) + (1 + f(experience) | player_id) [+ era_control] [+ (1 | obs_id)]

Directly estimates:
1. Population-average within-player improvement rate (`fixef`)
2. Individual heterogeneity in improvement slopes (`sigma_slope`)
3. True correlation between rookie shooting talent and career improvement rate
   (`rho_intercept_slope`), free from regression-to-the-mean distortion.
"""
function fit_random_slope_glmm(
    panel::DataFrame;
    metric::Symbol = :ft,
    shape::Symbol = :log,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    slope_term = if shape == :log
        :log_exp
    elseif shape == :linear
        :exp_c
    else
        throw(ArgumentError("Random-slope model supports shape = :log or :linear; got :$shape."))
    end

    eff_era = era_control
    f = _build_formula(
        Any[1, slope_term],
        Any[:((1 + $slope_term) | player_id)],
        eff_era,
        olre,
    )
    try
        return _fit_glmm(
            f,
            panel;
            metric = metric,
            spec = :random_slope,
            shape = shape,
            era_control = eff_era,
            olre = olre,
            fast = fast,
        )
    catch e
        if e isa LinearAlgebra.PosDefException && eff_era == :random
            @warn "Crossed random season + random player slope hit PosDefException; falling back to fixed season era controls (:fixed)."
            f2 = _build_formula(
                Any[1, slope_term],
                Any[:((1 + $slope_term) | player_id)],
                :fixed,
                olre,
            )
            return _fit_glmm(
                f2,
                panel;
                metric = metric,
                spec = :random_slope,
                shape = shape,
                era_control = :fixed,
                olre = olre,
                fast = fast,
            )
        end
        rethrow()
    end
end

"""
    fit_age_experience_glmm(panel::DataFrame; metric=:ft, era_control=:fixed,
                            olre=false, fast=false) -> ShootingModelResult

Separate NBA experience (`log_exp`) from biological age (`age_c`, `age_sq`) and entry
maturity (`entry_age_c`), leveraging the fact that rookies enter the NBA between ages 18–24.

Drops rows missing `age` or `entry_age`.
"""
function fit_age_experience_glmm(
    panel::DataFrame;
    metric::Symbol = :ft,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    sub = filter(r -> !ismissing(r.age_c) && !ismissing(r.entry_age_c), panel)
    sub.age_c = Float64.(sub.age_c)
    sub.age_sq = Float64.(sub.age_sq)
    sub.entry_age_c = Float64.(sub.entry_age_c)

    f = _build_formula(
        Any[1, :log_exp, :age_c, :age_sq, :entry_age_c],
        Any[:(1 | player_id)],
        era_control,
        olre,
    )
    return _fit_glmm(
        f,
        sub;
        metric = metric,
        spec = :age_experience,
        shape = :log,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    fit_position_glmm(panel::DataFrame; metric=:ft, shape=:log, era_control=:fixed,
                      random_slope=false, olre=false, fast=false) -> ShootingModelResult

Fit a position-moderated experience Binomial GLMM testing whether Guards, Wings, and Bigs
improve at different rates over their NBA careers.
"""
function fit_position_glmm(
    panel::DataFrame;
    metric::Symbol = :ft,
    shape::Symbol = :log,
    era_control::Symbol = :fixed,
    random_slope::Bool = false,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    sub = filter(r -> r.position_group != "Unknown", panel)
    slope_term = shape == :log ? :log_exp : :exp_c
    re = random_slope ? Any[:((1 + $slope_term) | player_id)] : Any[:(1 | player_id)]
    f = _build_formula(Any[1, slope_term, :position_group, :($slope_term & position_group)], re, era_control, olre)
    return _fit_glmm(
        f,
        sub;
        metric = metric,
        spec = :position,
        shape = shape,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    fit_volume_glmm(panel::DataFrame; metric=:fg3, shape=:log, era_control=:fixed,
                    olre=false, fast=false) -> ShootingModelResult

Fit a shooting-improvement GLMM controlling for seasonal shot volume (`log_attempts`) and
three-point attempt share (`three_par`) to separate pure accuracy gains from shot-diet shifts.
"""
function fit_volume_glmm(
    panel::DataFrame;
    metric::Symbol = :fg3,
    shape::Symbol = :log,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    slope_term = shape == :log ? :log_exp : :exp_c
    f = _build_formula(
        Any[1, slope_term, :log_attempts, :three_par],
        Any[:(1 | player_id)],
        era_control,
        olre,
    )
    return _fit_glmm(
        f,
        panel;
        metric = metric,
        spec = :volume_controlled,
        shape = shape,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    fit_three_par_glmm(df::AbstractDataFrame; min_fga=50, max_experience=15,
                       shape=:log, era_control=:fixed, olre=false, fast=false) -> ShootingModelResult

Model career expansion of three-point attempt rate (`3PAr = fg3a / fga`, weighted by `fga`)
as a longitudinal Binomial GLMM — testing whether NBA players expand their shooting range
with experience even after controlling for league-wide era drift.
"""
function fit_three_par_glmm(
    df::AbstractDataFrame;
    min_fga::Int = 50,
    max_experience::Int = 15,
    shape::Symbol = :log,
    era_control::Symbol = :fixed,
    olre::Bool = false,
    fast::Bool = false,
)::ShootingModelResult
    panel = prepare_shooting_panel(
        df;
        metric = :three_par,
        min_attempts = min_fga,
        max_experience = max_experience,
    )
    return fit_experience_glmm(
        panel;
        metric = :three_par,
        shape = shape,
        era_control = era_control,
        olre = olre,
        fast = fast,
    )
end

"""
    compare_models(named_results::Pair{String, ShootingModelResult}...) -> DataFrame

Compare a sequence of fitted `ShootingModelResult`s on the same panel, reporting
degrees of freedom, log-likelihood, AIC, BIC, `delta_aic`, overdispersion `phi`, and
sequential Likelihood Ratio Test (LRT) chi-squared statistics and p-values against the
first (baseline) model when nested.
"""
function compare_models(named_results::Pair{String, ShootingModelResult}...)::DataFrame
    isempty(named_results) && return DataFrame()
    base_res = named_results[1].second
    base_ll = loglikelihood(base_res.model)
    base_dof = dof(base_res.model)

    aics = [aic(p.second.model) for p in named_results]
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
                shape = string(res.shape),
                dof = k,
                loglik = ll,
                aic = aics[idx],
                delta_aic = aics[idx] - min_aic,
                bic = bic(res.model),
                dispersion = res.dispersion,
                lrt_stat_vs_base = lrt_stat,
                lrt_df = lrt_df,
                lrt_p_vs_base = lrt_p,
            ),
        )
    end
    return DataFrame(rows)
end
