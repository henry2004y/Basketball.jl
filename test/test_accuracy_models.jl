using Distributions: Beta, Binomial

@testset "Basketball.Accuracy Statistical Models" begin
    @testset "Exact Markov Streak & Waiting-Time Enumeration" begin
        # Brute-force check over all 2^n binary sequences
        function brute_force_streak(n::Int, k::Int, p::Float64)
            prob_ge = 0.0
            first_at_n = 0.0
            for mask in 0:((1 << n) - 1)
                makes = 0
                cur = 0
                best = 0
                first_t = 0
                for bit in 0:(n - 1)
                    if ((mask >> bit) & 1) == 1
                        makes += 1
                        cur += 1
                        if cur > best
                            best = cur
                        end
                        if cur == k && first_t == 0
                            first_t = bit + 1
                        end
                    else
                        cur = 0
                    end
                end
                pr = (p^makes) * ((1.0 - p)^(n - makes))
                if best >= k
                    prob_ge += pr
                end
                if first_t == n
                    first_at_n += pr
                end
            end
            return prob_ge, first_at_n
        end

        for (n, k, p) in ((8, 3, 0.42), (10, 4, 0.73), (6, 6, 0.80), (5, 7, 0.50))
            bf_ge, bf_first = brute_force_streak(n, k, p)
            @test isapprox(prob_longest_run_ge(n, k, p), bf_ge; atol = 1e-12)
            @test isapprox(prob_first_run_at(n, k, p), bf_first; atol = 1e-12)
        end

        # Sum_{t=k..250} t * P(T_k = t | p) matches expected_shots_to_streak(k, p)
        for (k, p) in ((3, 0.70), (5, 0.85))
            s = sum(t * prob_first_run_at(t, k, p) for t in k:350)
            @test isapprox(s, expected_shots_to_streak(k, p); rtol = 1e-4)
        end

        # Overdispersion & Markov zero-perturbation identities
        @test isapprox(prob_longest_run_ge_overdispersed(50, 5, 0.40, 0.0), prob_longest_run_ge(50, 5, 0.40); atol = 1e-12)
        @test isapprox(prob_longest_run_ge_markov(50, 5, 0.40, 0.0), prob_longest_run_ge(50, 5, 0.40); atol = 1e-12)
        @test isapprox(prob_longest_run_ge_markov(1, 1, 0.40, 0.30), 0.40; atol = 1e-12)
        @test prob_longest_run_ge_overdispersed(100, 5, 0.35, 0.35) > prob_longest_run_ge(100, 5, 0.35)
        @test prob_longest_run_ge_markov(100, 5, 0.35, 0.30) > prob_longest_run_ge(100, 5, 0.35)
    end

    @testset "Bayesian Conjugate & Streak Inverse Inference" begin
        rng = MersenneTwister(101)
        # Synthetic Beta-Binomial recovery
        true_d = Beta(16.0, 24.0) # mean = 0.40, M0 = 40
        n_vec = rand(rng, 80:180, 180)
        k_vec = [rand(rng, Binomial(n_vec[i], rand(rng, true_d))) for i in eachindex(n_vec)]
        fitted = fit_beta_binomial_prior(k_vec, n_vec; name = "Synth")
        @test abs(fitted.mean - 0.40) < 0.025
        @test 20.0 < fitted.effective_n < 80.0

        pr = preset_prior(:amateur_3pt)
        post = infer_true_accuracy(4, 6; prior = pr)
        @test post.prior_name == pr.name
        @test 0.35 < post.post_mean < 0.66
        @test post.ci95_low < post.ci80_low < post.post_mean < post.ci80_high < post.ci95_high
        @test isapprox(post.shrinkage_weight, 6 / (6 + pr.effective_n); atol = 1e-12)
        p_pred = posterior_predictive_prob(post, 10, 5)
        @test 0.0 < p_pred < 1.0

        # Monotonicity of streak Bayesian inversion
        p_iso = infer_accuracy_from_streak(5, 5; prior = pr, mode = :isolated)
        p_50 = infer_accuracy_from_streak(5, 50; prior = pr, mode = :at_least_once)
        p_200 = infer_accuracy_from_streak(5, 200; prior = pr, mode = :at_least_once)
        @test p_iso.post_mean > p_50.post_mean > p_200.post_mean

        p_od = infer_accuracy_from_streak(5, 100; prior = pr, sigma_logit = 0.35)
        p_iid = infer_accuracy_from_streak(5, 100; prior = pr, sigma_logit = 0.0)
        @test p_od.post_mean < p_iid.post_mean

        p_mk = infer_accuracy_from_streak(5, 100; prior = pr, hot_delta_logit = 0.30)
        @test p_mk.post_mean < p_iid.post_mean

        # Tables & protocols
        prec = sample_size_precision_table(; p_grid = [0.35, 0.75], n_grid = [20, 100])
        @test nrow(prec) == 4
        scurve = stabilization_curve([preset_prior(:nba_3pt), preset_prior(:amateur_3pt)]; n_grid = [50, 200])
        @test nrow(scurve) == 4
        lkp = posterior_lookup_table([(label = "4/6", makes = 4, attempts = 6)]; prior = pr)
        @test nrow(lkp) == 1
        sens = streak_sensitivity_analysis(; k = 5, n = 100, prior = pr, ref_p = 0.40)
        @test nrow(sens) == 5
        proto = compare_observation_protocols(; true_p_grid = [0.35, 0.50], n_shots = 60, streak_k = 5, prior = pr, n_sims = 200, rng = rng)
        @test nrow(proto) == 6
    end

    @testset "Offline End-to-End Pipeline on Synthetic NBA Data" begin
        rng = MersenneTwister(202)
        shots = simulate_hothand_season(; n_players = 24, n_games_per_player = 24, shots_per_game = 15, ft_trips_per_game = 3, rng = rng)
        seasons = simulate_shooting_careers(; n_players = 60, max_seasons = 4, start_season = 2018, rng = rng)

        stab = empirical_stabilization_analysis(shots)
        @test length(stab) >= 4
        @test all(r -> r.n_50 > 0.0 && r.n_80 > r.n_50, stab)

        b3 = early_season_prediction_benchmark(shots, seasons; shot_type = :three_pt, n_obs_grid = [25, 50], min_rem = 30)
        @test nrow(b3.early_season_metrics) >= 3
        @test nrow(b3.cross_season_metrics) == 3

        bft = early_season_prediction_benchmark(shots, seasons; shot_type = :free_throw, n_obs_grid = [20, 40], min_rem = 20)
        @test nrow(bft.early_season_metrics) >= 2

        st3 = empirical_nba_streak_validation(shots; shot_type = :three_pt, block_n = 40, streak_k = 4, min_season_att = 60)
        @test nrow(st3) >= 1

        ctx = analyze_context_translation(shots; min_3pa = 30, min_fta = 20)
        @test nrow(ctx.context_summary) >= 4
        @test nrow(ctx.practice_translation) == 9
    end
end
