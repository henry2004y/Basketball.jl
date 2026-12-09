# Individual player case studies (Stephen Curry, Giannis Antetokounmpo) & high-volume star table

"""
    PlayerCaseResult

Detailed 2024–25 hot-hand dossier for a single NBA star, including season shooting
profile, Heat Check difficulty shift after makes, difficulty-adjusted sequential hot hand,
free-throw paired contrast, game-level overdispersion, and shot-by-shot timelines for
their hottest and coldest games of the season.
"""
struct PlayerCaseResult
    player_name::String
    player_id::String
    n_games::Int
    fga::Int
    fgm::Int
    fg_pct::Float64
    fg3a::Int
    fg3m::Int
    fg3_pct::Float64
    three_pt_rate::Float64
    fta::Int
    ftm::Int
    ft_pct::Float64
    mean_dist::Float64
    mean_xfg::Float64
    raw_k1_diff_pp::Float64
    heat_check_k1_pp::Float64
    heat_check_dist_ft::Float64
    heat_check_3pr_pp::Float64
    debiased_resid_k1_pp::Float64
    resid_k1_p_value::Float64
    ft_pair_diff_pp::Float64
    ft_pair_n::Int
    dispersion_ratio::Float64
    sigma_game::Float64
    sigma_p_value::Float64
    hottest_game::DataFrame
    hottest_summary::NamedTuple
    coldest_game::DataFrame
    coldest_summary::NamedTuple
end

function _longest_make_streak(made::AbstractVector{Bool})::Int
    best = 0
    cur = 0
    for m in made
        if m
            cur += 1
            cur > best && (best = cur)
        else
            cur = 0
        end
    end
    return best
end

function _extract_game_dossier(
    gdf::DataFrame,
    hmm_res::ZoneHMMResult,
    n_mc::Int,
    rng::AbstractRNG,
)::Tuple{DataFrame, NamedTuple}
    df = sort(copy(gdf), :play_order)
    T = nrow(df)
    post = zone_posterior_trajectory(df, hmm_res)
    df.zone_prob = post
    df.cum_excess = cumsum(df.resid)

    obs_makes = sum(df.made)
    exp_makes = sum(df.xfg)
    excess = obs_makes - exp_makes
    max_streak = _longest_make_streak(Bool.(df.made))

    # Exact Monte Carlo probability under independent Bernoulli(xfg_t)
    xfg_v = Float64.(df.xfg)
    cnt_ge = 0
    cnt_le = 0
    for _ in 1:n_mc
        m_sim = 0
        @inbounds for t in 1:T
            m_sim += (rand(rng) < xfg_v[t]) ? 1 : 0
        end
        m_sim >= obs_makes && (cnt_ge += 1)
        m_sim <= obs_makes && (cnt_le += 1)
    end

    summary = (
        game_id = String(df.game_id[1]),
        game_date = String(df.game_date[1]),
        team_abbrev = String(df.team_abbrev[1]),
        opp_team_abbrev = String(df.opp_team_abbrev[1]),
        is_home = Bool(df.is_home[1]),
        fga = T,
        fgm = obs_makes,
        fg_pct = obs_makes / T,
        fg3a = count(df.is_three),
        fg3m = count(i -> df.is_three[i] && df.made[i], 1:T),
        expected_makes = exp_makes,
        excess_makes = excess,
        max_make_streak = max_streak,
        peak_zone_prob = maximum(post),
        prob_ge_obs = cnt_ge / n_mc,
        prob_le_obs = cnt_le / n_mc,
    )
    return df, summary
end

"""
    analyze_player_case(fg_df, ft_df, player_name, hmm_res; n_perm=1000,
                        min_game_fga=10, rng=MersenneTwister(47)) -> PlayerCaseResult

Build a complete hot-hand diagnostic dossier for `player_name` (e.g. `"Stephen Curry"` or
`"Giannis Antetokounmpo"`), covering season totals, Heat Check difficulty jump after a make,
conditional-Bernoulli residual test, within-trip FT contrast, game overdispersion, and
shot-by-shot HMM Zone timelines for their hottest and coldest nights of the season.
"""
function analyze_player_case(
    fg_df::DataFrame,
    ft_df::DataFrame,
    player_name::AbstractString,
    hmm_res::ZoneHMMResult;
    n_perm::Int = 1000,
    min_game_fga::Int = 10,
    rng::AbstractRNG = MersenneTwister(47),
)::PlayerCaseResult
    p_fg = sort(filter(r -> lowercase(strip(r.player_name)) == lowercase(strip(player_name)), fg_df), [:game_id, :play_order])
    nrow(p_fg) >= 15 || throw(ArgumentError("Insufficient FG attempts for player '$player_name' ($(nrow(p_fg)))"))

    p_ft = sort(filter(r -> lowercase(strip(r.player_name)) == lowercase(strip(player_name)), ft_df), [:game_id, :play_order])

    pid = String(p_fg.player_id[1])
    pname = String(p_fg.player_name[1])
    n_games = length(unique(p_fg.game_id))
    fga = nrow(p_fg)
    fgm = count(p_fg.made)
    fg3a = count(p_fg.is_three)
    fg3m = count(i -> p_fg.is_three[i] && p_fg.made[i], 1:fga)
    fta = nrow(p_ft)
    ftm = fta > 0 ? count(p_ft.made) : 0

    # Sequential k=1 contrast & Heat Check
    idx_h = findall(p_fg.prev_made .== 1)
    idx_c = findall(p_fg.prev_made .== 0)
    raw_k1 = (isempty(idx_h) || isempty(idx_c)) ? NaN : 100.0 * (mean(p_fg.made[idx_h]) - mean(p_fg.made[idx_c]))
    hc_k1 = (isempty(idx_h) || isempty(idx_c)) ? NaN : 100.0 * (mean(p_fg.xfg[idx_h]) - mean(p_fg.xfg[idx_c]))
    hc_dist = (isempty(idx_h) || isempty(idx_c)) ? NaN : mean(p_fg.shot_dist[idx_h]) - mean(p_fg.shot_dist[idx_c])
    hc_3pr = (isempty(idx_h) || isempty(idx_c)) ? NaN : 100.0 * (mean(p_fg.is_three[idx_h]) - mean(p_fg.is_three[idx_c]))

    # Conditional-Bernoulli null for player's own shot sequence
    rgs = _grouped_ranges(String.(p_fg.player_id), String.(p_fg.game_id))
    obs_res_k1 = _compute_k_contrast_from_games(collect(Bool, p_fg.made), Float64.(p_fg.resid), rgs, 1)
    xfg_v = Float64.(p_fg.xfg)
    y_sim = Vector{Bool}(undef, fga)
    r_sim = Vector{Float64}(undef, fga)
    null_sims = Float64[]
    sizehint!(null_sims, n_perm)
    for _ in 1:n_perm
        @inbounds for i in 1:fga
            mk = rand(rng) < xfg_v[i]
            y_sim[i] = mk
            r_sim[i] = (mk ? 1.0 : 0.0) - xfg_v[i]
        end
        d = _compute_k_contrast_from_games(y_sim, r_sim, rgs, 1)
        !isnan(d) && push!(null_sims, d)
    end
    deb_res_k1 = NaN
    res_p = NaN
    if !isnan(obs_res_k1) && !isempty(null_sims)
        nm = mean(null_sims)
        deb_res_k1 = 100.0 * (obs_res_k1 - nm)
        res_p = mean(x -> abs(x - nm) >= abs(obs_res_k1 - nm), null_sims)
    end

    # Free-throw paired contrast
    ft_pairs = findall(p_ft.is_pair_second)
    ft_pair_diff = NaN
    if !isempty(ft_pairs)
        s1 = Bool[p_ft.made[i - 1] for i in ft_pairs]
        s2 = Bool[p_ft.made[i] for i in ft_pairs]
        i1 = findall(s1)
        i0 = findall(.!s1)
        if !isempty(i1) && !isempty(i0)
            ft_pair_diff = 100.0 * (mean(s2[i1]) - mean(s2[i0]))
        end
    end

    # Game-level overdispersion
    ov = analyze_game_overdispersion(p_fg; min_shots_game = min(6, min_game_fga), label = pname)

    # Hottest and coldest games (minimum FGA threshold, fallback to max game FGA if needed)
    game_tbl = combine(
        groupby(p_fg, :game_id),
        nrow => :fga,
        :resid => sum => :excess_makes,
    )
    elig = filter(r -> r.fga >= min_game_fga, game_tbl)
    if nrow(elig) == 0
        elig = game_tbl
    end
    hot_gid = String(elig.game_id[argmax(elig.excess_makes)])
    cold_gid = String(elig.game_id[argmin(elig.excess_makes)])

    hot_df, hot_sum = _extract_game_dossier(filter(r -> r.game_id == hot_gid, p_fg), hmm_res, 4000, rng)
    cold_df, cold_sum = _extract_game_dossier(filter(r -> r.game_id == cold_gid, p_fg), hmm_res, 4000, rng)

    return PlayerCaseResult(
        pname,
        pid,
        n_games,
        fga,
        fgm,
        fgm / fga,
        fg3a,
        fg3m,
        fg3a > 0 ? fg3m / fg3a : NaN,
        fg3a / fga,
        fta,
        ftm,
        fta > 0 ? ftm / fta : NaN,
        mean(p_fg.shot_dist),
        mean(p_fg.xfg),
        raw_k1,
        hc_k1,
        hc_dist,
        hc_3pr,
        deb_res_k1,
        res_p,
        ft_pair_diff,
        length(ft_pairs),
        ov.dispersion_ratio,
        ov.sigma_game,
        ov.p_value,
        hot_df,
        hot_sum,
        cold_df,
        cold_sum,
    )
end

"""
    league_star_comparison(fg_df, ft_df; min_fga=900, n_perm=400,
                           rng=MersenneTwister(48)) -> DataFrame

Compare high-volume scorers (`FGA >= min_fga`, always retaining Stephen Curry and Giannis
Antetokounmpo) on shooting mix, Heat Check penalty (`Delta xFG` after a make),
difficulty-adjusted hot-hand contrast (`Delta resid`), and game-level volatility (`sigma_game`).
"""
function league_star_comparison(
    fg_df::DataFrame,
    ft_df::DataFrame;
    min_fga::Int = 900,
    n_perm::Int = 400,
    rng::AbstractRNG = MersenneTwister(48),
)::DataFrame
    counts = combine(groupby(fg_df, [:player_id, :player_name]), nrow => :fga)
    stars = filter(counts) do r
        r.fga >= min_fga ||
            lowercase(strip(r.player_name)) in ("stephen curry", "giannis antetokounmpo")
    end
    sort!(stars, :fga; rev = true)

    # Lightweight placeholder HMM just to avoid re-fitting per player
    dummy_hmm = ZoneHMMResult("StarTable", 1, 1, 0.05, 0.70, 0.14, 3.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.47, 0.47, 0.47, 0.0, true)

    rows = NamedTuple[]
    for r in eachrow(stars)
        p_fg = filter(x -> x.player_id == r.player_id, fg_df)
        nrow(p_fg) < 30 && continue
        c = analyze_player_case(fg_df, ft_df, r.player_name, dummy_hmm; n_perm = n_perm, min_game_fga = 8, rng = rng)
        push!(
            rows,
            (
                player_id = c.player_id,
                player_name = c.player_name,
                n_games = c.n_games,
                fga = c.fga,
                fg_pct = c.fg_pct,
                fg3_pct = c.fg3_pct,
                three_pt_rate = c.three_pt_rate,
                fta = c.fta,
                ft_pct = c.ft_pct,
                mean_dist = c.mean_dist,
                heat_check_k1_pp = c.heat_check_k1_pp,
                debiased_resid_k1_pp = c.debiased_resid_k1_pp,
                resid_k1_p_value = c.resid_k1_p_value,
                sigma_game = c.sigma_game,
                dispersion_ratio = c.dispersion_ratio,
                sigma_p_value = c.sigma_p_value,
            ),
        )
    end
    return DataFrame(rows)
end
