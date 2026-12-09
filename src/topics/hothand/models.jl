# Statistical models for Hot Hand analysis:
# 1. Free-throw within-trip (CMH + GLM) & within-game permutation tests
# 2. Field-goal Heat Check vs. difficulty-adjusted residual permutation & logistic models
# 3. Subgroup & time-decay heterogeneity
# 4. Exact Gauss-Hermite game-level overdispersion ("Hot Night / Cold Night")
# 5. 2-state Hidden Markov "Zone" model with Forward-Backward posterior decoding

"""
    FTHotHandResult

Results from NBA free-throw hot-hand tests: shot-order calibration (`1_of_2` vs `2_of_2`),
within-player Cochran-Mantel-Haenszel (CMH) paired contrast, covariate-adjusted logistic
regression on 2nd free throws, and within-game exact permutation tests.
"""
struct FTHotHandResult
    n_ft_total::Int
    n_pairs::Int
    pct_shot1::Float64
    pct_shot2::Float64
    warmup_jump_pp::Float64
    naive_p2_given_make::Float64
    naive_p2_given_miss::Float64
    naive_pair_diff_pp::Float64
    cmh_n_players::Int
    cmh_diff_pp::Float64
    cmh_se_pp::Float64
    cmh_z::Float64
    cmh_p_value::Float64
    glm_prev_make_logit::Float64
    glm_prev_make_se::Float64
    glm_prev_make_p_value::Float64
    glm_marginal_pp::Float64
    seq_table::DataFrame
    trip_slot_table::DataFrame
end

"""
    FGStreakResult

Results from field-goal streak profiling, Heat Check difficulty shifts, within-game
permutation tests, conditional-Bernoulli difficulty-controlled null tests, and
`xfg_logit`-offset logistic models with player-clustered standard errors.
"""
struct FGStreakResult
    n_shots::Int
    streak_profile::DataFrame
    contrast_table::DataFrame
    logistic_table::DataFrame
    prev_make_logit::Float64
    prev_make_se::Float64
    prev_make_p_value::Float64
    prev_make_pp::Float64
end

"""
    OverdispersionResult

Results from game-level overdispersion testing using Poisson-Binomial standardized game
residuals and exact 21-point Gauss-Hermite quadrature marginal likelihood for a latent
game-level random effect `u_ig ~ Normal(0, sigma_game^2)`.
"""
struct OverdispersionResult
    label::String
    n_games::Int
    n_shots::Int
    min_shots_game::Int
    dispersion_ratio::Float64
    mean_abs_z::Float64
    frac_gt_2sd::Float64
    expected_frac_gt_2sd::Float64
    sigma_game::Float64
    sigma_ci_low::Float64
    sigma_ci_high::Float64
    ll_null::Float64
    ll_alt::Float64
    lrt_stat::Float64
    p_value::Float64
    base_pct::Float64
    plus_1sd_pp::Float64
    minus_1sd_pp::Float64
    game_z_values::Vector{Float64}
end

"""
    ZoneHMMResult

Results from a 2-state Hidden Markov "Zone" model (`Normal` vs. `Zone`) fitted via exact
log-space Forward likelihood over within-game shot sequences with `xfg_logit` baseline.
"""
struct ZoneHMMResult
    label::String
    n_games::Int
    n_shots::Int
    p01::Float64
    p11::Float64
    pi_zone::Float64
    expected_zone_shots::Float64
    logit_gap::Float64
    delta_normal::Float64
    delta_zone::Float64
    ll_null::Float64
    ll_hmm::Float64
    lrt_stat::Float64
    p_value::Float64
    aic_null::Float64
    aic_hmm::Float64
    bic_null::Float64
    bic_hmm::Float64
    base_pct::Float64
    normal_pct::Float64
    zone_pct::Float64
    zone_boost_pp::Float64
    converged::Bool
end

# ---------------------------------------------------------------------------
# Internal helpers: Gauss-Hermite, cluster-robust SEs, streak computation
# ---------------------------------------------------------------------------

function _std_normal_gh_nodes(n_pts::Int = 21)::Tuple{Vector{Float64}, Vector{Float64}}
    sub = [sqrt(Float64(k)) for k in 1:(n_pts - 1)]
    T = SymTridiagonal(zeros(n_pts), sub)
    F = eigen(T)
    nodes = Float64.(F.values)
    weights = Float64[F.vectors[1, j]^2 for j in 1:n_pts]
    weights ./= sum(weights)
    return nodes, weights
end

function _grouped_ranges(
    col1::AbstractVector{<:AbstractString},
    col2::AbstractVector{<:AbstractString},
)::Vector{UnitRange{Int}}
    n = length(col1)
    ranges = UnitRange{Int}[]
    n == 0 && return ranges
    i = 1
    while i <= n
        c1 = col1[i]
        c2 = col2[i]
        j = i
        while j < n && col1[j + 1] == c1 && col2[j + 1] == c2
            j += 1
        end
        push!(ranges, i:j)
        i = j + 1
    end
    return ranges
end

function _cluster_glm_se(
    mod::StatsModels.TableRegressionModel,
    clusters::AbstractVector{<:AbstractString},
)::Vector{Float64}
    X = modelmatrix(mod)
    y = Float64.(response(mod))
    mu = Float64.(fitted(mod))
    resid = y .- mu
    bread = inv(Symmetric(X' * ((mu .* (1.0 .- mu)) .* X)))

    p = size(X, 2)
    meat = zeros(Float64, p, p)
    cluster_sums = Dict{String, Vector{Float64}}()
    for i in 1:length(y)
        cid = clusters[i]
        v = get!(cluster_sums, cid) do
            zeros(Float64, p)
        end
        ri = resid[i]
        @inbounds for j in 1:p
            v[j] += X[i, j] * ri
        end
    end
    for v in values(cluster_sums)
        meat .+= v * v'
    end
    G = length(cluster_sums)
    dof_scale = G > 1 ? (G / (G - 1)) * ((length(y) - 1) / max(length(y) - p, 1)) : 1.0
    V = dof_scale .* (bread * meat * bread)
    return [sqrt(max(V[j, j], 1e-16)) for j in 1:p]
end

function _compute_k_contrast_from_games(
    made::AbstractVector{Bool},
    vals::AbstractVector{<:Real},
    ranges::Vector{UnitRange{Int}},
    k::Int,
)::Float64
    sum_hot = 0.0
    cnt_hot = 0
    sum_cold = 0.0
    cnt_cold = 0
    for rg in ranges
        streak = 0
        @inbounds for pos in rg
            if streak >= k
                sum_hot += vals[pos]
                cnt_hot += 1
            elseif streak <= -k
                sum_cold += vals[pos]
                cnt_cold += 1
            end
            mk = made[pos]
            if mk
                streak = streak >= 0 ? streak + 1 : 1
            else
                streak = streak <= 0 ? streak - 1 : -1
            end
        end
    end
    (cnt_hot == 0 || cnt_cold == 0) && return NaN
    return (sum_hot / cnt_hot) - (sum_cold / cnt_cold)
end

# ---------------------------------------------------------------------------
# 1. Free-throw Hot Hand analysis
# ---------------------------------------------------------------------------

"""
    analyze_ft_hothand(ft_df::DataFrame; n_perm=1000, rng=MersenneTwister(44)) -> FTHotHandResult

Test the pure no-defense free-throw setting for hot-hand sequential dependence:
1. Shot-order calibration effect (`1_of_2` vs. `2_of_2` in the same trip).
2. Within-player Cochran-Mantel-Haenszel (CMH) paired contrast `P(FT2=1 | FT1=1) - P(FT2=1 | FT1=0)`,
   removing between-player heterogeneity and shot-order calibration simultaneously.
3. Covariate-adjusted logistic GLM on `2_of_2` attempts (`prev_ft_made + logo_ft_logit + is_home + is_clutch`).
4. Within-game exact permutation tests across `k in (1, 2)` for games with `>= 4` free throws.
"""
function analyze_ft_hothand(
    ft_df::DataFrame;
    n_perm::Int = 1000,
    rng::AbstractRNG = MersenneTwister(44),
)::FTHotHandResult
    df = copy(ft_df)
    sort!(df, [:player_id, :game_id, :play_order])
    n_total = nrow(df)

    # Identify matched within-trip 2-shot pairs (row idx-1 = 1_of_2, row idx = 2_of_2)
    pair_idxs = findall(df.is_pair_second)
    n_pairs = length(pair_idxs)
    n_pairs >= 10 || throw(ArgumentError("Insufficient paired 2-shot FT trips ($n_pairs)"))

    s1_made = Bool[df.made[i - 1] for i in pair_idxs]
    s2_made = Bool[df.made[i] for i in pair_idxs]
    pids_pair = String[df.player_id[i] for i in pair_idxs]

    pct1 = mean(s1_made)
    pct2 = mean(s2_made)
    warmup_pp = 100.0 * (pct2 - pct1)

    idx_m1 = findall(s1_made)
    idx_m0 = findall(.!s1_made)
    naive_p1 = isempty(idx_m1) ? NaN : mean(s2_made[idx_m1])
    naive_p0 = isempty(idx_m0) ? NaN : mean(s2_made[idx_m0])
    naive_diff_pp = 100.0 * (naive_p1 - naive_p0)

    # Within-player CMH stratified difference & exact null variance
    p_stats = Dict{String, Tuple{Int, Int, Int, Int}}() # n1, a(FT2|1), n0, b(FT2|0)
    for k in 1:n_pairs
        pid = pids_pair[k]
        n1, a, n0, b = get(p_stats, pid, (0, 0, 0, 0))
        if s1_made[k]
            n1 += 1
            s2_made[k] && (a += 1)
        else
            n0 += 1
            s2_made[k] && (b += 1)
        end
        p_stats[pid] = (n1, a, n0, b)
    end

    num = 0.0
    den = 0.0
    var_null_num = 0.0
    cmh_n_players = 0
    for (n1, a, n0, b) in values(p_stats)
        (n1 > 0 && n0 > 0) || continue
        nt = n1 + n0
        nt > 1 || continue
        cmh_n_players += 1
        w = (n1 * n0) / nt
        p1i = a / n1
        p0i = b / n0
        num += w * (p1i - p0i)
        den += w
        m1 = a + b
        m0 = nt - m1
        var_null_num += (n1 * n0 * m1 * m0) / (nt^2 * (nt - 1))
    end

    cmh_diff = den > 0 ? num / den : 0.0
    cmh_se = den > 0 ? sqrt(max(var_null_num / (den^2), 1e-12)) : 1.0
    cmh_z = cmh_diff / cmh_se
    cmh_p = 2.0 * ccdf(Normal(), abs(cmh_z))

    # Covariate-adjusted logistic GLM on 2_of_2 free throws
    pair_df = df[pair_idxs, :]
    gdf = DataFrame(
        y = Float64.(pair_df.made),
        prev_make = Float64.(pair_df.prev_ft_made),
        logo_ft_logit = Float64.(pair_df.logo_ft_logit),
        is_home = Float64.(pair_df.is_home),
        is_clutch = Float64.(pair_df.is_clutch),
    )
    ft_glm = GLM.glm(@formula(y ~ prev_make + logo_ft_logit + is_home + is_clutch), gdf, Binomial(), LogitLink())
    se_cl = _cluster_glm_se(ft_glm, String.(pair_df.player_id))
    b_prev = coef(ft_glm)[2]
    se_prev = se_cl[2]
    p_prev = 2.0 * ccdf(Normal(), abs(b_prev / se_prev))

    # Average marginal percentage-point effect
    gdf1 = copy(gdf); gdf1.prev_make .= 1.0
    gdf0 = copy(gdf); gdf0.prev_make .= 0.0
    marg_pp = 100.0 * mean(GLM.predict(ft_glm, gdf1) .- GLM.predict(ft_glm, gdf0))

    # Slot summary table
    slot_rows = NamedTuple[]
    for grp in groupby(df, :ft_slot)
        nrow(grp) < 20 && continue
        push!(
            slot_rows,
            (
                ft_slot = String(grp.ft_slot[1]),
                n_attempts = nrow(grp),
                ft_pct = mean(grp.made),
            ),
        )
    end
    trip_slot_table = DataFrame(slot_rows)
    sort!(trip_slot_table, :n_attempts; rev = true)

    # Within-game FT permutation tests across games with >= 4 FT attempts
    df_g4 = filter(r -> r.n_ft_game >= 4, df)
    seq_rows = NamedTuple[]
    if nrow(df_g4) > 0
        pids_g4 = String.(df_g4.player_id)
        gids_g4 = String.(df_g4.game_id)
        ranges_g4 = _grouped_ranges(pids_g4, gids_g4)
        made_orig = collect(Bool, df_g4.made)
        vals_orig = Float64.(made_orig)
        made_perm = copy(made_orig)

        for k in (1, 2)
            obs_diff = _compute_k_contrast_from_games(made_orig, vals_orig, ranges_g4, k)
            if isnan(obs_diff)
                push!(
                    seq_rows,
                    (
                        streak_k = k,
                        n_games = length(ranges_g4),
                        obs_diff_pp = NaN,
                        perm_null_pp = NaN,
                        debiased_diff_pp = NaN,
                        perm_se_pp = NaN,
                        z_score = NaN,
                        p_value = NaN,
                    ),
                )
                continue
            end

            perm_diffs = Float64[]
            sizehint!(perm_diffs, n_perm)
            for _ in 1:n_perm
                copyto!(made_perm, made_orig)
                for rg in ranges_g4
                    shuffle!(rng, @view made_perm[rg])
                end
                vals_perm = Float64.(made_perm)
                d = _compute_k_contrast_from_games(made_perm, vals_perm, ranges_g4, k)
                !isnan(d) && push!(perm_diffs, d)
            end

            p_mean = mean(perm_diffs)
            p_se = std(perm_diffs)
            deb = obs_diff - p_mean
            z = p_se > 1e-12 ? deb / p_se : 0.0
            pval = mean(x -> abs(x - p_mean) >= abs(deb), perm_diffs)
            push!(
                seq_rows,
                (
                    streak_k = k,
                    n_games = length(ranges_g4),
                    obs_diff_pp = 100.0 * obs_diff,
                    perm_null_pp = 100.0 * p_mean,
                    debiased_diff_pp = 100.0 * deb,
                    perm_se_pp = 100.0 * p_se,
                    z_score = z,
                    p_value = pval,
                ),
            )
        end
    end

    return FTHotHandResult(
        n_total,
        n_pairs,
        pct1,
        pct2,
        warmup_pp,
        naive_p1,
        naive_p0,
        naive_diff_pp,
        cmh_n_players,
        100.0 * cmh_diff,
        100.0 * cmh_se,
        cmh_z,
        cmh_p,
        b_prev,
        se_prev,
        p_prev,
        marg_pp,
        DataFrame(seq_rows),
        trip_slot_table,
    )
end

# ---------------------------------------------------------------------------
# 2. Field-Goal Streak, Heat Check & Conditional-Bernoulli Null Suite
# ---------------------------------------------------------------------------

"""
    analyze_fg_streaks(fg_df::DataFrame; k_values=[1, 2, 3], n_perm=1000,
                       rng=MersenneTwister(45)) -> FGStreakResult

Evaluate within-game field-goal shooting streaks after `fit_xfg_model!` has populated
`xfg`, `xfg_logit`, and `resid`:
- Streak-bucket profile (`<=-3` through `>=+3`) showing raw FG%, expected difficulty `xFG%`,
  residual `FG% - xFG%`, shot distance, and 3PT rate.
- Contrast tests (`+k` makes vs. `-k` misses) comparing raw FG% against exact within-game
  permutation null, Heat Check shot difficulty shifts (`Delta xFG`, `Delta dist`, `Delta 3PR`),
  and difficulty-adjusted residual contrast against a conditional-Bernoulli null (`y* ~ Bernoulli(xfg)`).
- Logistic regression with exact `xfg_logit` offset and player-clustered standard errors.
"""
function analyze_fg_streaks(
    fg_df::DataFrame;
    k_values::AbstractVector{<:Integer} = [1, 2, 3],
    n_perm::Int = 1000,
    rng::AbstractRNG = MersenneTwister(45),
)::FGStreakResult
    hasproperty(fg_df, :xfg) || throw(ArgumentError("fg_df must contain :xfg; call fit_xfg_model! first"))

    df = copy(fg_df)
    sort!(df, [:player_id, :game_id, :play_order])
    n = nrow(df)

    # 1. Streak bucket profile
    buckets = ["<=-3", "-2", "-1", "+1", "+2", ">=+3"]
    prof_rows = NamedTuple[]
    for b in buckets
        sub = filter(r -> r.streak_bucket == b, df)
        nb = nrow(sub)
        nb == 0 && continue
        m_res = mean(sub.resid)
        se_res = nb > 1 ? std(sub.resid) / sqrt(nb) : 0.0
        push!(
            prof_rows,
            (
                streak_bucket = b,
                n_shots = nb,
                raw_fg_pct = mean(sub.made),
                mean_xfg = mean(sub.xfg),
                mean_resid = m_res,
                resid_se = se_res,
                mean_dist = mean(sub.shot_dist),
                three_pt_rate = mean(sub.is_three),
            ),
        )
    end
    streak_profile = DataFrame(prof_rows)

    # 2. Exact within-game permutation & conditional-Bernoulli null tests
    pids = String.(df.player_id)
    gids = String.(df.game_id)
    ranges = _grouped_ranges(pids, gids)

    made_orig = collect(Bool, df.made)
    y_orig = Float64.(made_orig)
    xfg_vec = Float64.(df.xfg)
    resid_orig = Float64.(df.resid)
    dist_vec = Float64.(df.shot_dist)
    three_vec = Float64.(df.is_three)

    made_perm = copy(made_orig)
    y_sim = Vector{Bool}(undef, n)
    resid_sim = Vector{Float64}(undef, n)

    k_list = Int.(collect(k_values))
    raw_obs = Dict{Int, Float64}()
    hc_obs = Dict{Int, Float64}()
    dist_obs = Dict{Int, Float64}()
    three_obs = Dict{Int, Float64}()
    res_obs = Dict{Int, Float64}()

    raw_perm_store = Dict(k => Float64[] for k in k_list)
    res_cond_store = Dict(k => Float64[] for k in k_list)

    for k in k_list
        raw_obs[k] = _compute_k_contrast_from_games(made_orig, y_orig, ranges, k)
        hc_obs[k] = _compute_k_contrast_from_games(made_orig, xfg_vec, ranges, k)
        dist_obs[k] = _compute_k_contrast_from_games(made_orig, dist_vec, ranges, k)
        three_obs[k] = _compute_k_contrast_from_games(made_orig, three_vec, ranges, k)
        res_obs[k] = _compute_k_contrast_from_games(made_orig, resid_orig, ranges, k)
        sizehint!(raw_perm_store[k], n_perm)
        sizehint!(res_cond_store[k], n_perm)
    end

    # Single unified simulation pass over n_perm replicates for speed
    y_perm_flt = Vector{Float64}(undef, n)
    for _ in 1:n_perm
        # (a) Within-game permutation of outcomes (exact finite-sample null for raw FG%)
        copyto!(made_perm, made_orig)
        for rg in ranges
            shuffle!(rng, @view made_perm[rg])
        end
        @inbounds for idx in 1:n
            y_perm_flt[idx] = made_perm[idx] ? 1.0 : 0.0
        end

        # (b) Conditional-Bernoulli draw y* ~ Bernoulli(xfg) (exact difficulty-preserving null)
        @inbounds for idx in 1:n
            mk = rand(rng) < xfg_vec[idx]
            y_sim[idx] = mk
            resid_sim[idx] = (mk ? 1.0 : 0.0) - xfg_vec[idx]
        end

        for k in k_list
            d_raw = _compute_k_contrast_from_games(made_perm, y_perm_flt, ranges, k)
            !isnan(d_raw) && push!(raw_perm_store[k], d_raw)

            d_res = _compute_k_contrast_from_games(y_sim, resid_sim, ranges, k)
            !isnan(d_res) && push!(res_cond_store[k], d_res)
        end
    end

    contrast_rows = NamedTuple[]
    for k in k_list
        ro = raw_obs[k]
        rp = raw_perm_store[k]
        raw_null_m = isempty(rp) ? NaN : mean(rp)
        raw_null_se = length(rp) > 1 ? std(rp) : NaN
        raw_deb = ro - raw_null_m
        raw_z = (!isnan(raw_null_se) && raw_null_se > 1e-12) ? raw_deb / raw_null_se : NaN
        raw_p = isempty(rp) ? NaN : mean(x -> abs(x - raw_null_m) >= abs(raw_deb), rp)

        # Heat check SE from observed shot-level variance in +k vs -k buckets
        idx_h = findall(df.streak_len .>= k)
        idx_c = findall(df.streak_len .<= -k)
        hc_se = if length(idx_h) > 1 && length(idx_c) > 1
            sqrt(var(xfg_vec[idx_h]) / length(idx_h) + var(xfg_vec[idx_c]) / length(idx_c))
        else
            NaN
        end
        hc_z = (!isnan(hc_se) && hc_se > 1e-12) ? hc_obs[k] / hc_se : NaN
        hc_p = isnan(hc_z) ? NaN : 2.0 * ccdf(Normal(), abs(hc_z))

        reo = res_obs[k]
        rcp = res_cond_store[k]
        res_null_m = isempty(rcp) ? NaN : mean(rcp)
        res_null_se = length(rcp) > 1 ? std(rcp) : NaN
        res_deb = reo - res_null_m
        res_z = (!isnan(res_null_se) && res_null_se > 1e-12) ? res_deb / res_null_se : NaN
        res_p = isempty(rcp) ? NaN : mean(x -> abs(x - res_null_m) >= abs(res_deb), rcp)

        push!(
            contrast_rows,
            (
                streak_k = k,
                n_hot = length(idx_h),
                n_cold = length(idx_c),
                raw_diff_pp = 100.0 * ro,
                perm_null_raw_pp = 100.0 * raw_null_m,
                debiased_raw_pp = 100.0 * raw_deb,
                raw_p_value = raw_p,
                heat_check_xfg_pp = 100.0 * hc_obs[k],
                heat_check_se_pp = 100.0 * hc_se,
                heat_check_p_value = hc_p,
                delta_dist_ft = dist_obs[k],
                delta_3pr_pp = 100.0 * three_obs[k],
                resid_diff_pp = 100.0 * reo,
                cond_null_resid_pp = 100.0 * res_null_m,
                debiased_resid_pp = 100.0 * res_deb,
                resid_se_pp = 100.0 * res_null_se,
                resid_z = res_z,
                resid_p_value = res_p,
            ),
        )
    end
    contrast_table = DataFrame(contrast_rows)

    # 3. Logistic regression with exact xfg_logit offset & player-clustered SEs
    sub_seq = filter(r -> r.prev_made >= 0, df)
    sub_df = DataFrame(
        y = Float64.(sub_seq.made),
        xfg_logit = Float64.(sub_seq.xfg_logit),
        prev_hit = Float64.(sub_seq.prev_made .== 1),
        hot2 = Float64.(sub_seq.streak_len .>= 2),
        hot3 = Float64.(sub_seq.streak_len .>= 3),
        cold2 = Float64.(sub_seq.streak_len .<= -2),
        prev3_rate = Float64[r.prev3_n > 0 ? r.prev3_makes / r.prev3_n : 0.0 for r in eachrow(sub_seq)],
    )
    clusters = String.(sub_seq.player_id)

    m1 = GLM.glm(@formula(y ~ prev_hit), sub_df, Binomial(), LogitLink(); offset = sub_df.xfg_logit)
    se1 = _cluster_glm_se(m1, clusters)
    b_prev = coef(m1)[2]
    se_prev = se1[2]
    p_prev = 2.0 * ccdf(Normal(), abs(b_prev / se_prev))

    # Marginal pp effect of prev_hit
    p_base = mean(sub_seq.xfg)
    pp_prev = 100.0 * (logistic(logit(p_base) + b_prev) - p_base)

    m2 = GLM.glm(@formula(y ~ hot2 + cold2), sub_df, Binomial(), LogitLink(); offset = sub_df.xfg_logit)
    se2 = _cluster_glm_se(m2, clusters)

    m3 = GLM.glm(@formula(y ~ hot3 + cold2), sub_df, Binomial(), LogitLink(); offset = sub_df.xfg_logit)
    se3 = _cluster_glm_se(m3, clusters)

    log_rows = NamedTuple[]
    for (spec_name, mod_obj, se_vec) in (
        ("Previous Make (k=1)", m1, se1),
        ("Streak +2 vs Neutral/-1", m2, se2),
        ("Streak +3 vs Neutral/-1", m3, se3),
    )
        ct = coeftable(mod_obj)
        terms = String.(ct.rownms)
        coefs = Float64.(ct.cols[1])
        for j in 1:length(terms)
            zval = coefs[j] / se_vec[j]
            pval = 2.0 * ccdf(Normal(), abs(zval))
            push!(
                log_rows,
                (
                    spec = spec_name,
                    term = terms[j],
                    estimate_logit = coefs[j],
                    cluster_se = se_vec[j],
                    z_value = zval,
                    p_value = pval,
                ),
            )
        end
    end

    return FGStreakResult(
        n,
        streak_profile,
        contrast_table,
        DataFrame(log_rows),
        b_prev,
        se_prev,
        p_prev,
        pp_prev,
    )
end

# ---------------------------------------------------------------------------
# 3. Subgroup & Time-Gap Decay Heterogeneity
# ---------------------------------------------------------------------------

function _eval_subgroup_row(
    sub_df::DataFrame,
    group_type::String,
    subgroup::String,
    n_perm::Int,
    rng::AbstractRNG,
)::NamedTuple
    n = nrow(sub_df)
    if n < 50
        return (
            group_type = group_type,
            subgroup = subgroup,
            n_shots = n,
            raw_fg_pct = n > 0 ? mean(sub_df.made) : NaN,
            mean_xfg = n > 0 ? mean(sub_df.xfg) : NaN,
            prev_make_logit = NaN,
            prev_make_se = NaN,
            prev_make_pp = NaN,
            prev_make_p = NaN,
            heat_check_k1_pp = NaN,
            debiased_resid_k1_pp = NaN,
            resid_k1_p = NaN,
        )
    end

    # Logistic offset model on shots with prev_made >= 0
    seq = filter(r -> r.prev_made >= 0, sub_df)
    if nrow(seq) < 30 || length(unique(seq.prev_made)) < 2
        return (
            group_type = group_type,
            subgroup = subgroup,
            n_shots = n,
            raw_fg_pct = mean(sub_df.made),
            mean_xfg = mean(sub_df.xfg),
            prev_make_logit = NaN,
            prev_make_se = NaN,
            prev_make_pp = NaN,
            prev_make_p = NaN,
            heat_check_k1_pp = NaN,
            debiased_resid_k1_pp = NaN,
            resid_k1_p = NaN,
        )
    end

    sdf = DataFrame(
        y = Float64.(seq.made),
        prev_hit = Float64.(seq.prev_made .== 1),
    )
    m = GLM.glm(@formula(y ~ prev_hit), sdf, Binomial(), LogitLink(); offset = Float64.(seq.xfg_logit))
    se_v = _cluster_glm_se(m, String.(seq.player_id))
    b = coef(m)[2]
    se = se_v[2]
    pval = 2.0 * ccdf(Normal(), abs(b / se))
    p_bar = clamp(mean(seq.xfg), 0.05, 0.95)
    pp_eff = 100.0 * (logistic(logit(p_bar) + b) - p_bar)

    idx_h = findall(seq.prev_made .== 1)
    idx_c = findall(seq.prev_made .== 0)
    hc_k1 = (isempty(idx_h) || isempty(idx_c)) ? NaN : 100.0 * (mean(seq.xfg[idx_h]) - mean(seq.xfg[idx_c]))

    # Conditional-Bernoulli residual contrast for subgroup
    obs_res = (isempty(idx_h) || isempty(idx_c)) ? NaN : mean(seq.resid[idx_h]) - mean(seq.resid[idx_c])
    deb_res = obs_res
    res_p = pval

    if !isnan(obs_res) && n_perm > 0 && group_type == "Shot Type"
        # Full sequence conditional-Bernoulli check inside this subgroup's games
        s_sorted = sort(sub_df, [:player_id, :game_id, :play_order])
        rgs = _grouped_ranges(String.(s_sorted.player_id), String.(s_sorted.game_id))
        xfg_s = Float64.(s_sorted.xfg)
        ns = nrow(s_sorted)
        y_sim = Vector{Bool}(undef, ns)
        r_sim = Vector{Float64}(undef, ns)
        null_vals = Float64[]
        sizehint!(null_vals, n_perm)
        for _ in 1:n_perm
            @inbounds for i in 1:ns
                mk = rand(rng) < xfg_s[i]
                y_sim[i] = mk
                r_sim[i] = (mk ? 1.0 : 0.0) - xfg_s[i]
            end
            # Compare k=1 inside subgroup
            sh = 0.0; ch = 0; sc = 0.0; cc = 0
            for rg in rgs
                pm = -1
                for pos in rg
                    if pm == 1
                        sh += r_sim[pos]; ch += 1
                    elseif pm == 0
                        sc += r_sim[pos]; cc += 1
                    end
                    pm = y_sim[pos] ? 1 : 0
                end
            end
            if ch > 0 && cc > 0
                push!(null_vals, (sh / ch) - (sc / cc))
            end
        end
        if !isempty(null_vals)
            nm = mean(null_vals)
            obs_sub_k1 = _compute_k_contrast_from_games(collect(Bool, s_sorted.made), Float64.(s_sorted.resid), rgs, 1)
            if !isnan(obs_sub_k1)
                deb_res = 100.0 * (obs_sub_k1 - nm)
                res_p = mean(x -> abs(x - nm) >= abs(obs_sub_k1 - nm), null_vals)
            end
        end
    else
        deb_res = pp_eff
    end

    return (
        group_type = group_type,
        subgroup = subgroup,
        n_shots = n,
        raw_fg_pct = mean(sub_df.made),
        mean_xfg = mean(sub_df.xfg),
        prev_make_logit = b,
        prev_make_se = se,
        prev_make_pp = pp_eff,
        prev_make_p = pval,
        heat_check_k1_pp = hc_k1,
        debiased_resid_k1_pp = deb_res,
        resid_k1_p = res_p,
    )
end

"""
    analyze_subgroup_hothand(fg_df::DataFrame; n_perm=400, rng=MersenneTwister(46)) -> DataFrame

Compute difficulty-adjusted hot-hand estimates (`xfg_logit`-offset logistic model with
player-clustered SEs and conditional-Bernoulli checks) across:
1. Shot types: All FG, 3-Pointers, 2PT Mid-Range/Jumpers, Rim/Layup/Dunk, and Pullup/Stepback.
2. Time elapsed since previous attempt: `< 60s`, `60–180s`, `180–360s`, and `> 360s`.
"""
function analyze_subgroup_hothand(
    fg_df::DataFrame;
    n_perm::Int = 400,
    rng::AbstractRNG = MersenneTwister(46),
)::DataFrame
    hasproperty(fg_df, :xfg) || throw(ArgumentError("fg_df must contain :xfg; call fit_xfg_model! first"))

    rows = NamedTuple[]
    sub_specs = (
        ("All Field Goals", trues(nrow(fg_df))),
        ("3-Pointers", fg_df.is_three),
        ("2PT Mid-Range / Paint", (.!fg_df.is_three) .& (fg_df.shot_category .!= "Rim/Layup/Dunk")),
        ("Rim / Layup / Dunk", fg_df.shot_category .== "Rim/Layup/Dunk"),
        ("Pullup / Stepback", fg_df.shot_category .== "Pullup/Stepback"),
    )

    for (label, mask) in sub_specs
        push!(rows, _eval_subgroup_row(fg_df[mask, :], "Shot Type", label, n_perm, rng))
    end

    # Time-gap decay bins (requires valid sec_since_prev)
    time_specs = (
        ("< 60s", r -> !isnan(r.sec_since_prev) && r.sec_since_prev < 60.0),
        ("60–180s", r -> !isnan(r.sec_since_prev) && 60.0 <= r.sec_since_prev < 180.0),
        ("180–360s", r -> !isnan(r.sec_since_prev) && 180.0 <= r.sec_since_prev < 360.0),
        ("> 360s", r -> !isnan(r.sec_since_prev) && r.sec_since_prev >= 360.0),
    )
    for (label, pred) in time_specs
        sub = filter(pred, fg_df)
        push!(rows, _eval_subgroup_row(sub, "Time Gap", label, 0, rng))
    end

    return DataFrame(rows)
end

# ---------------------------------------------------------------------------
# 4. Game-to-Game Overdispersion ("Hot Night / Cold Night") via Gauss-Hermite
# ---------------------------------------------------------------------------

function _gh_marginal_ll(
    game_y::Vector{Vector{Float64}},
    game_eta::Vector{Vector{Float64}},
    sigma::Float64,
    nodes::Vector{Float64},
    log_weights::Vector{Float64},
)::Float64
    if sigma <= 1e-9
        total = 0.0
        for g in 1:length(game_y)
            yg = game_y[g]
            eg = game_eta[g]
            @inbounds for t in 1:length(yg)
                e = eg[t]
                total += yg[t] * e - log1pexp(e)
            end
        end
        return total
    end

    Q = length(nodes)
    q_lls = Vector{Float64}(undef, Q)
    total = 0.0
    for g in 1:length(game_y)
        yg = game_y[g]
        eg = game_eta[g]
        nt = length(yg)
        for q in 1:Q
            shift = sigma * nodes[q]
            s = log_weights[q]
            @inbounds for t in 1:nt
                e = eg[t] + shift
                s += yg[t] * e - log1pexp(e)
            end
            q_lls[q] = s
        end
        total += logsumexp(q_lls)
    end
    return total
end

function _golden_maximize_1d(f, a::Float64, b::Float64; tol::Float64 = 1e-4)::Tuple{Float64, Float64}
    phi = (sqrt(5.0) - 1.0) / 2.0
    x1 = b - phi * (b - a)
    x2 = a + phi * (b - a)
    f1 = f(x1)
    f2 = f(x2)
    for _ in 1:40
        (b - a) < tol && break
        if f1 > f2
            b = x2
            x2 = x1
            f2 = f1
            x1 = b - phi * (b - a)
            f1 = f(x1)
        else
            a = x1
            x1 = x2
            f1 = f2
            x2 = a + phi * (b - a)
            f2 = f(x2)
        end
    end
    x_best = 0.5 * (a + b)
    return x_best, f(x_best)
end

"""
    analyze_game_overdispersion(df::DataFrame; min_shots_game=6, label="All FG",
                                logit_col=:xfg_logit) -> OverdispersionResult

Quantify game-to-game shooting variance ("Hot Night / Cold Night") beyond shot difficulty
and player skill:
1. Computes standardized Poisson-Binomial game residuals `Z_ig = (M_ig - sum p_igt) / sqrt(sum p_igt(1 - p_igt))`
   and dispersion ratio `mean(Z_ig^2)` (null expectation = 1.0).
2. Fits `logit(p_igt) = eta_igt + u_ig`, `u_ig ~ Normal(0, sigma_game^2)` using exact
   21-point Gauss-Hermite quadrature marginal likelihood, returning MLE `sigma_game`,
   profile-likelihood 95% CI, and boundary-adjusted LRT p-value.
"""
function analyze_game_overdispersion(
    df::DataFrame;
    min_shots_game::Int = 6,
    label::String = "All FG",
    logit_col::Symbol = :xfg_logit,
)::OverdispersionResult
    hasproperty(df, logit_col) || throw(ArgumentError("DataFrame missing column :$logit_col"))

    sdf = sort(df, [:player_id, :game_id, :play_order])
    ranges = _grouped_ranges(String.(sdf.player_id), String.(sdf.game_id))

    game_y = Vector{Float64}[]
    game_eta = Vector{Float64}[]
    z_vals = Float64[]
    n_shots_tot = 0
    sum_p = 0.0

    for rg in ranges
        length(rg) >= min_shots_game || continue
        yg = Float64[sdf.made[i] ? 1.0 : 0.0 for i in rg]
        eg = Float64[clamp(Float64(sdf[i, logit_col]), -7.0, 7.0) for i in rg]
        pg = Float64[logistic(e) for e in eg]
        mu = sum(pg)
        v = sum(p -> p * (1.0 - p), pg)
        v > 0.2 || continue

        push!(game_y, yg)
        push!(game_eta, eg)
        push!(z_vals, (sum(yg) - mu) / sqrt(v))
        n_shots_tot += length(rg)
        sum_p += mu
    end

    n_games = length(game_y)
    n_games >= 10 || throw(ArgumentError("Insufficient player-games ($n_games) with >= $min_shots_game attempts for $label"))

    disp_ratio = mean(z -> z^2, z_vals)
    mean_abs_z = mean(abs, z_vals)
    frac_gt_2 = mean(z -> abs(z) >= 1.96, z_vals)
    exp_gt_2 = 2.0 * ccdf(Normal(), 1.96)

    nodes, weights = _std_normal_gh_nodes(21)
    log_w = log.(weights)
    obj(s) = _gh_marginal_ll(game_y, game_eta, s, nodes, log_w)

    ll_null = obj(0.0)
    grid = collect(0.0:0.04:0.80)
    grid_vals = [obj(s) for s in grid]
    best_idx = argmax(grid_vals)
    lo = best_idx == 1 ? 0.0 : grid[best_idx - 1]
    hi = best_idx == length(grid) ? 1.2 : grid[best_idx + 1]

    sigma_hat, ll_opt = _golden_maximize_1d(obj, lo, hi; tol = 1e-4)
    if ll_opt <= ll_null
        sigma_hat = 0.0
        ll_opt = ll_null
    end

    lrt = max(0.0, 2.0 * (ll_opt - ll_null))
    pval = lrt > 0.0 ? 0.5 * ccdf(Chisq(1), lrt) : 1.0

    # Profile-likelihood 95% CI (threshold = ll_opt - 1.9207)
    thresh = ll_opt - 0.5 * quantile(Chisq(1), 0.95)
    ci_lo = 0.0
    if obj(0.0) < thresh && sigma_hat > 1e-4
        a, b = 0.0, sigma_hat
        for _ in 1:24
            m = 0.5 * (a + b)
            if obj(m) < thresh
                a = m
            else
                b = m
            end
        end
        ci_lo = 0.5 * (a + b)
    end

    ci_hi = sigma_hat
    upper = max(sigma_hat + 0.05, 0.8)
    while upper < 2.0 && obj(upper) >= thresh
        upper += 0.3
    end
    a, b = sigma_hat, upper
    for _ in 1:24
        m = 0.5 * (a + b)
        if obj(m) >= thresh
            a = m
        else
            b = m
        end
    end
    ci_hi = 0.5 * (a + b)

    base_p = clamp(sum_p / n_shots_tot, 0.05, 0.95)
    base_e = logit(base_p)
    plus_pp = 100.0 * (logistic(base_e + sigma_hat) - base_p)
    minus_pp = 100.0 * (logistic(base_e - sigma_hat) - base_p)

    return OverdispersionResult(
        label,
        n_games,
        n_shots_tot,
        min_shots_game,
        disp_ratio,
        mean_abs_z,
        frac_gt_2,
        exp_gt_2,
        sigma_hat,
        ci_lo,
        ci_hi,
        ll_null,
        ll_opt,
        lrt,
        pval,
        base_p,
        plus_pp,
        minus_pp,
        z_vals,
    )
end

# ---------------------------------------------------------------------------
# 5. 2-State Hidden Markov "Zone" Model (Forward + Forward-Backward)
# ---------------------------------------------------------------------------

function _hmm_forward_ll(
    y::AbstractVector{Bool},
    eta::Vector{Float64},
    ranges::Vector{UnitRange{Int}},
    p01::Float64,
    p11::Float64,
    gap::Float64,
)::Float64
    p10 = 1.0 - p11
    pi1 = p01 / max(p01 + p10, 1e-12)
    pi0 = 1.0 - pi1
    d1 = pi0 * gap
    d0 = -pi1 * gap

    lp0 = log(clamp(pi0, 1e-12, 1.0))
    lp1 = log(clamp(pi1, 1e-12, 1.0))
    lt00 = log(clamp(1.0 - p01, 1e-12, 1.0))
    lt01 = log(clamp(p01, 1e-12, 1.0))
    lt10 = log(clamp(p10, 1e-12, 1.0))
    lt11 = log(clamp(p11, 1e-12, 1.0))

    total_ll = 0.0
    for rg in ranges
        t0 = first(rg)
        t1 = last(rg)
        e0 = eta[t0] + d0
        e1 = eta[t0] + d1
        yk = y[t0] ? 1.0 : 0.0
        a0 = lp0 + (yk * e0 - log1pexp(e0))
        a1 = lp1 + (yk * e1 - log1pexp(e1))

        @inbounds for t in (t0 + 1):t1
            e0 = eta[t] + d0
            e1 = eta[t] + d1
            yk = y[t] ? 1.0 : 0.0
            em0 = yk * e0 - log1pexp(e0)
            em1 = yk * e1 - log1pexp(e1)

            na0 = logaddexp(a0 + lt00, a1 + lt10) + em0
            na1 = logaddexp(a0 + lt01, a1 + lt11) + em1
            a0 = na0
            a1 = na1
        end
        total_ll += logaddexp(a0, a1)
    end
    return total_ll
end

"""
    fit_zone_hmm(fg_df::DataFrame; min_shots_game=4, label="All FG") -> ZoneHMMResult

Fit a 2-state Hidden Markov "Zone" model (`Normal` vs. `Zone`) over chronological
within-game shot sequences:
`logit(p_igt) = xfg_logit_igt + delta(s_igt)`
where `s_igt in {0, 1}` follows a stationary Markov chain with transition probabilities
`p01 = P(Zone | Normal)` and `p11 = P(Zone | Zone)`, mean-centered offsets
`delta_1 = (1 - pi_zone) * gap` and `delta_0 = -pi_zone * gap` (`gap >= 0`).
Optimized via multi-start coordinate/pattern search over exact log-space Forward likelihood.
"""
function fit_zone_hmm(
    fg_df::DataFrame;
    min_shots_game::Int = 4,
    label::String = "All FG",
)::ZoneHMMResult
    hasproperty(fg_df, :xfg_logit) || throw(ArgumentError("fg_df must contain :xfg_logit; call fit_xfg_model! first"))

    sdf = sort(filter(r -> r.n_shots_game >= min_shots_game, fg_df), [:player_id, :game_id, :play_order])
    n_shots = nrow(sdf)
    n_shots >= 40 || throw(ArgumentError("Insufficient shots ($n_shots) for Zone HMM ($label)"))

    y = collect(Bool, sdf.made)
    eta = Float64[clamp(Float64(v), -7.0, 7.0) for v in sdf.xfg_logit]
    ranges = _grouped_ranges(String.(sdf.player_id), String.(sdf.game_id))
    n_games = length(ranges)

    # Null log-likelihood (gap = 0)
    ll_null = 0.0
    @inbounds for i in 1:n_shots
        yi = y[i] ? 1.0 : 0.0
        ll_null += yi * eta[i] - log1pexp(eta[i])
    end

    # Parameterize (u01, u11, ugap) -> p01 in [0.005, 0.50], p11 in [0.20, 0.96], gap in [0.0, 2.0]
    function unpack(theta)
        p01 = 0.005 + 0.495 * logistic(theta[1])
        p11 = 0.20 + 0.76 * logistic(theta[2])
        gap = 2.0 * logistic(theta[3])
        return p01, p11, gap
    end

    function eval_theta(theta)
        p01, p11, gap = unpack(theta)
        return _hmm_forward_ll(y, eta, ranges, p01, p11, gap)
    end

    # Coarse multi-start search
    starts = [
        (0.02, 0.70, 0.25),
        (0.05, 0.85, 0.40),
        (0.10, 0.80, 0.30),
        (0.03, 0.55, 0.15),
        (0.15, 0.65, 0.55),
    ]
    best_theta = [0.0, 0.0, -1.5]
    best_ll = ll_null

    for (sp01, sp11, sgap) in starts
        th = [
            logit(clamp((sp01 - 0.005) / 0.495, 0.02, 0.98)),
            logit(clamp((sp11 - 0.20) / 0.76, 0.02, 0.98)),
            logit(clamp(sgap / 2.0, 0.02, 0.98)),
        ]
        cur_ll = eval_theta(th)
        if cur_ll > best_ll
            best_ll = cur_ll
            best_theta = th
        end
    end

    # Pattern / coordinate refinement
    step = 0.6
    for _ in 1:25
        improved = false
        for dim in 1:3
            for dir in (-1.0, 1.0)
                cand = copy(best_theta)
                cand[dim] = clamp(cand[dim] + dir * step, -6.0, 6.0)
                cll = eval_theta(cand)
                if cll > best_ll + 1e-6
                    best_ll = cll
                    best_theta = cand
                    improved = true
                end
            end
        end
        if !improved
            step *= 0.55
            step < 0.015 && break
        end
    end

    p01, p11, gap = unpack(best_theta)
    if best_ll <= ll_null + 1e-6
        best_ll = ll_null
        gap = 0.0
    end

    pi_zone = p01 / max(p01 + (1.0 - p11), 1e-12)
    exp_dur = 1.0 / max(1.0 - p11, 1e-6)
    d1 = (1.0 - pi_zone) * gap
    d0 = -pi_zone * gap

    lrt = max(0.0, 2.0 * (best_ll - ll_null))
    pval = lrt > 0.0 ? ccdf(Chisq(3), lrt) : 1.0
    aic_null = -2.0 * ll_null
    aic_hmm = 6.0 - 2.0 * best_ll
    bic_null = -2.0 * ll_null
    bic_hmm = 3.0 * log(n_shots) - 2.0 * best_ll

    base_p = clamp(mean(logistic.(eta)), 0.05, 0.95)
    base_e = logit(base_p)
    norm_p = logistic(base_e + d0)
    zone_p = logistic(base_e + d1)
    boost_pp = 100.0 * (zone_p - norm_p)

    return ZoneHMMResult(
        label,
        n_games,
        n_shots,
        p01,
        p11,
        pi_zone,
        exp_dur,
        gap,
        d0,
        d1,
        ll_null,
        best_ll,
        lrt,
        pval,
        aic_null,
        aic_hmm,
        bic_null,
        bic_hmm,
        base_p,
        norm_p,
        zone_p,
        boost_pp,
        true,
    )
end

"""
    zone_posterior_trajectory(game_df::AbstractDataFrame, hmm::ZoneHMMResult) -> Vector{Float64}

Compute exact Forward-Backward smoothed posterior probabilities `P(s_t = Zone | y_{1:T})`
for every shot in a single player-game `DataFrame`.
"""
function zone_posterior_trajectory(game_df::AbstractDataFrame, hmm::ZoneHMMResult)::Vector{Float64}
    T = nrow(game_df)
    T == 0 && return Float64[]
    hmm.logit_gap <= 1e-6 && return fill(hmm.pi_zone, T)

    df = sort(game_df, :play_order)
    y = collect(Bool, df.made)
    eta = Float64[clamp(Float64(v), -7.0, 7.0) for v in df.xfg_logit]

    pi1 = hmm.pi_zone
    pi0 = 1.0 - pi1
    d0 = hmm.delta_normal
    d1 = hmm.delta_zone
    lt00 = log(clamp(1.0 - hmm.p01, 1e-12, 1.0))
    lt01 = log(clamp(hmm.p01, 1e-12, 1.0))
    lt10 = log(clamp(1.0 - hmm.p11, 1e-12, 1.0))
    lt11 = log(clamp(hmm.p11, 1e-12, 1.0))

    em0 = Vector{Float64}(undef, T)
    em1 = Vector{Float64}(undef, T)
    for t in 1:T
        yk = y[t] ? 1.0 : 0.0
        e0 = eta[t] + d0
        e1 = eta[t] + d1
        em0[t] = yk * e0 - log1pexp(e0)
        em1[t] = yk * e1 - log1pexp(e1)
    end

    alpha0 = Vector{Float64}(undef, T)
    alpha1 = Vector{Float64}(undef, T)
    alpha0[1] = log(clamp(pi0, 1e-12, 1.0)) + em0[1]
    alpha1[1] = log(clamp(pi1, 1e-12, 1.0)) + em1[1]
    for t in 2:T
        alpha0[t] = logaddexp(alpha0[t - 1] + lt00, alpha1[t - 1] + lt10) + em0[t]
        alpha1[t] = logaddexp(alpha0[t - 1] + lt01, alpha1[t - 1] + lt11) + em1[t]
    end

    beta0 = zeros(Float64, T)
    beta1 = zeros(Float64, T)
    for t in (T - 1):-1:1
        beta0[t] = logaddexp(lt00 + em0[t + 1] + beta0[t + 1], lt01 + em1[t + 1] + beta1[t + 1])
        beta1[t] = logaddexp(lt10 + em0[t + 1] + beta0[t + 1], lt11 + em1[t + 1] + beta1[t + 1])
    end

    post_zone = Vector{Float64}(undef, T)
    for t in 1:T
        g0 = alpha0[t] + beta0[t]
        g1 = alpha1[t] + beta1[t]
        post_zone[t] = exp(g1 - logaddexp(g0, g1))
    end
    return post_zone
end

"""
    fixed_effects_table(res::XFGModelResult) -> DataFrame

Return the logistic regression coefficient table from a fitted `XFGModelResult`.
"""
fixed_effects_table(res::XFGModelResult) = copy(res.coef_table)

"""
    fixed_effects_table(res::FGStreakResult) -> DataFrame

Return the `xfg_logit`-offset logistic regression coefficient table from `FGStreakResult`.
"""
fixed_effects_table(res::FGStreakResult) = copy(res.logistic_table)
