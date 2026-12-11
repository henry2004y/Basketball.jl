# Game-Theoretic Defensive Coverage Model, Phase Diagram, Fatigue Ceiling & Monte Carlo Win-Probability Simulation

"""
    CoverageGameParams

Immutable parameter specification for the defensive coverage game-theory model
comparing single coverage (`c = 0`) against hard double-teaming (`c = 1`) on
high-gravity stars.
"""
struct CoverageGameParams
    star_ppp_single::Float64
    pressure_drop::Float64
    pass_prob_0::Float64
    pass_prob_1::Float64
    tov_0::Float64
    tov_1::Float64
    teammate_ppp_base::Float64
    teammate_4v3_gain::Float64
    fatigue_k::Float64
    fatigue_u0::Float64
    team_poss::Int
    star_on_share::Float64
end

function CoverageGameParams(;
    star_ppp_single::Real = 1.24,
    pressure_drop::Real = 0.115,
    pass_prob_0::Real = 0.24,
    pass_prob_1::Real = 0.72,
    tov_0::Real = 0.095,
    tov_1::Real = 0.125,
    teammate_ppp_base::Real = 1.08,
    teammate_4v3_gain::Real = 0.15,
    fatigue_k::Real = 1.25,
    fatigue_u0::Real = 0.29,
    team_poss::Integer = 98,
    star_on_share::Real = 0.44,
)
    return CoverageGameParams(
        Float64(star_ppp_single),
        Float64(pressure_drop),
        Float64(pass_prob_0),
        Float64(pass_prob_1),
        Float64(tov_0),
        Float64(tov_1),
        Float64(teammate_ppp_base),
        Float64(teammate_4v3_gain),
        Float64(fatigue_k),
        Float64(fatigue_u0),
        Int(team_poss),
        Float64(star_on_share),
    )
end

"""
    evaluate_coverage_ppp(params::CoverageGameParams, c::Real)

Evaluate offensive expected points per possession (`team_ppp`), star scoring efficiency
(`star_ppp_eff`), teammate efficiency (`teammate_ppp_eff`), implied star solo usage
(`star_usage`), and star expected points (`star_expected_pts`) at defensive double-team
intensity `c ∈ [0, 1]`.
"""
function evaluate_coverage_ppp(params::CoverageGameParams, c::Real)
    cf = clamp(Float64(c), 0.0, 1.0)
    pass_p = params.pass_prob_0 + (params.pass_prob_1 - params.pass_prob_0) * cf
    tov_p = params.tov_0 + (params.tov_1 - params.tov_0) * cf
    solo_share_on = max(0.0, 1.0 - pass_p - tov_p)
    star_usage = params.star_on_share * (solo_share_on + tov_p)
    excess_u = max(0.0, star_usage - params.fatigue_u0)
    fatigue_pen = params.fatigue_k * excess_u^2

    star_ppp_eff = max(0.55, params.star_ppp_single - params.pressure_drop * cf - fatigue_pen)
    teammate_4v3_ppp = params.teammate_ppp_base + params.teammate_4v3_gain * cf

    # Active-star possessions (fraction star_on_share) vs rest-of-team possessions
    active_ppp = solo_share_on * star_ppp_eff + pass_p * teammate_4v3_ppp + tov_p * 0.0
    off_ppp = params.teammate_ppp_base
    team_ppp = params.star_on_share * active_ppp + (1.0 - params.star_on_share) * off_ppp

    star_expected_pts = params.team_poss * params.star_on_share * solo_share_on * star_ppp_eff
    return (
        coverage = cf,
        team_ppp = team_ppp,
        star_ppp_eff = star_ppp_eff,
        teammate_4v3_ppp = teammate_4v3_ppp,
        solo_share_on = solo_share_on,
        pass_prob = pass_p,
        tov_rate = tov_p,
        star_usage = star_usage,
        star_expected_pts = star_expected_pts,
    )
end

"""
    solve_optimal_coverage(params::CoverageGameParams; grid_n=101)

Find the defensive coverage intensity `c* ∈ [0, 1]` that minimizes expected team offensive
points per possession `PPP_team(c)`, and classify the equilibrium regime into
`"Single Coverage"`, `"Mixed/Dynamic"`, or `"Hard Double-Team"`.
"""
function solve_optimal_coverage(params::CoverageGameParams; grid_n::Int = 101)
    cs = range(0.0, 1.0; length = grid_n)
    evals = [evaluate_coverage_ppp(params, c) for c in cs]
    ppps = Float64[e.team_ppp for e in evals]
    best_idx = argmin(ppps)
    best = evals[best_idx]
    e0 = evals[1]
    e1 = evals[end]

    regime = if best.coverage <= 0.15
        "Single Coverage"
    elseif best.coverage >= 0.85
        "Hard Double-Team"
    else
        "Mixed/Dynamic"
    end

    # Break-even 4v3 teammate PPP at which single coverage equals hard double-team
    # Solve roughly by linear interpolation on teammate_4v3_gain
    gains = range(-0.05, 0.45; length = 101)
    diffs = Float64[]
    for g in gains
        p_test = CoverageGameParams(
            star_ppp_single = params.star_ppp_single,
            pressure_drop = params.pressure_drop,
            pass_prob_0 = params.pass_prob_0,
            pass_prob_1 = params.pass_prob_1,
            tov_0 = params.tov_0,
            tov_1 = params.tov_1,
            teammate_ppp_base = params.teammate_ppp_base,
            teammate_4v3_gain = g,
            fatigue_k = params.fatigue_k,
            fatigue_u0 = params.fatigue_u0,
            team_poss = params.team_poss,
            star_on_share = params.star_on_share,
        )
        push!(diffs, evaluate_coverage_ppp(p_test, 1.0).team_ppp - evaluate_coverage_ppp(p_test, 0.0).team_ppp)
    end
    idx_cross = findfirst(d -> d >= 0.0, diffs)
    breakeven_4v3_ppp = isnothing(idx_cross) ? NaN : params.teammate_ppp_base + gains[idx_cross]

    return (
        c_opt = best.coverage,
        regime = regime,
        opt_ppp = best.team_ppp,
        single_ppp = e0.team_ppp,
        double_ppp = e1.team_ppp,
        ppp_saved_vs_single = e0.team_ppp - best.team_ppp,
        double_minus_single = e1.team_ppp - e0.team_ppp,
        star_pts_single = e0.star_expected_pts,
        star_pts_double = e1.star_expected_pts,
        breakeven_4v3_ppp = breakeven_4v3_ppp,
    )
end

"""
    compute_coverage_phase_diagram(base_params::CoverageGameParams;
        star_ppp_grid=range(1.05, 1.38; length=45),
        teammate_4v3_grid=range(1.04, 1.38; length=45))

Compute the 2D optimal coverage phase diagram over `(star_ppp_single, teammate_4v3_ppp)`
and return grid matrices `(c_opt_mat, double_minus_single_mat)` plus projected real-world
archetypes (`Curry + Draymond + Shooters`, `Curry + Non-Shooters`, `SGA + OKC`,
`Luka + LAL`, `KD + HOU`, `Edwards + MIN`).
"""
function compute_coverage_phase_diagram(
    base_params::CoverageGameParams;
    star_ppp_grid = range(1.05, 1.38; length = 45),
    teammate_4v3_grid = range(1.04, 1.38; length = 45),
)
    xs = collect(Float64, star_ppp_grid)
    ys = collect(Float64, teammate_4v3_grid)
    nx, ny = length(xs), length(ys)
    c_opt_mat = Matrix{Float64}(undef, nx, ny)
    diff_mat = Matrix{Float64}(undef, nx, ny)

    for (i, sppp) in enumerate(xs)
        for (j, t4v3) in enumerate(ys)
            gain = t4v3 - base_params.teammate_ppp_base
            p = CoverageGameParams(
                star_ppp_single = sppp,
                pressure_drop = base_params.pressure_drop,
                pass_prob_0 = base_params.pass_prob_0,
                pass_prob_1 = base_params.pass_prob_1,
                tov_0 = base_params.tov_0,
                tov_1 = base_params.tov_1,
                teammate_ppp_base = base_params.teammate_ppp_base,
                teammate_4v3_gain = gain,
                fatigue_k = base_params.fatigue_k,
                fatigue_u0 = base_params.fatigue_u0,
                team_poss = base_params.team_poss,
                star_on_share = base_params.star_on_share,
            )
            sol = solve_optimal_coverage(p)
            c_opt_mat[i, j] = sol.c_opt
            diff_mat[i, j] = sol.double_minus_single
        end
    end

    # Archetype projections
    archetype_specs = [
        ("Curry + Draymond + Shooters", 1.29, 1.29, 0.44),
        ("Curry + Non-Shooters (Box-and-1)", 1.29, 1.11, 0.44),
        ("SGA + OKC 5-Out", 1.25, 1.26, 0.48),
        ("Luka + LAL Spacing", 1.24, 1.23, 0.50),
        ("KD + HOU (Amen Non-Shooter)", 1.23, 1.13, 0.42),
        ("Edwards + MIN (Gobert Rim Void)", 1.21, 1.14, 0.45),
    ]
    arch_rows = NamedTuple[]
    for (lbl, sppp, t4v3, share) in archetype_specs
        p = CoverageGameParams(
            star_ppp_single = sppp,
            pressure_drop = base_params.pressure_drop,
            pass_prob_0 = base_params.pass_prob_0,
            pass_prob_1 = base_params.pass_prob_1,
            tov_0 = base_params.tov_0,
            tov_1 = base_params.tov_1,
            teammate_ppp_base = base_params.teammate_ppp_base,
            teammate_4v3_gain = t4v3 - base_params.teammate_ppp_base,
            fatigue_k = base_params.fatigue_k,
            fatigue_u0 = base_params.fatigue_u0,
            team_poss = base_params.team_poss,
            star_on_share = share,
        )
        sol = solve_optimal_coverage(p)
        push!(
            arch_rows,
            (
                archetype = lbl,
                star_ppp_single = sppp,
                teammate_4v3_ppp = t4v3,
                c_opt = sol.c_opt,
                regime = sol.regime,
                single_ortg = 100.0 * sol.single_ppp,
                double_ortg = 100.0 * sol.double_ppp,
                ortg_diff_double_minus_single = 100.0 * sol.double_minus_single,
                star_pts_single = sol.star_pts_single,
            ),
        )
    end

    return (
        star_ppp_grid = xs,
        teammate_4v3_grid = ys,
        c_opt_mat = c_opt_mat,
        double_minus_single_mat = diff_mat,
        archetypes = DataFrame(arch_rows),
    )
end

"""
    compute_fatigue_ceiling_curve(base_params::CoverageGameParams; fga_grid=12:2:42) -> DataFrame

Trace the 48-minute volume-efficiency ceiling of a solo star under single coverage,
computing implied usage, fatigue efficiency decay, expected star points, and implied
team offensive rating across shot volumes from `12` to `42` scoring possessions.
"""
function compute_fatigue_ceiling_curve(
    base_params::CoverageGameParams;
    fga_grid = 12:2:42,
)::DataFrame
    rows = NamedTuple[]
    for shots in fga_grid
        u = clamp(Float64(shots) / base_params.team_poss, 0.10, 0.52)
        excess = max(0.0, u - base_params.fatigue_u0)
        eff_ppp = max(0.60, base_params.star_ppp_single - base_params.fatigue_k * excess^2)
        star_pts = Float64(shots) * eff_ppp
        # Teammates take remaining possessions at 4v4 base PPP (with slight spacing drag at ultra-high usage)
        rem_poss = max(0.0, base_params.team_poss * (1.0 - u - base_params.tov_0 * 0.45))
        team_pts = star_pts + rem_poss * base_params.teammate_ppp_base
        team_ortg = 100.0 * team_pts / base_params.team_poss
        push!(
            rows,
            (
                star_scoring_poss = Int(shots),
                star_usage_pct = 100.0 * u,
                star_ppp = eff_ppp,
                star_expected_pts = star_pts,
                team_expected_pts = team_pts,
                team_ortg = team_ortg,
            ),
        )
    end
    return DataFrame(rows)
end

function _sample_possession_pts(rng::AbstractRNG, target_ppp::Float64, p3_weight::Float64, tov_p::Float64)::Int
    # Mixture over {0, 2, 3} with turnover rate tov_p and 3pt-to-2pt share p3_weight
    p_score = clamp(1.0 - tov_p, 0.50, 0.95)
    # Match target_ppp = p_score * ((1 - p3_weight) * 2 * m2 + p3_weight * 3 * m3)
    # Use clean realistic 2pt/3pt hit rates calibrated to exact target_ppp
    denom = 2.0 * (1.0 - p3_weight) + 3.0 * p3_weight
    make_prob = clamp(target_ppp / denom, 0.15, 0.85)
    u = rand(rng)
    if u < tov_p
        return 0
    end
    # Conditional on non-turnover, scale make probability so unconditional E[pts] == target_ppp
    eff_make = clamp(target_ppp / (denom * (1.0 - tov_p)), 0.15, 0.92)
    is_three = rand(rng) < p3_weight
    return rand(rng) < eff_make ? (is_three ? 3 : 2) : 0
end

"""
    simulate_coverage_winprob(params::CoverageGameParams;
        opp_net_diffs=-8.0:2.0:8.0, coverages=(0.0, 0.5, 1.0),
        n_games=4000, rng=MersenneTwister(2026)) -> DataFrame

Run possession-by-possession Monte Carlo full-game simulations (`team_poss` possessions/game)
with game-level shooting variance (`σ_game = 0.065` PPP) across team quality differentials
`opp_net_diff = Defense_Baseline_ORtg - Offense_Baseline_ORtg` (positive = defense is favorite,
negative = defense is underdog). Quantifies how single coverage controls variance for favorites
while extreme double-teaming alters upset tail probabilities for underdogs.
"""
function simulate_coverage_winprob(
    params::CoverageGameParams;
    opp_net_diffs = -8.0:2.0:8.0,
    coverages = (0.0, 0.5, 1.0),
    n_games::Int = 4000,
    rng::AbstractRNG = MersenneTwister(2026),
)::DataFrame
    rows = NamedTuple[]
    T = params.team_poss
    # Baseline opposing defense (how well the defending team itself scores on offense)
    base_def_team_ortg = 113.5

    for c in coverages
        ev = evaluate_coverage_ppp(params, c)
        # Single coverage concentrates shots on the star (high star 40+ rate) while keeping
        # 4v4 half-court defense structured (lower team game-to-game SD).
        # Hard double-teaming suppresses star 40+ explosions, but scramble rotations,
        # corner-3 variance, and blitz turnovers widen game-to-game variance.
        p3_star = 0.52 - 0.14 * c
        p3_role = 0.34 + 0.12 * c
        σ_off_game = 0.024 + 0.088 * c
        σ_def_game = 0.045

        for net_diff in opp_net_diffs
            # Defense's own offensive rating relative to opponent baseline
            def_team_own_ppp = (base_def_team_ortg + net_diff) / 100.0
            wins = 0
            pts_allowed = Vector{Float64}(undef, n_games)
            star_40plus = 0

            for g in 1:n_games
                game_shift_off = randn(rng) * σ_off_game
                game_shift_def = randn(rng) * σ_def_game
                star_ppp_g = clamp(ev.star_ppp_eff + game_shift_off, 0.65, 1.75)
                tm_ppp_g = clamp(ev.teammate_4v3_ppp + game_shift_off * (0.65 + 0.35 * c), 0.70, 1.65)
                off_rest_ppp_g = clamp(params.teammate_ppp_base + game_shift_off * 0.7, 0.70, 1.55)
                def_own_ppp_g = clamp(def_team_own_ppp + game_shift_def, 0.75, 1.55)

                off_pts = 0
                star_pts = 0
                def_pts = 0
                n_active = round(Int, T * params.star_on_share)
                for p in 1:T
                    if p <= n_active
                        u = rand(rng)
                        if u < ev.tov_rate
                            # Turnover
                        elseif u < ev.tov_rate + ev.solo_share_on
                            pts = _sample_possession_pts(rng, star_ppp_g, p3_star, 0.0)
                            off_pts += pts
                            star_pts += pts
                        else
                            off_pts += _sample_possession_pts(rng, tm_ppp_g, p3_role, 0.08)
                        end
                    else
                        off_pts += _sample_possession_pts(rng, off_rest_ppp_g, 0.36, 0.11)
                    end
                    def_pts += _sample_possession_pts(rng, def_own_ppp_g, 0.38, 0.12)
                end

                pts_allowed[g] = Float64(off_pts)
                star_pts >= 40 && (star_40plus += 1)
                if def_pts > off_pts
                    wins += 1
                elseif def_pts == off_pts
                    # Overtime coin flip weighted by net_diff
                    rand(rng) < (0.5 + 0.02 * net_diff) && (wins += 1)
                end
            end

            label = c <= 0.15 ? "Single Coverage (c=0)" : (c >= 0.85 ? "Hard Double-Team (c=1)" : "Mixed/Dynamic (c=0.5)")
            push!(
                rows,
                (
                    opp_net_diff = Float64(net_diff),
                    coverage = Float64(c),
                    strategy = label,
                    mean_pts_allowed = mean(pts_allowed),
                    sd_pts_allowed = std(pts_allowed),
                    star_40plus_pct = 100.0 * star_40plus / n_games,
                    defense_win_prob = 100.0 * wins / n_games,
                ),
            )
        end
    end
    return DataFrame(rows)
end
