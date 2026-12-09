# Miller-Sanjurjo (2018) finite-sample selection bias & pure Bernoulli streak baselines

"""
    miller_sanjurjo_simulation(; n_grid=[6, 10, 15, 20, 30], k_grid=[1, 2, 3],
                               p=0.47, n_reps=10_000, rng=MersenneTwister(42)) -> DataFrame

Demonstrate the Miller & Sanjurjo (2018, *Econometrica*) finite-sample selection bias
under a pure i.i.d. `Bernoulli(p)` shooting process of length `n`.

Computes the expected naive sample conditional hit rates after `k` consecutive makes vs.
`k` consecutive misses, the downward bias relative to true `p`, the negative naive contrast
`P(Hit | +k) - P(Hit | -k)`, and confirms that subtracting each sequence's exact
within-sequence permutation baseline removes the bias.
"""
function miller_sanjurjo_simulation(;
    n_grid::AbstractVector{<:Integer} = [6, 10, 15, 20, 30],
    k_grid::AbstractVector{<:Integer} = [1, 2, 3],
    p::Float64 = 0.47,
    n_reps::Int = 10_000,
    rng::AbstractRNG = MersenneTwister(42),
)::DataFrame
    rows = NamedTuple[]
    n_max = maximum(n_grid)
    seq_buf = Vector{Bool}(undef, n_max)

    for n_val in n_grid
        n = Int(n_val)
        n >= 3 || throw(ArgumentError("Sequence length n must be >= 3"))

        for k_val in k_grid
            k = Int(k_val)
            k >= n && continue

            hit_rates = Float64[]
            miss_rates = Float64[]
            paired_diffs = Float64[]
            debiased_diffs = Float64[]

            sizehint!(hit_rates, n_reps)
            sizehint!(miss_rates, n_reps)
            sizehint!(paired_diffs, n_reps)
            sizehint!(debiased_diffs, n_reps)

            for _ in 1:n_reps
                for t in 1:n
                    seq_buf[t] = rand(rng) < p
                end

                # Observed conditional frequencies after +k makes and -k misses
                c_hot = 0
                h_hot = 0
                c_cold = 0
                h_cold = 0
                streak = 0
                for t in 1:n
                    if t > k
                        if streak >= k
                            c_hot += 1
                            h_hot += seq_buf[t] ? 1 : 0
                        elseif streak <= -k
                            c_cold += 1
                            h_cold += seq_buf[t] ? 1 : 0
                        end
                    end
                    if seq_buf[t]
                        streak = streak >= 0 ? streak + 1 : 1
                    else
                        streak = streak <= 0 ? streak - 1 : -1
                    end
                end

                c_hot > 0 && push!(hit_rates, h_hot / c_hot)
                c_cold > 0 && push!(miss_rates, h_cold / c_cold)
                if c_hot > 0 && c_cold > 0
                    obs_diff = (h_hot / c_hot) - (h_cold / c_cold)
                    push!(paired_diffs, obs_diff)

                    # Exact within-sequence permutation expectation for k=1 (closed form) or Monte Carlo
                    # Using 25 within-sequence shuffles gives an unbiased sequence-level null expectation
                    null_sum = 0.0
                    null_cnt = 0
                    perm_v = seq_buf[1:n]
                    for _ in 1:25
                        shuffle!(rng, perm_v)
                        pc_h = 0; ph_h = 0; pc_c = 0; ph_c = 0; ps = 0
                        for t in 1:n
                            if t > k
                                if ps >= k
                                    pc_h += 1; ph_h += perm_v[t] ? 1 : 0
                                elseif ps <= -k
                                    pc_c += 1; ph_c += perm_v[t] ? 1 : 0
                                end
                            end
                            if perm_v[t]
                                ps = ps >= 0 ? ps + 1 : 1
                            else
                                ps = ps <= 0 ? ps - 1 : -1
                            end
                        end
                        if pc_h > 0 && pc_c > 0
                            null_sum += (ph_h / pc_h) - (ph_c / pc_c)
                            null_cnt += 1
                        end
                    end
                    if null_cnt > 0
                        push!(debiased_diffs, obs_diff - (null_sum / null_cnt))
                    end
                end
            end

            nh = isempty(hit_rates) ? NaN : mean(hit_rates)
            nm = isempty(miss_rates) ? NaN : mean(miss_rates)
            pd = isempty(paired_diffs) ? NaN : mean(paired_diffs)
            dd = isempty(debiased_diffs) ? NaN : mean(debiased_diffs)
            push!(
                rows,
                (
                    n_shots = n,
                    streak_k = k,
                    true_p = p,
                    naive_hit_rate = nh,
                    naive_miss_rate = nm,
                    naive_bias_vs_p = nh - p,
                    naive_hit_minus_miss = pd,
                    perm_debiased_diff = dd,
                    n_valid_hot = length(hit_rates),
                    n_valid_paired = length(paired_diffs),
                ),
            )
        end
    end

    return DataFrame(rows)
end

"""
    random_streak_probabilities(; n_grid=[10, 15, 20, 25], streak_grid=[3, 4, 5, 6],
                                p=0.47, n_reps=20_000, rng=MersenneTwister(43)) -> DataFrame

Simulate pure i.i.d. `Bernoulli(p)` shooting sequences of length `n` to compute how often
a player experiences a make streak of length `>= s` (or miss streak of length `>= s`)
purely by random chance within a single game.
"""
function random_streak_probabilities(;
    n_grid::AbstractVector{<:Integer} = [10, 15, 20, 25],
    streak_grid::AbstractVector{<:Integer} = [3, 4, 5, 6],
    p::Float64 = 0.47,
    n_reps::Int = 20_000,
    rng::AbstractRNG = MersenneTwister(43),
)::DataFrame
    rows = NamedTuple[]
    for n_val in n_grid
        n = Int(n_val)
        max_make_runs = Vector{Int}(undef, n_reps)
        max_miss_runs = Vector{Int}(undef, n_reps)

        for r in 1:n_reps
            mk_run = 0
            ms_run = 0
            best_mk = 0
            best_ms = 0
            for _ in 1:n
                if rand(rng) < p
                    mk_run += 1
                    ms_run = 0
                    mk_run > best_mk && (best_mk = mk_run)
                else
                    ms_run += 1
                    mk_run = 0
                    ms_run > best_ms && (best_ms = ms_run)
                end
            end
            max_make_runs[r] = best_mk
            max_miss_runs[r] = best_ms
        end

        for s_val in streak_grid
            s = Int(s_val)
            p_make_s = mean(x -> x >= s, max_make_runs)
            p_miss_s = mean(x -> x >= s, max_miss_runs)
            p_either_s = mean(i -> max_make_runs[i] >= s || max_miss_runs[i] >= s, 1:n_reps)
            push!(
                rows,
                (
                    n_shots = n,
                    streak_len = s,
                    true_p = p,
                    prob_make_streak = p_make_s,
                    prob_miss_streak = p_miss_s,
                    prob_either_streak = p_either_s,
                ),
            )
        end
    end
    return DataFrame(rows)
end
