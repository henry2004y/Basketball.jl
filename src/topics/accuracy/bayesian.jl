# Exact Beta-Binomial Bayesian inference, sample-size precision, and shrinkage diagnostics

"""
    BetaPrior

Population prior `Beta(alpha, beta)` parameterized by shape parameters and interpretable
moments (`mean`, `sd`, `effective_n = alpha + beta`).
"""
struct BetaPrior
    name::String
    alpha::Float64
    beta::Float64
    mean::Float64
    sd::Float64
    effective_n::Float64
end

"""
    AccuracyPosterior

Exact conjugate Beta-Binomial posterior for a player's underlying true shooting
probability `p` given `makes` in `attempts` under a specified `BetaPrior`.
"""
struct AccuracyPosterior
    prior_name::String
    makes::Int
    attempts::Int
    obs_pct::Float64
    post_alpha::Float64
    post_beta::Float64
    post_mean::Float64
    post_median::Float64
    post_sd::Float64
    ci95_low::Float64
    ci95_high::Float64
    ci80_low::Float64
    ci80_high::Float64
    shrinkage_weight::Float64
end

function _beta_from_moments(name::AbstractString, mu::Real, sd::Real)::BetaPrior
    m = clamp(Float64(mu), 0.01, 0.99)
    max_sd = sqrt(m * (1.0 - m) / 3.0)
    s = clamp(Float64(sd), 1e-4, max_sd)
    m0 = clamp(m * (1.0 - m) / (s * s) - 1.0, 2.0, 2000.0)
    a = m * m0
    b = (1.0 - m) * m0
    d = Beta(a, b)
    return BetaPrior(String(name), a, b, mean(d), std(d), a + b)
end

"""
    preset_prior(kind::Symbol) -> BetaPrior

Return a calibrated population `BetaPrior` for common basketball contexts:
- `:nba_3pt`: NBA 3-point shooters (`mean ≈ 36%`, `sd ≈ 4.2%`, `M0 ≈ 82`)
- `:nba_ft`: NBA free-throw shooters (`mean ≈ 78%`, `sd ≈ 8.5%`, `M0 ≈ 23`)
- `:varsity_3pt`: Open-gym / varsity practice 3PT (`mean ≈ 40%`, `sd ≈ 8.0%`, `M0 ≈ 37`)
- `:varsity_ft`: Open-gym / varsity practice FT (`mean ≈ 76%`, `sd ≈ 10.0%`, `M0 ≈ 17`)
- `:amateur_3pt`: Wide pickup / amateur 3PT population (`mean ≈ 35%`, `sd ≈ 12.0%`, `M0 ≈ 15`)
- `:amateur_ft`: Wide pickup / amateur FT population (`mean ≈ 68%`, `sd ≈ 14.0%`, `M0 ≈ 10`)
- `:uniform`: Flat uninformative `Beta(1, 1)` prior
"""
function preset_prior(kind::Symbol)::BetaPrior
    if kind === :nba_3pt
        return _beta_from_moments("NBA 3PT", 0.36, 0.042)
    elseif kind === :nba_ft
        return _beta_from_moments("NBA FT", 0.78, 0.085)
    elseif kind === :varsity_3pt
        return _beta_from_moments("Varsity / Gym 3PT", 0.40, 0.080)
    elseif kind === :varsity_ft
        return _beta_from_moments("Varsity / Gym FT", 0.76, 0.100)
    elseif kind === :amateur_3pt
        return _beta_from_moments("Pickup / Amateur 3PT", 0.35, 0.120)
    elseif kind === :amateur_ft
        return _beta_from_moments("Pickup / Amateur FT", 0.68, 0.140)
    elseif kind === :uniform
        d = Beta(1.0, 1.0)
        return BetaPrior("Uniform Beta(1,1)", 1.0, 1.0, mean(d), std(d), 2.0)
    else
        throw(ArgumentError("Unknown preset_prior kind :$kind"))
    end
end

function _golden_max(f::Function, a::Float64, b::Float64; iters::Int = 35)::Float64
    phi = (sqrt(5.0) - 1.0) / 2.0
    x1 = b - phi * (b - a)
    x2 = a + phi * (b - a)
    f1 = f(x1)
    f2 = f(x2)
    for _ in 1:iters
        if f1 < f2
            a = x1
            x1 = x2
            f1 = f2
            x2 = a + phi * (b - a)
            f2 = f(x2)
        else
            b = x2
            x2 = x1
            f2 = f1
            x1 = b - phi * (b - a)
            f1 = f(x1)
        end
    end
    return 0.5 * (a + b)
end

"""
    fit_beta_binomial_prior(makes, attempts; name="Empirical") -> BetaPrior

Fit an Empirical Bayes `Beta(alpha, beta)` population prior by maximizing the exact
marginal Beta-Binomial log-likelihood across players with observed `(makes, attempts)`.
"""
function fit_beta_binomial_prior(
    makes::AbstractVector{<:Integer},
    attempts::AbstractVector{<:Integer};
    name::AbstractString = "Empirical",
)::BetaPrior
    length(makes) == length(attempts) || throw(ArgumentError("makes and attempts must have equal length"))
    idx = [i for i in eachindex(attempts) if attempts[i] > 0 && 0 <= makes[i] <= attempts[i]]
    isempty(idx) && throw(ArgumentError("No valid observations with attempts > 0"))

    k_v = Int[Int(makes[i]) for i in idx]
    n_v = Int[Int(attempts[i]) for i in idx]
    total_n = sum(n_v)
    mu0 = clamp(sum(k_v) / max(total_n, 1), 0.02, 0.98)

    # Method-of-moments initializer
    p_v = k_v ./ n_v
    w_v = Float64.(n_v) ./ total_n
    emp_var = sum(w_v .* (p_v .- mu0) .^ 2)
    mean_bin_var = mu0 * (1.0 - mu0) * sum(w_v ./ n_v)
    excess_var = max(emp_var - mean_bin_var, 1e-4)
    m0_init = clamp(mu0 * (1.0 - mu0) / excess_var - 1.0, 2.0, 1500.0)

    function bb_ll(logit_mu::Float64, log_m::Float64)::Float64
        mu = clamp(logistic(logit_mu), 0.005, 0.995)
        m = clamp(exp(log_m), 2.0, 2000.0)
        a = mu * m
        b = (1.0 - mu) * m
        ll = 0.0
        @inbounds for i in eachindex(k_v)
            ll += logpdf(BetaBinomial(n_v[i], a, b), k_v[i])
        end
        return ll
    end

    lmu = logit(mu0)
    lm = log(m0_init)
    for _ in 1:4
        lmu = _golden_max(x -> bb_ll(x, lm), max(-5.0, lmu - 2.0), min(5.0, lmu + 2.0); iters = 30)
        lm = _golden_max(y -> bb_ll(lmu, y), log(2.0), log(2000.0); iters = 35)
    end

    mu_hat = clamp(logistic(lmu), 0.005, 0.995)
    m_hat = clamp(exp(lm), 2.0, 2000.0)
    a_hat = mu_hat * m_hat
    b_hat = (1.0 - mu_hat) * m_hat
    d = Beta(a_hat, b_hat)
    return BetaPrior(String(name), a_hat, b_hat, mean(d), std(d), a_hat + b_hat)
end

"""
    infer_true_accuracy(makes::Int, attempts::Int; prior=preset_prior(:amateur_3pt)) -> AccuracyPosterior

Compute the exact conjugate Beta-Binomial posterior for `p` given `makes` out of `attempts`.
"""
function infer_true_accuracy(
    makes::Int,
    attempts::Int;
    prior::BetaPrior = preset_prior(:amateur_3pt),
)::AccuracyPosterior
    attempts >= 0 || throw(ArgumentError("attempts must be non-negative"))
    0 <= makes <= attempts || throw(ArgumentError("makes must satisfy 0 <= makes <= attempts"))

    pa = prior.alpha + makes
    pb = prior.beta + (attempts - makes)
    d = Beta(pa, pb)
    obs = attempts > 0 ? makes / attempts : prior.mean
    shrink_w = attempts / (attempts + prior.effective_n)

    return AccuracyPosterior(
        prior.name,
        makes,
        attempts,
        obs,
        pa,
        pb,
        mean(d),
        median(d),
        std(d),
        quantile(d, 0.025),
        quantile(d, 0.975),
        quantile(d, 0.10),
        quantile(d, 0.90),
        shrink_w,
    )
end

"""
    posterior_predictive_prob(post::AccuracyPosterior, next_n::Int, min_makes::Int) -> Float64

Exact posterior predictive probability `P(Y_next >= min_makes | data)` in `next_n` future shots
under the player's Beta posterior using `Distributions.BetaBinomial`.
"""
function posterior_predictive_prob(
    post::AccuracyPosterior,
    next_n::Int,
    min_makes::Int,
)::Float64
    next_n >= 0 || throw(ArgumentError("next_n must be non-negative"))
    min_makes <= 0 && return 1.0
    min_makes > next_n && return 0.0
    bb = BetaBinomial(next_n, post.post_alpha, post.post_beta)
    return clamp(1.0 - cdf(bb, min_makes - 1), 0.0, 1.0)
end

function _wilson_ci(k::Int, n::Int; z::Float64 = 1.959963984540054)::Tuple{Float64, Float64}
    n <= 0 && return (0.0, 1.0)
    p = k / n
    z2 = z * z
    denom = 1.0 + z2 / n
    center = (p + z2 / (2.0 * n)) / denom
    half = (z * sqrt(p * (1.0 - p) / n + z2 / (4.0 * n * n))) / denom
    return (clamp(center - half, 0.0, 1.0), clamp(center + half, 0.0, 1.0))
end

"""
    sample_size_precision_table(; p_grid=[0.35, 0.45, 0.75, 0.85],
                                  n_grid=[10, 20, 30, 50, 100, 150, 200, 400, 750]) -> DataFrame

Compute exact Wilson 95% confidence interval half-widths and uninformative `Beta(1,1)`
posterior 95% credible intervals across sample sizes `N` and true rates `p`.
"""
function sample_size_precision_table(;
    p_grid::AbstractVector{<:Real} = [0.35, 0.45, 0.75, 0.85],
    n_grid::AbstractVector{<:Integer} = [10, 20, 30, 50, 100, 150, 200, 400, 750],
)::DataFrame
    rows = NamedTuple[]
    uni = preset_prior(:uniform)
    for p in p_grid
        for n in n_grid
            k = round(Int, p * n)
            w_lo, w_hi = _wilson_ci(k, n)
            post = infer_true_accuracy(k, n; prior = uni)
            push!(
                rows,
                (
                    target_p = Float64(p),
                    n_shots = Int(n),
                    makes = k,
                    obs_pct = k / n,
                    wilson_low = w_lo,
                    wilson_high = w_hi,
                    wilson_half_width = 0.5 * (w_hi - w_lo),
                    beta_ci95_low = post.ci95_low,
                    beta_ci95_high = post.ci95_high,
                    beta_half_width = 0.5 * (post.ci95_high - post.ci95_low),
                ),
            )
        end
    end
    return DataFrame(rows)
end

"""
    stabilization_curve(priors; n_grid=[10, 20, 30, 50, 75, 100, 150, 200, 300, 500, 750, 1000]) -> DataFrame

Compute reliability `R(N) = N / (N + M0)` (fraction of observed variance attributable to
true skill differences rather than binomial luck) across populations and sample sizes `N`.
"""
function stabilization_curve(
    priors::AbstractVector{BetaPrior};
    n_grid::AbstractVector{<:Integer} = [10, 20, 30, 50, 75, 100, 150, 200, 300, 500, 750, 1000],
)::DataFrame
    rows = NamedTuple[]
    for pr in priors
        for n in n_grid
            rel = n / (n + pr.effective_n)
            snr = n / pr.effective_n
            push!(
                rows,
                (
                    population = pr.name,
                    prior_mean = pr.mean,
                    prior_sd = pr.sd,
                    effective_n = pr.effective_n,
                    n_shots = Int(n),
                    reliability = rel,
                    signal_to_noise = snr,
                ),
            )
        end
    end
    return DataFrame(rows)
end

"""
    posterior_lookup_table(scenarios; prior) -> DataFrame

Evaluate a list of `(label, makes, attempts)` scenarios under `prior`, returning observed
percentage, posterior mean, 80% and 95% credible intervals, shrinkage weight, and next-10-shot
posterior predictive range (10th to 90th percentile).
"""
function posterior_lookup_table(
    scenarios::AbstractVector{<:NamedTuple};
    prior::BetaPrior,
)::DataFrame
    rows = NamedTuple[]
    for sc in scenarios
        post = infer_true_accuracy(Int(sc.makes), Int(sc.attempts); prior = prior)
        bb10 = BetaBinomial(10, post.post_alpha, post.post_beta)
        p10_lo = quantile(bb10, 0.10)
        p10_hi = quantile(bb10, 0.90)
        p10_mean = 10.0 * post.post_mean
        push!(
            rows,
            (
                label = String(sc.label),
                prior_name = prior.name,
                makes = post.makes,
                attempts = post.attempts,
                obs_pct = post.obs_pct,
                post_mean = post.post_mean,
                post_sd = post.post_sd,
                ci80_low = post.ci80_low,
                ci80_high = post.ci80_high,
                ci95_low = post.ci95_low,
                ci95_high = post.ci95_high,
                shrinkage_weight = post.shrinkage_weight,
                pred10_mean = p10_mean,
                pred10_low = Int(p10_lo),
                pred10_high = Int(p10_hi),
            ),
        )
    end
    return DataFrame(rows)
end
