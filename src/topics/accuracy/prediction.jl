# Empirical NBA stabilization thresholds, early-season out-of-sample prediction
# benchmarks, empirical block-level streak validation, and pre-shot context translation.

"""
    StabilizationResult

Empirical Beta-Binomial population dispersion and stabilization thresholds (`N_50`, `N_75`,
`N_80`, `N_90`) for a specific shot type in NBA play-by-play data.
"""
struct StabilizationResult
    shot_type::String
    n_players::Int
    total_attempts::Int
    prior_mean::Float64
    true_sd::Float64
    effective_n::Float64
    n_50::Float64
    n_75::Float64
    n_80::Float64
    n_90::Float64
end

"""
    PredictionBenchmarkResult

Out-of-sample rest-of-season (and optional cross-season Year `t -> t+1`) accuracy prediction
comparison across Raw MLE, Empirical Bayes shrinkage, and Multi-Signal Empirical Bayes.
"""
struct PredictionBenchmarkResult
    shot_type::Symbol
    early_season_metrics::DataFrame
    player_examples::DataFrame
    cross_season_metrics::DataFrame
end

"""
    ContextTranslationResult

Pre-shot difficulty gradient across NBA shot contexts, cross-skill player correlations
(`FT%`, catch/jump 3PT%, pullup 3PT%), and calibrated practice-to-game translation tables.
"""
struct ContextTranslationResult
    context_summary::DataFrame
    player_correlations::DataFrame
    practice_translation::DataFrame
    ft_to_3pt_r::Float64
    ft_to_3pt_slope::Float64
    ft_to_3pt_intercept::Float64
    jump_vs_pullup_3pt_diff_pp::Float64
    corner_vs_atb_3pt_diff_pp::Float64
end

"""
    empirical_stabilization_analysis(pbp_df::AbstractDataFrame) -> Vector{StabilizationResult}

Fit marginal Beta-Binomial priors across qualifying players for 6 pre-shot NBA shot types
(`Free Throw`, `3-Pointers (All)`, `Corner 3`, `Above-the-Break 3`, `Mid-Range`,
`Restricted Area`), returning true population spread and stabilization thresholds `N_50..N_90`.
"""
function empirical_stabilization_analysis(pbp_df::AbstractDataFrame)::Vector{StabilizationResult}
    clean = filter(r -> r.shot_zone != "Backcourt/Heave", pbp_df)
    specs = [
        ("Free Throw", r -> r.points_attempted == 1, 30),
        ("3-Pointers (All)", r -> r.points_attempted == 3, 40),
        ("Corner 3", r -> r.shot_zone == "Corner 3", 25),
        ("Above-the-Break 3", r -> r.shot_zone == "Above-the-Break 3", 30),
        ("Mid-Range", r -> r.shot_zone == "Mid-Range", 25),
        ("Restricted Area", r -> r.shot_zone == "Restricted Area", 30),
    ]

    results = StabilizationResult[]
    for (label, pred_fn, min_att) in specs
        sub = filter(pred_fn, clean)
        isempty(sub) && continue
        gdf = combine(
            groupby(sub, :player_id),
            :made => sum => :makes,
            :made => length => :attempts,
        )
        qual = filter(r -> r.attempts >= min_att, gdf)
        if nrow(qual) < 8
            relaxed = max(5, min_att ÷ 3)
            qual = filter(r -> r.attempts >= relaxed, gdf)
        end
        nrow(qual) < 3 && continue

        pr = fit_beta_binomial_prior(qual.makes, qual.attempts; name = label)
        m0 = pr.effective_n
        push!(
            results,
            StabilizationResult(
                label,
                nrow(qual),
                sum(qual.attempts),
                pr.mean,
                pr.sd,
                m0,
                m0,
                3.0 * m0,
                4.0 * m0,
                9.0 * m0,
            ),
        )
    end
    return results
end

function _optimize_m_given_mu(
    makes::Vector{Int},
    attempts::Vector{Int},
    mu_vec::Vector{Float64},
)::Float64
    function ll_fn(log_m::Float64)::Float64
        m = clamp(exp(log_m), 2.0, 2000.0)
        ll = 0.0
        @inbounds for i in eachindex(makes)
            mui = clamp(mu_vec[i], 0.01, 0.99)
            ll += logpdf(BetaBinomial(attempts[i], m * mui, m * (1.0 - mui)), makes[i])
        end
        return ll
    end
    best_lm = _golden_max(ll_fn, log(2.0), log(2000.0); iters = 35)
    return clamp(exp(best_lm), 2.0, 2000.0)
end

function _eval_predictions(
    preds::Vector{Float64},
    k_rem::Vector{Int},
    n_rem::Vector{Int},
)::NamedTuple
    p_rem = k_rem ./ n_rem
    n_f = Float64.(n_rem)
    w_sum = sum(n_f)
    err = preds .- p_rem
    rmse_unw = sqrt(mean(err .^ 2))
    wmse = sum(n_f .* (err .^ 2)) / w_sum
    rmse_w = sqrt(wmse)
    mae_w = sum(n_f .* abs.(err)) / w_sum

    # Debiased true-talent RMSE: subtract expected binomial sampling variance in remainder
    mean_bin_var = sum(p_rem .* (1.0 .- p_rem)) / w_sum
    talent_rmse = sqrt(max(0.0, wmse - mean_bin_var))

    # Weighted binomial log-loss per shot
    ll_sum = 0.0
    @inbounds for i in eachindex(preds)
        pr = clamp(preds[i], 1e-6, 1.0 - 1e-6)
        ll_sum -= k_rem[i] * log(pr) + (n_rem[i] - k_rem[i]) * log(1.0 - pr)
    end
    logloss = ll_sum / w_sum

    return (
        rmse_unweighted = rmse_unw,
        rmse_weighted = rmse_w,
        talent_rmse = talent_rmse,
        mae_weighted = mae_w,
        log_loss = logloss,
    )
end

function _oof_multi_signal_mu(df_early::DataFrame, prior_eb::BetaPrior)::Vector{Float64}
    n = nrow(df_early)
    mu_oof = fill(prior_eb.mean, n)
    n < 25 && return mu_oof

    # Deterministic 5-fold CV sorted by player_id
    perm = sortperm(df_early.player_id)
    fold_of = Vector{Int}(undef, n)
    for (rank, idx) in enumerate(perm)
        fold_of[idx] = mod1(rank, 5)
    end

    for fold in 1:5
        tr_idx = findall(f -> f != fold, fold_of)
        te_idx = findall(f -> f == fold, fold_of)
        tr = df_early[tr_idx, :]
        te = df_early[te_idx, :]
        try
            mod = glm(
                @formula(y_obs ~ ft_shrunk + three_share + corner_share + pullup_share),
                tr,
                Binomial(),
                LogitLink();
                weights = Float64.(tr.n_obs),
            )
            p_hat = Float64.(predict(mod, te))
            for (k_loc, orig_i) in enumerate(te_idx)
                v = p_hat[k_loc]
                mu_oof[orig_i] = isnan(v) ? prior_eb.mean : clamp(v, 0.12, 0.65)
            end
        catch
            for orig_i in te_idx
                mu_oof[orig_i] = prior_eb.mean
            end
        end
    end
    return mu_oof
end

"""
    early_season_prediction_benchmark(pbp_df, seasons_df=nothing; shot_type=:three_pt,
                                      n_obs_grid=nothing, min_rem=80) -> PredictionBenchmarkResult

Evaluate strictly leak-free out-of-sample rest-of-season shooting prediction from the first
`n_obs` attempts (`Raw MLE` vs. `Empirical Bayes` vs. `Multi-Signal EB`), and optionally
cross-season Year `t -> t+1` prediction on `seasons_df` (`season >= 2015`).
"""
function early_season_prediction_benchmark(
    pbp_df::AbstractDataFrame,
    seasons_df::Union{Nothing, AbstractDataFrame} = nothing;
    shot_type::Symbol = :three_pt,
    n_obs_grid::Union{Nothing, AbstractVector{<:Integer}} = nothing,
    min_rem::Int = 80,
)::PredictionBenchmarkResult
    shot_type in (:three_pt, :free_throw) ||
        throw(ArgumentError("Unsupported shot_type :$shot_type; expected :three_pt or :free_throw"))

    grid = if !isnothing(n_obs_grid)
        Int.(n_obs_grid)
    elseif shot_type === :three_pt
        [25, 50, 100, 150, 200]
    else
        [20, 40, 60, 100]
    end

    # Sort all shots chronologically once for zero-leakage prefix lookups
    ordered_all = sort(
        filter(r -> r.shot_zone != "Backcourt/Heave", pbp_df),
        [:player_id, :game_date, :game_id, :play_order],
    )
    all_groups = groupby(ordered_all, :player_id)
    player_all_map = Dict{String, SubDataFrame}(String(g.player_id[1]) => g for g in all_groups)

    target_df = if shot_type === :three_pt
        filter(r -> r.points_attempted == 3, ordered_all)
    else
        filter(r -> r.points_attempted == 1, ordered_all)
    end

    metric_rows = NamedTuple[]
    example_rows = NamedTuple[]
    mid_n = grid[clamp(cld(length(grid), 2), 1, length(grid))]

    tgroups = groupby(target_df, :player_id)

    for n_obs in grid
        p_ids = String[]
        p_names = String[]
        k_obs_v = Int[]
        n_obs_v = Int[]
        k_rem_v = Int[]
        n_rem_v = Int[]
        ft_shrunk_v = Float64[]
        three_share_v = Float64[]
        corner_share_v = Float64[]
        pullup_share_v = Float64[]

        for g in tgroups
            ntot = nrow(g)
            ntot >= n_obs + min_rem || continue

            pid = String(g.player_id[1])
            pname = String(g.player_name[1])
            ko = sum(@view g.made[1:n_obs])
            kr = sum(@view g.made[(n_obs + 1):ntot])
            nr = ntot - n_obs

            # Cutoff timestamp on the player's n_obs-th shot of target type
            cut_date = g.game_date[n_obs]
            cut_gid = g.game_id[n_obs]
            cut_ord = g.play_order[n_obs]

            pall = player_all_map[pid]
            ft_m = 0
            ft_a = 0
            fg_a = 0
            tpa_a = 0
            corner_a = 0
            pullup_a = 0
            @inbounds for j in 1:nrow(pall)
                gd = pall.game_date[j]
                gi = pall.game_id[j]
                po = pall.play_order[j]
                if (gd < cut_date) || (gd == cut_date && (gi < cut_gid || (gi == cut_gid && po <= cut_ord)))
                    pa = pall.points_attempted[j]
                    if pa == 1
                        ft_a += 1
                        ft_m += pall.made[j] ? 1 : 0
                    else
                        fg_a += 1
                        if pa == 3
                            tpa_a += 1
                            pall.shot_zone[j] == "Corner 3" && (corner_a += 1)
                            pall.shot_category[j] == "Pullup/Stepback" && (pullup_a += 1)
                        end
                    end
                end
            end

            # Fixed NBA FT prior Beta(15.6, 4.4) for zero-leakage early FT feature
            ft_sh = (15.6 + ft_m) / (20.0 + ft_a)
            th_sh = fg_a > 0 ? tpa_a / fg_a : 0.35
            co_sh = tpa_a > 0 ? corner_a / tpa_a : 0.25
            pu_sh = tpa_a > 0 ? pullup_a / tpa_a : 0.25

            push!(p_ids, pid)
            push!(p_names, pname)
            push!(k_obs_v, ko)
            push!(n_obs_v, n_obs)
            push!(k_rem_v, kr)
            push!(n_rem_v, nr)
            push!(ft_shrunk_v, ft_sh)
            push!(three_share_v, th_sh)
            push!(corner_share_v, co_sh)
            push!(pullup_share_v, pu_sh)
        end

        length(k_obs_v) < 5 && continue

        prior_eb = fit_beta_binomial_prior(k_obs_v, n_obs_v; name = "Early $(n_obs)")
        preds_mle = Float64.(k_obs_v ./ n_obs_v)
        preds_eb = Float64[(prior_eb.alpha + k_obs_v[i]) / (prior_eb.effective_n + n_obs_v[i]) for i in eachindex(k_obs_v)]

        # Multi-signal EB for 3PT (and volume/shot-mix EB for FT)
        early_df = DataFrame(
            player_id = p_ids,
            y_obs = k_obs_v ./ n_obs_v,
            n_obs = n_obs_v,
            ft_shrunk = ft_shrunk_v,
            three_share = three_share_v,
            corner_share = corner_share_v,
            pullup_share = pullup_share_v,
        )
        mu_oof = _oof_multi_signal_mu(early_df, prior_eb)
        m_resid = _optimize_m_given_mu(k_obs_v, n_obs_v, mu_oof)
        preds_multi = Float64[(m_resid * mu_oof[i] + k_obs_v[i]) / (m_resid + n_obs_v[i]) for i in eachindex(k_obs_v)]

        estimators = shot_type === :three_pt ?
            (("Raw MLE", preds_mle), ("Empirical Bayes", preds_eb), ("Multi-Signal EB", preds_multi)) :
            (("Raw MLE", preds_mle), ("Empirical Bayes", preds_eb))

        for (est_name, pr_vec) in estimators
            ev = _eval_predictions(pr_vec, k_rem_v, n_rem_v)
            push!(
                metric_rows,
                (
                    n_obs = Int(n_obs),
                    n_players = length(k_obs_v),
                    prior_m0 = prior_eb.effective_n,
                    estimator = est_name,
                    rmse_unweighted = ev.rmse_unweighted,
                    rmse_weighted = ev.rmse_weighted,
                    talent_rmse = ev.talent_rmse,
                    mae_weighted = ev.mae_weighted,
                    log_loss = ev.log_loss,
                ),
            )
        end

        if n_obs == mid_n
            for i in eachindex(p_ids)
                push!(
                    example_rows,
                    (
                        player_id = p_ids[i],
                        player_name = p_names[i],
                        n_obs = n_obs,
                        k_obs = k_obs_v[i],
                        obs_pct = preds_mle[i],
                        eb_pred = preds_eb[i],
                        multi_pred = preds_multi[i],
                        k_rem = k_rem_v[i],
                        n_rem = n_rem_v[i],
                        rem_pct = k_rem_v[i] / n_rem_v[i],
                    ),
                )
            end
        end
    end

    cross_df = DataFrame()
    if !isnothing(seasons_df) && nrow(seasons_df) > 0
        cross_df = _cross_season_benchmark(seasons_df; shot_type = shot_type)
    end

    return PredictionBenchmarkResult(
        shot_type,
        DataFrame(metric_rows),
        DataFrame(example_rows),
        cross_df,
    )
end

function _cross_season_benchmark(seasons_df::AbstractDataFrame; shot_type::Symbol)::DataFrame
    modern = any(>=(2015), seasons_df.season) ? filter(r -> r.season >= 2015, seasons_df) : copy(seasons_df)
    sort!(modern, [:player_id, :season])

    pairs = NamedTuple[]
    for g in groupby(modern, :player_id)
        nrow(g) < 2 && continue
        for i in 1:(nrow(g) - 1)
            g.season[i + 1] == g.season[i] + 1 || continue
            if shot_type === :three_pt
                (g.fg3a[i] >= 50 && g.fg3a[i + 1] >= 100 && g.fga[i] > 0) || continue
                ft_sh = (15.6 + g.ftm[i]) / (20.0 + g.fta[i])
                push!(
                    pairs,
                    (
                        player_id = String(g.player_id[i]),
                        k_t = Int(g.fg3m[i]),
                        n_t = Int(g.fg3a[i]),
                        k_next = Int(g.fg3m[i + 1]),
                        n_next = Int(g.fg3a[i + 1]),
                        ft_shrunk = ft_sh,
                        three_share = g.fg3a[i] / g.fga[i],
                        log_att = log(Float64(g.fg3a[i])),
                    ),
                )
            else
                (g.fta[i] >= 40 && g.fta[i + 1] >= 80 && g.fga[i] > 0) || continue
                tp_sh = (18.0 + g.fg3m[i]) / (50.0 + g.fg3a[i])
                push!(
                    pairs,
                    (
                        player_id = String(g.player_id[i]),
                        k_t = Int(g.ftm[i]),
                        n_t = Int(g.fta[i]),
                        k_next = Int(g.ftm[i + 1]),
                        n_next = Int(g.fta[i + 1]),
                        ft_shrunk = tp_sh,
                        three_share = g.fta[i] / g.fga[i],
                        log_att = log(Float64(g.fta[i])),
                    ),
                )
            end
        end
    end
    length(pairs) < 10 && return DataFrame()

    pdf_df = DataFrame(pairs)
    prior_t = fit_beta_binomial_prior(pdf_df.k_t, pdf_df.n_t; name = "Year t")
    preds_mle = Float64.(pdf_df.k_t ./ pdf_df.n_t)
    preds_eb = Float64[(prior_t.alpha + pdf_df.k_t[i]) / (prior_t.effective_n + pdf_df.n_t[i]) for i in 1:nrow(pdf_df)]

    # 5-fold CV multi-signal GLM predicting Year t+1 from Year t features
    pdf_df.y_next = pdf_df.k_next ./ pdf_df.n_next
    pdf_df.y_t_eb = preds_eb
    n_p = nrow(pdf_df)
    perm = sortperm(pdf_df.player_id)
    fold_of = Vector{Int}(undef, n_p)
    for (rk, ix) in enumerate(perm)
        fold_of[ix] = mod1(rk, 5)
    end
    preds_multi = copy(preds_eb)
    for f in 1:5
        tr = pdf_df[fold_of .!= f, :]
        te_idx = findall(==(f), fold_of)
        te = pdf_df[te_idx, :]
        try
            mod = glm(
                @formula(y_next ~ y_t_eb + ft_shrunk + three_share + log_att),
                tr,
                Binomial(),
                LogitLink();
                weights = Float64.(tr.n_next),
            )
            ph = Float64.(predict(mod, te))
            for (k_loc, oi) in enumerate(te_idx)
                preds_multi[oi] = isnan(ph[k_loc]) ? preds_eb[oi] : clamp(ph[k_loc], 0.08, 0.96)
            end
        catch
        end
    end

    rows = NamedTuple[]
    for (name, pv) in (("Raw Year-t", preds_mle), ("Empirical Bayes", preds_eb), ("Multi-Signal EB", preds_multi))
        ev = _eval_predictions(pv, pdf_df.k_next, pdf_df.n_next)
        push!(
            rows,
            (
                n_pairs = n_p,
                prior_m0 = prior_t.effective_n,
                estimator = name,
                rmse_unweighted = ev.rmse_unweighted,
                rmse_weighted = ev.rmse_weighted,
                talent_rmse = ev.talent_rmse,
                mae_weighted = ev.mae_weighted,
                log_loss = ev.log_loss,
            ),
        )
    end
    return DataFrame(rows)
end

function _max_consecutive_makes(made_vec::AbstractVector{Bool})::Int
    best = 0
    cur = 0
    @inbounds for mk in made_vec
        if mk
            cur += 1
            cur > best && (best = cur)
        else
            cur = 0
        end
    end
    return best
end

"""
    empirical_nba_streak_validation(pbp_df; shot_type=:three_pt, block_n=100,
                                    streak_k=5, min_season_att=150) -> DataFrame

Slice qualifying players' chronological shots into non-overlapping `block_n`-shot blocks,
group by leave-block-out player accuracy `p_lbo`, and compare the observed fraction of
blocks containing a `>= streak_k` make streak against exact theoretical i.i.d. and
overdispersed (`sigma_logit = 0.23`) predictions.
"""
function empirical_nba_streak_validation(
    pbp_df::AbstractDataFrame;
    shot_type::Symbol = :three_pt,
    block_n::Int = 100,
    streak_k::Int = 5,
    min_season_att::Int = 150,
)::DataFrame
    ordered = sort(
        filter(r -> r.shot_zone != "Backcourt/Heave", pbp_df),
        [:player_id, :game_date, :game_id, :play_order],
    )
    sub = shot_type === :three_pt ?
        filter(r -> r.points_attempted == 3, ordered) :
        filter(r -> r.points_attempted == 1, ordered)

    blocks = NamedTuple[]
    min_req = max(min_season_att, block_n + 20)
    for g in groupby(sub, :player_id)
        ntot = nrow(g)
        ntot >= min_req || continue
        tot_makes = sum(g.made)
        n_blocks = ntot ÷ block_n
        for b in 1:n_blocks
            lo = (b - 1) * block_n + 1
            hi = b * block_n
            slice = @view g.made[lo:hi]
            bm = count(slice)
            p_lbo = (tot_makes - bm) / (ntot - block_n)
            max_s = _max_consecutive_makes(slice)
            push!(
                blocks,
                (
                    player_id = String(g.player_id[1]),
                    p_lbo = p_lbo,
                    has_streak = max_s >= streak_k,
                    max_streak = max_s,
                ),
            )
        end
    end
    isempty(blocks) && return DataFrame()

    bdf = DataFrame(blocks)
    bins = if shot_type === :three_pt
        [
            ("< 32%", -1.0, 0.32),
            ("32% – 36%", 0.32, 0.36),
            ("36% – 40%", 0.36, 0.40),
            (">= 40%", 0.40, 2.0),
        ]
    else
        [
            ("< 70%", -1.0, 0.70),
            ("70% – 78%", 0.70, 0.78),
            ("78% – 85%", 0.78, 0.85),
            (">= 85%", 0.85, 2.0),
        ]
    end

    rows = NamedTuple[]
    for (lbl, lo, hi) in bins
        s = filter(r -> lo <= r.p_lbo < hi, bdf)
        nb = nrow(s)
        nb == 0 && continue
        nhit = count(s.has_streak)
        obs = nhit / nb
        w_lo, w_hi = _wilson_ci(nhit, nb)
        mp = mean(s.p_lbo)
        theo_iid = prob_longest_run_ge(block_n, streak_k, mp)
        theo_od = prob_longest_run_ge_overdispersed(block_n, streak_k, mp, 0.23)
        push!(
            rows,
            (
                accuracy_bin = lbl,
                n_blocks = nb,
                n_streak_blocks = nhit,
                mean_p_lbo = mp,
                observed_streak_rate = obs,
                ci95_low = w_lo,
                ci95_high = w_hi,
                theory_iid_rate = theo_iid,
                theory_od_rate = theo_od,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    analyze_context_translation(pbp_df; min_3pa=100, min_fta=60) -> ContextTranslationResult

Quantify shooting conversion strictly across pre-shot NBA contexts (never using `is_assisted`),
player-level correlations across shot types (`FT%`, catch/jump 3PT%, pullup 3PT%), and a
calibrated practice-to-game translation lookup table.
"""
function analyze_context_translation(
    pbp_df::AbstractDataFrame;
    min_3pa::Int = 100,
    min_fta::Int = 60,
)::ContextTranslationResult
    clean = filter(r -> r.shot_zone != "Backcourt/Heave", pbp_df)

    context_specs = [
        ("Free Throw", r -> r.points_attempted == 1),
        ("Restricted Area", r -> r.shot_zone == "Restricted Area"),
        ("Corner 3 (Catch / Jump Shot)", r -> r.shot_zone == "Corner 3" && r.shot_category == "Jump Shot"),
        ("Above-the-Break 3 (Catch / Jump Shot)", r -> r.shot_zone == "Above-the-Break 3" && r.shot_category == "Jump Shot"),
        ("3PT Pullup / Stepback", r -> r.points_attempted == 3 && r.shot_category == "Pullup/Stepback"),
        ("Deep 3 (>= 28 ft)", r -> r.points_attempted == 3 && r.shot_dist >= 28.0),
        ("Mid-Range", r -> r.shot_zone == "Mid-Range"),
    ]

    ctx_rows = NamedTuple[]
    for (lbl, fn) in context_specs
        s = filter(fn, clean)
        n = nrow(s)
        n == 0 && continue
        m = count(s.made)
        w_lo, w_hi = _wilson_ci(m, n)
        push!(
            ctx_rows,
            (
                context = lbl,
                attempts = n,
                makes = m,
                fg_pct = m / n,
                ci95_low = w_lo,
                ci95_high = w_hi,
            ),
        )
    end
    ctx_df = DataFrame(ctx_rows)

    # Player-level cross-context correlations
    p_rows = NamedTuple[]
    for g in groupby(clean, :player_id)
        ft_s = filter(r -> r.points_attempted == 1, g)
        tp_s = filter(r -> r.points_attempted == 3, g)
        (nrow(tp_s) >= min_3pa && nrow(ft_s) >= min_fta) || continue

        js_s = filter(r -> r.shot_category == "Jump Shot", tp_s)
        pu_s = filter(r -> r.shot_category == "Pullup/Stepback", tp_s)
        co_s = filter(r -> r.shot_zone == "Corner 3", tp_s)

        push!(
            p_rows,
            (
                player_id = String(g.player_id[1]),
                player_name = String(g.player_name[1]),
                fta = nrow(ft_s),
                ft_pct = mean(ft_s.made),
                fg3a = nrow(tp_s),
                fg3_pct = mean(tp_s.made),
                jump_3pt_pct = nrow(js_s) >= 20 ? mean(js_s.made) : NaN,
                pullup_3pt_pct = nrow(pu_s) >= 20 ? mean(pu_s.made) : NaN,
                corner_3pt_pct = nrow(co_s) >= 20 ? mean(co_s.made) : NaN,
            ),
        )
    end
    p_df = DataFrame(p_rows)

    ft_r = 0.0
    ft_slope = 0.0
    ft_int = 0.0
    if nrow(p_df) >= 5 && std(p_df.ft_pct) > 1e-6 && std(p_df.fg3_pct) > 1e-6
        ft_r = cor(p_df.ft_pct, p_df.fg3_pct)
        # Attempt-weighted OLS of 3PT% on FT%
        w = Float64.(p_df.fg3a)
        wx = sum(w .* p_df.ft_pct) / sum(w)
        wy = sum(w .* p_df.fg3_pct) / sum(w)
        num = sum(w .* (p_df.ft_pct .- wx) .* (p_df.fg3_pct .- wy))
        den = sum(w .* (p_df.ft_pct .- wx) .^ 2)
        ft_slope = den > 1e-9 ? num / den : 0.0
        ft_int = wy - ft_slope * wx
    end

    js_all = filter(r -> r.points_attempted == 3 && r.shot_category == "Jump Shot", clean)
    pu_all = filter(r -> r.points_attempted == 3 && r.shot_category == "Pullup/Stepback", clean)
    co_all = filter(r -> r.shot_zone == "Corner 3", clean)
    atb_all = filter(r -> r.shot_zone == "Above-the-Break 3", clean)

    jp_diff = (nrow(js_all) > 0 && nrow(pu_all) > 0) ? 100.0 * (mean(js_all.made) - mean(pu_all.made)) : 0.0
    ca_diff = (nrow(co_all) > 0 && nrow(atb_all) > 0) ? 100.0 * (mean(co_all.made) - mean(atb_all.made)) : 0.0

    # Calibrated practice-to-game translation table (logit contest/fatigue discounts)
    # Pickup game: -0.40 logit (~8-10 pp discount); Competitive / NBA game: -0.78 logit (~16-19 pp discount)
    trans_rows = NamedTuple[]
    for p_prac in (0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75)
        eta = logit(p_prac)
        p_pickup = logistic(eta - 0.40)
        p_comp = logistic(eta - 0.78)
        push!(
            trans_rows,
            (
                practice_3pt_pct = p_prac,
                pickup_game_3pt_pct = p_pickup,
                pickup_discount_pp = 100.0 * (p_pickup - p_prac),
                competitive_game_3pt_pct = p_comp,
                competitive_discount_pp = 100.0 * (p_comp - p_prac),
            ),
        )
    end

    return ContextTranslationResult(
        ctx_df,
        p_df,
        DataFrame(trans_rows),
        ft_r,
        ft_slope,
        ft_int,
        jp_diff,
        ca_diff,
    )
end
