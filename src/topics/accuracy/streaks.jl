# Exact Markov-chain streak probabilities, waiting-time distributions,
# Bayesian inverse inference from streaks, overdispersion / hot-hand sensitivity,
# and scouting protocol efficiency comparison.

const _GH_ACC_21 = begin
    n_pts = 21
    sub = [sqrt(Float64(k)) for k in 1:(n_pts - 1)]
    F = eigen(SymTridiagonal(zeros(n_pts), sub))
    nodes = Float64.(F.values)
    weights = Float64[F.vectors[1, j]^2 for j in 1:n_pts]
    weights ./= sum(weights)
    (nodes, weights)
end

"""
    StreakPosterior

Grid-based Bayesian posterior over a shooter's underlying probability `p` after observing a
make streak of length `k` under a specified observation model (`:at_least_once`,
`:exact_first_hit`, or `:isolated`), optionally accounting for session overdispersion
`sigma_logit` or Markov hot-hand `hot_delta_logit`.
"""
struct StreakPosterior
    label::String
    streak_k::Int
    n_shots::Int
    mode::Symbol
    prior_name::String
    sigma_logit::Float64
    hot_delta_logit::Float64
    post_mean::Float64
    post_median::Float64
    post_map::Float64
    post_sd::Float64
    ci95_low::Float64
    ci95_high::Float64
    ci80_low::Float64
    ci80_high::Float64
    grid_p::Vector{Float64}
    grid_density::Vector{Float64}
    grid_likelihood::Vector{Float64}
end

"""
    prob_longest_run_ge(n::Int, k::Int, p::Real) -> Float64

Exact probability via `(k+1)`-state Markov chain DP that an i.i.d. `Bernoulli(p)` sequence
of length `n` contains at least one run of `k` consecutive makes (`L_n >= k`).
"""
function prob_longest_run_ge(n::Int, k::Int, p::Real)::Float64
    k <= 0 && return 1.0
    n < k && return 0.0
    pf = clamp(Float64(p), 0.0, 1.0)
    pf == 0.0 && return 0.0
    pf == 1.0 && return 1.0
    qf = 1.0 - pf

    v = zeros(Float64, k + 1)
    nv = zeros(Float64, k + 1)
    v[1] = 1.0

    for _ in 1:n
        fill!(nv, 0.0)
        @inbounds begin
            nv[k + 1] = v[k + 1] + v[k] * pf
            miss_sum = 0.0
            for s in 1:k
                miss_sum += v[s]
            end
            nv[1] = miss_sum * qf
            for s in 1:(k - 1)
                nv[s + 1] = v[s] * pf
            end
        end
        v, nv = nv, v
    end
    return clamp(v[k + 1], 0.0, 1.0)
end

"""
    prob_first_run_at(t::Int, k::Int, p::Real) -> Float64

Exact probability `P(T_k = t | p)` that the *first* run of `k` consecutive makes completes
on shot `t` under i.i.d. `Bernoulli(p)` trials (stopping-time likelihood).
"""
function prob_first_run_at(t::Int, k::Int, p::Real)::Float64
    k <= 0 && return t == 0 ? 1.0 : 0.0
    t < k && return 0.0
    pf = clamp(Float64(p), 0.0, 1.0)
    t == k && return pf^k
    pf == 0.0 && return 0.0
    pf == 1.0 && return 0.0
    qf = 1.0 - pf

    v = zeros(Float64, k + 1)
    nv = zeros(Float64, k + 1)
    v[1] = 1.0
    prev_abs = 0.0

    for step in 1:t
        fill!(nv, 0.0)
        @inbounds begin
            nv[k + 1] = v[k + 1] + v[k] * pf
            miss_sum = 0.0
            for s in 1:k
                miss_sum += v[s]
            end
            nv[1] = miss_sum * qf
            for s in 1:(k - 1)
                nv[s + 1] = v[s] * pf
            end
        end
        v, nv = nv, v
        if step == t - 1
            prev_abs = v[k + 1]
        end
    end
    return max(0.0, v[k + 1] - prev_abs)
end

"""
    expected_shots_to_streak(k::Int, p::Real) -> Float64

Exact expected number of shots `E[T_k | p] = (p^(-k) - 1) / (1 - p)` required to achieve
the first streak of `k` consecutive makes under i.i.d. `Bernoulli(p)`.
"""
function expected_shots_to_streak(k::Int, p::Real)::Float64
    k <= 0 && return 0.0
    pf = Float64(p)
    pf <= 0.0 && return Inf
    pf >= 1.0 && return Float64(k)
    if pf > 1.0 - 1e-8
        # Stable Taylor expansion near p -> 1
        return Float64(k) + 0.5 * k * (k + 1) * (1.0 - pf)
    end
    return (pf^(-k) - 1.0) / (1.0 - pf)
end

function _solve_eta_for_mean(target_p::Float64, sigma_logit::Float64)::Float64
    nodes, weights = _GH_ACC_21
    lo = -14.0
    hi = 14.0
    for _ in 1:50
        mid = 0.5 * (lo + hi)
        m = 0.0
        @inbounds for j in eachindex(nodes)
            m += weights[j] * logistic(mid + sigma_logit * nodes[j])
        end
        if m < target_p
            lo = mid
        else
            hi = mid
        end
    end
    return 0.5 * (lo + hi)
end

"""
    prob_longest_run_ge_overdispersed(n::Int, k::Int, p::Real, sigma_logit::Real) -> Float64

Exact 21-point Gauss-Hermite probability `P(L_n >= k)` when a shooter's daily/session logit
varies around a marginal mean of `p` as `eta_0 + sigma_logit * Z, Z ~ Normal(0, 1)`.
"""
function prob_longest_run_ge_overdispersed(n::Int, k::Int, p::Real, sigma_logit::Real)::Float64
    sig = Float64(sigma_logit)
    sig <= 1e-9 && return prob_longest_run_ge(n, k, p)
    k <= 0 && return 1.0
    n < k && return 0.0
    pf = clamp(Float64(p), 0.0, 1.0)
    pf == 0.0 && return 0.0
    pf == 1.0 && return 1.0

    eta0 = _solve_eta_for_mean(pf, sig)
    nodes, weights = _GH_ACC_21
    acc = 0.0
    @inbounds for j in eachindex(nodes)
        pj = logistic(eta0 + sig * nodes[j])
        acc += weights[j] * prob_longest_run_ge(n, k, pj)
    end
    return clamp(acc, 0.0, 1.0)
end

function _solve_markov_rates(target_p::Float64, hot_delta_logit::Float64)::Tuple{Float64, Float64}
    lo = -14.0
    hi = 14.0
    for _ in 1:55
        mid = 0.5 * (lo + hi)
        q0 = logistic(mid)
        q1 = logistic(mid + hot_delta_logit)
        pi1 = q0 / (1.0 - q1 + q0)
        if pi1 < target_p
            lo = mid
        else
            hi = mid
        end
    end
    eta0 = 0.5 * (lo + hi)
    return (logistic(eta0), logistic(eta0 + hot_delta_logit))
end

"""
    prob_longest_run_ge_markov(n::Int, k::Int, p::Real, hot_delta_logit::Real) -> Float64

Exact probability `P(L_n >= k)` under a 1st-order Markov hot-hand process whose stationary
marginal make probability equals `p` while `logit P(make | prev make) - logit P(make | prev miss) = hot_delta_logit`.
"""
function prob_longest_run_ge_markov(n::Int, k::Int, p::Real, hot_delta_logit::Real)::Float64
    delta = Float64(hot_delta_logit)
    abs(delta) <= 1e-9 && return prob_longest_run_ge(n, k, p)
    k <= 0 && return 1.0
    n < k && return 0.0
    pf = clamp(Float64(p), 0.0, 1.0)
    pf == 0.0 && return 0.0
    pf == 1.0 && return 1.0

    q0, q1 = _solve_markov_rates(pf, delta)

    v = zeros(Float64, k + 1)
    nv = zeros(Float64, k + 1)
    # Shot 1 drawn from stationary make rate pf
    v[1] = 1.0 - pf
    v[2] = pf

    for _ in 2:n
        fill!(nv, 0.0)
        @inbounds begin
            hot_rate_last = (k == 1) ? q0 : q1
            nv[k + 1] = v[k + 1] + v[k] * hot_rate_last

            miss_sum = v[1] * (1.0 - q0)
            for s in 2:k
                miss_sum += v[s] * (1.0 - q1)
            end
            nv[1] = miss_sum

            if k >= 2
                nv[2] = v[1] * q0
                for s in 2:(k - 1)
                    nv[s + 1] = v[s] * q1
                end
            end
        end
        v, nv = nv, v
    end
    return clamp(v[k + 1], 0.0, 1.0)
end

function _grid_quantile(grid::Vector{Float64}, cdf_v::Vector{Float64}, q::Float64)::Float64
    q <= cdf_v[1] && return grid[1]
    q >= cdf_v[end] && return grid[end]
    idx = searchsortedfirst(cdf_v, q)
    idx <= 1 && return grid[1]
    c0 = cdf_v[idx - 1]
    c1 = cdf_v[idx]
    c1 == c0 && return grid[idx]
    t = (q - c0) / (c1 - c0)
    return grid[idx - 1] + t * (grid[idx] - grid[idx - 1])
end

"""
    infer_accuracy_from_streak(k::Int, n::Int; prior, mode=:at_least_once,
                               sigma_logit=0.0, hot_delta_logit=0.0,
                               n_grid=400, label="") -> StreakPosterior

Bayesian inversion over `p` after observing a streak of `k` consecutive makes:
- `mode = :at_least_once`: observed `L_n >= k` within a window of `n` shots
- `mode = :exact_first_hit`: stopping-time event `T_k = n` (first `k`-streak completed on shot `n`)
- `mode = :isolated`: naive `k` makes in `k` isolated shots (`L = p^k`)
"""
function infer_accuracy_from_streak(
    k::Int,
    n::Int;
    prior::BetaPrior,
    mode::Symbol = :at_least_once,
    sigma_logit::Real = 0.0,
    hot_delta_logit::Real = 0.0,
    n_grid::Int = 400,
    label::AbstractString = "",
)::StreakPosterior
    k >= 1 || throw(ArgumentError("streak k must be >= 1"))
    n >= k || throw(ArgumentError("window n=$n must be >= streak k=$k"))
    mode in (:at_least_once, :exact_first_hit, :isolated) ||
        throw(ArgumentError("Unsupported streak inference mode :$mode"))

    sig = Float64(sigma_logit)
    delta = Float64(hot_delta_logit)
    step = 0.996 / n_grid
    grid_p = [0.002 + (i - 0.5) * step for i in 1:n_grid]
    lik = Vector{Float64}(undef, n_grid)
    log_post = Vector{Float64}(undef, n_grid)

    prior_dist = Beta(prior.alpha, prior.beta)
    @inbounds for i in 1:n_grid
        p = grid_p[i]
        lval = if mode === :isolated
            p^k
        elseif mode === :exact_first_hit
            prob_first_run_at(n, k, p)
        elseif sig > 1e-9
            prob_longest_run_ge_overdispersed(n, k, p, sig)
        elseif abs(delta) > 1e-9
            prob_longest_run_ge_markov(n, k, p, delta)
        else
            prob_longest_run_ge(n, k, p)
        end
        lik[i] = max(lval, 1e-300)
        log_post[i] = log(lik[i]) + logpdf(prior_dist, p)
    end

    lse = logsumexp(log_post)
    probs = exp.(log_post .- lse)
    density = probs ./ step

    post_mean = sum(probs .* grid_p)
    post_var = sum(probs .* (grid_p .- post_mean) .^ 2)
    post_sd = sqrt(max(post_var, 0.0))
    post_map = grid_p[argmax(density)]

    cdf_v = cumsum(probs)
    cdf_v ./= cdf_v[end]
    post_med = _grid_quantile(grid_p, cdf_v, 0.50)
    ci95_lo = _grid_quantile(grid_p, cdf_v, 0.025)
    ci95_hi = _grid_quantile(grid_p, cdf_v, 0.975)
    ci80_lo = _grid_quantile(grid_p, cdf_v, 0.10)
    ci80_hi = _grid_quantile(grid_p, cdf_v, 0.90)

    lbl = isempty(label) ? "k=$k in N=$n ($(mode))" : String(label)
    return StreakPosterior(
        lbl,
        k,
        n,
        mode,
        prior.name,
        sig,
        delta,
        post_mean,
        post_med,
        post_map,
        post_sd,
        ci95_lo,
        ci95_hi,
        ci80_lo,
        ci80_hi,
        grid_p,
        density,
        lik,
    )
end

"""
    streak_probability_surface(; k_values=[5, 10], n_grid=[10, 20, 30, 50, 100, 150, 200],
                               p_grid=collect(0.20:0.05:0.95)) -> DataFrame

Compute exact `P(L_n >= k | p)` and `E[T_k | p]` over grids of `k`, window length `n`, and `p`.
"""
function streak_probability_surface(;
    k_values::AbstractVector{<:Integer} = [5, 10],
    n_grid::AbstractVector{<:Integer} = [10, 20, 30, 50, 100, 150, 200],
    p_grid::AbstractVector{<:Real} = collect(0.20:0.05:0.95),
)::DataFrame
    rows = NamedTuple[]
    for kv in k_values
        for pv in p_grid
            et = expected_shots_to_streak(Int(kv), Float64(pv))
            for nv in n_grid
                pr = prob_longest_run_ge(Int(nv), Int(kv), Float64(pv))
                push!(
                    rows,
                    (
                        streak_k = Int(kv),
                        n_shots = Int(nv),
                        true_p = round(Float64(pv); digits = 4),
                        prob_ge_k = pr,
                        expected_waiting_shots = isinf(et) ? 1e9 : et,
                    ),
                )
            end
        end
    end
    return DataFrame(rows)
end

"""
    streak_sensitivity_analysis(; k, n, prior, ref_p=0.40,
                                sigma_grid=[0.0, 0.23, 0.35],
                                hot_grid=[0.0, 0.15, 0.30]) -> DataFrame

Sensitivity table showing how session-to-session overdispersion (`sigma_logit`, anchored
to NBA FT heterogeneity `0.23` and amateur `0.35`) and within-session Markov hot-hand
(`hot_delta_logit`) shift both the forward streak probability `P(L_n >= k | ref_p)` and the
Bayesian posterior estimate of `p`.
"""
function streak_sensitivity_analysis(;
    k::Int,
    n::Int,
    prior::BetaPrior,
    ref_p::Real = 0.40,
    sigma_grid::AbstractVector{<:Real} = [0.0, 0.23, 0.35],
    hot_grid::AbstractVector{<:Real} = [0.0, 0.15, 0.30],
)::DataFrame
    rows = NamedTuple[]
    rp = Float64(ref_p)

    # 1. Baseline i.i.d.
    post_base = infer_accuracy_from_streak(k, n; prior = prior, label = "i.i.d. Baseline")
    fwd_base = prob_longest_run_ge(n, k, rp)
    push!(
        rows,
        (
            regime = "i.i.d. Baseline",
            param_name = "sigma_logit = 0",
            param_val = 0.0,
            ref_p = rp,
            forward_prob_at_ref = fwd_base,
            post_mean = post_base.post_mean,
            post_median = post_base.post_median,
            ci95_low = post_base.ci95_low,
            ci95_high = post_base.ci95_high,
            delta_post_mean_pp = 0.0,
        ),
    )

    # 2. Session overdispersion variants
    for sig in sigma_grid
        sig <= 1e-9 && continue
        post = infer_accuracy_from_streak(
            k,
            n;
            prior = prior,
            sigma_logit = Float64(sig),
            label = "Overdispersion sigma=$(round(sig; digits=2))",
        )
        fwd = prob_longest_run_ge_overdispersed(n, k, rp, Float64(sig))
        push!(
            rows,
            (
                regime = "Session Overdispersion",
                param_name = "sigma_logit = $(round(sig; digits=2))",
                param_val = Float64(sig),
                ref_p = rp,
                forward_prob_at_ref = fwd,
                post_mean = post.post_mean,
                post_median = post.post_median,
                ci95_low = post.ci95_low,
                ci95_high = post.ci95_high,
                delta_post_mean_pp = 100.0 * (post.post_mean - post_base.post_mean),
            ),
        )
    end

    # 3. Markov hot-hand variants
    for hd in hot_grid
        abs(hd) <= 1e-9 && continue
        post = infer_accuracy_from_streak(
            k,
            n;
            prior = prior,
            hot_delta_logit = Float64(hd),
            label = "Markov Hot Hand delta=$(round(hd; digits=2))",
        )
        fwd = prob_longest_run_ge_markov(n, k, rp, Float64(hd))
        push!(
            rows,
            (
                regime = "Markov Hot Hand",
                param_name = "delta_logit = $(round(hd; digits=2))",
                param_val = Float64(hd),
                ref_p = rp,
                forward_prob_at_ref = fwd,
                post_mean = post.post_mean,
                post_median = post.post_median,
                ci95_low = post.ci95_low,
                ci95_high = post.ci95_high,
                delta_post_mean_pp = 100.0 * (post.post_mean - post_base.post_mean),
            ),
        )
    end

    return DataFrame(rows)
end

function _precompute_wait_time_posteriors(
    n_shots::Int,
    streak_k::Int,
    prior::BetaPrior;
    n_grid::Int = 250,
)
    step = 0.996 / n_grid
    grid_p = [0.002 + (i - 0.5) * step for i in 1:n_grid]
    prior_dist = Beta(prior.alpha, prior.beta)
    log_prior = [logpdf(prior_dist, p) for p in grid_p]

    # Single-pass computation of P(T_k = t | p) for all t in 1..n_shots and P(L_n < k | p)
    first_hit = zeros(Float64, n_shots, n_grid)
    no_streak = zeros(Float64, n_grid)

    v = zeros(Float64, streak_k + 1)
    nv = zeros(Float64, streak_k + 1)

    for j in 1:n_grid
        pf = grid_p[j]
        qf = 1.0 - pf
        fill!(v, 0.0)
        v[1] = 1.0
        prev_abs = 0.0
        for step_i in 1:n_shots
            fill!(nv, 0.0)
            @inbounds begin
                nv[streak_k + 1] = v[streak_k + 1] + v[streak_k] * pf
                miss_sum = 0.0
                for s in 1:streak_k
                    miss_sum += v[s]
                end
                nv[1] = miss_sum * qf
                for s in 1:(streak_k - 1)
                    nv[s + 1] = v[s] * pf
                end
            end
            v, nv = nv, v
            curr_abs = v[streak_k + 1]
            first_hit[step_i, j] = max(0.0, curr_abs - prev_abs)
            prev_abs = curr_abs
        end
        no_streak[j] = max(1e-300, 1.0 - prev_abs)
    end

    function _moments_from_lik(lik_vec)
        lp = [log(max(lik_vec[j], 1e-300)) + log_prior[j] for j in 1:n_grid]
        pr = exp.(lp .- logsumexp(lp))
        m = sum(pr .* grid_p)
        sd = sqrt(max(sum(pr .* (grid_p .- m) .^ 2), 0.0))
        return (m, sd)
    end

    wait_moments = Vector{Tuple{Float64, Float64}}(undef, n_shots + 1)
    for t in streak_k:n_shots
        wait_moments[t] = _moments_from_lik(@view first_hit[t, :])
    end
    # Index n_shots + 1 stores censored event L_n < k
    wait_moments[n_shots + 1] = _moments_from_lik(no_streak)

    # Binary indicator moments: L_n >= k vs L_n < k
    has_streak_lik = [max(1e-300, 1.0 - no_streak[j]) for j in 1:n_grid]
    bin_yes = _moments_from_lik(has_streak_lik)
    bin_no = wait_moments[n_shots + 1]

    return wait_moments, bin_yes, bin_no
end

"""
    compare_observation_protocols(; true_p_grid=[0.35, 0.45, 0.55], n_shots=100,
                                  streak_k=5, prior=preset_prior(:amateur_3pt),
                                  n_sims=1200, rng=MersenneTwister(2025)) -> DataFrame

Compare estimation accuracy (RMSE vs. `true_p`, average posterior SD, and statistical
relative efficiency) across three scouting observation protocols over `n_shots`:
1. `Full Counts`: recording total makes out of `n_shots`
2. `Waiting Time`: recording which shot `T_k` first reached a `streak_k`-make streak (right-censored at `n_shots`)
3. `Binary Streak`: observing only whether a `streak_k`-make streak occurred (`L_n >= k` vs `< k`)
"""
function compare_observation_protocols(;
    true_p_grid::AbstractVector{<:Real} = [0.30, 0.40, 0.50, 0.60],
    n_shots::Int = 100,
    streak_k::Int = 5,
    prior::BetaPrior = preset_prior(:amateur_3pt),
    n_sims::Int = 1200,
    rng::AbstractRNG = MersenneTwister(2025),
)::DataFrame
    wait_moments, bin_yes, bin_no = _precompute_wait_time_posteriors(n_shots, streak_k, prior)
    rows = NamedTuple[]

    for pv in true_p_grid
        p = Float64(pv)
        sq_full = 0.0
        sq_wait = 0.0
        sq_bin = 0.0
        sd_full_sum = 0.0
        sd_wait_sum = 0.0
        sd_bin_sum = 0.0
        hit_cnt = 0

        for _ in 1:n_sims
            makes = 0
            cur_streak = 0
            first_t = n_shots + 1
            for s in 1:n_shots
                if rand(rng) < p
                    makes += 1
                    cur_streak += 1
                    if cur_streak == streak_k && first_t > n_shots
                        first_t = s
                    end
                else
                    cur_streak = 0
                end
            end

            # 1. Full counts
            pa = prior.alpha + makes
            pb = prior.beta + (n_shots - makes)
            m_full = pa / (pa + pb)
            sd_full = sqrt(pa * pb / ((pa + pb)^2 * (pa + pb + 1.0)))

            # 2. Waiting time (censored at n_shots)
            m_wait, sd_wait = wait_moments[first_t]

            # 3. Binary streak indicator
            has_st = first_t <= n_shots
            hit_cnt += has_st ? 1 : 0
            m_bin, sd_bin = has_st ? bin_yes : bin_no

            sq_full += (m_full - p)^2
            sq_wait += (m_wait - p)^2
            sq_bin += (m_bin - p)^2
            sd_full_sum += sd_full
            sd_wait_sum += sd_wait
            sd_bin_sum += sd_bin
        end

        mse_full = sq_full / n_sims
        mse_wait = sq_wait / n_sims
        mse_bin = sq_bin / n_sims
        mean_sd_full = sd_full_sum / n_sims
        mean_sd_wait = sd_wait_sum / n_sims
        mean_sd_bin = sd_bin_sum / n_sims

        for (proto, rmse, msd, var_ratio) in (
            ("Full Counts (makes / N)", sqrt(mse_full), mean_sd_full, 1.0),
            ("Waiting Time (T_k <= N)", sqrt(mse_wait), mean_sd_wait, (mean_sd_full / max(mean_sd_wait, 1e-8))^2),
            ("Binary Streak (L_N >= k)", sqrt(mse_bin), mean_sd_bin, (mean_sd_full / max(mean_sd_bin, 1e-8))^2),
        )
            push!(
                rows,
                (
                    true_p = p,
                    n_shots = n_shots,
                    streak_k = streak_k,
                    protocol = proto,
                    rmse = rmse,
                    mean_post_sd = msd,
                    relative_efficiency = var_ratio,
                    streak_hit_rate = hit_cnt / n_sims,
                ),
            )
        end
    end

    return DataFrame(rows)
end
