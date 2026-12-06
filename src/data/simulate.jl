# Synthetic longitudinal NBA career generator with known ground-truth parameters

"""
    simulate_shooting_careers(; kwargs...) -> DataFrame

Generate a realistic synthetic longitudinal NBA player-season dataset in canonical schema
with known true shooting-improvement parameters, binomial sampling noise, optional
season-level overdispersion, era drift, and survivorship dropout (where worse shooters exit
the league earlier).

Useful for statistical validation (verifying that Binomial GLMMs recover true within-player
improvement slopes while naive cross-sectional estimators suffer survivorship bias) and
offline automated tests.
"""
function simulate_shooting_careers(;
    n_players::Int = 350,
    max_seasons::Int = 14,
    start_season::Int = 2000,
    n_cohorts::Int = 12,
    beta_intercept_ft::Float64 = 1.05,
    beta_log_exp_ft::Float64 = 0.14,
    beta_era_ft::Float64 = 0.04,
    beta_intercept_3p::Float64 = -0.68,
    beta_log_exp_3p::Float64 = 0.10,
    beta_era_3p::Float64 = 0.06,
    sigma_intercept::Float64 = 0.48,
    sigma_slope::Float64 = 0.09,
    rho_int_slope::Float64 = -0.25,
    sigma_olre::Float64 = 0.0,
    survivorship_strength::Float64 = 1.8,
    rng::AbstractRNG = Random.default_rng(),
)::DataFrame
    positions = ["PG", "SG", "SF", "PF", "C"]
    pos_ft_offset = Dict("PG" => 0.30, "SG" => 0.22, "SF" => 0.05, "PF" => -0.18, "C" => -0.45)
    pos_3p_offset = Dict("PG" => 0.14, "SG" => 0.16, "SF" => 0.06, "PF" => -0.10, "C" => -0.35)
    pos_3par_base = Dict("PG" => 0.34, "SG" => 0.38, "SF" => 0.32, "PF" => 0.18, "C" => 0.06)

    # Correlated bivariate normal Cholesky for player (intercept, slope)
    L11 = sigma_intercept
    L21 = sigma_slope * rho_int_slope
    L22 = sigma_slope * sqrt(max(1.0 - rho_int_slope^2, 1e-8))

    rows = NamedTuple[]
    for i in 1:n_players
        pid = "sim_" * lpad(i, 4, '0')
        pname = "Sim Player " * lpad(i, 4, '0')
        pos = positions[rand(rng, 1:length(positions))]
        rookie_yr = start_season + rand(rng, 0:(n_cohorts - 1))
        entry_age = rand(rng, 19:23)

        z1 = randn(rng)
        z2 = randn(rng)
        b0_ft = L11 * z1
        b1_ft = L21 * z1 + L22 * z2

        z3 = randn(rng)
        z4 = randn(rng)
        b0_3p = 0.25 * z1 + 0.20 * z3
        b1_3p = 0.5 * b1_ft + 0.04 * z4

        # Determine career length with survivorship bias: better shooters stay longer
        skill_z = b0_ft / max(sigma_intercept, 1e-6)
        surv_logit = 0.35 + survivorship_strength * 0.45 * skill_z + 0.5 * randn(rng)
        expected_len = clamp(round(Int, 1 + (max_seasons - 1) * logistic(surv_logit)), 1, max_seasons)

        for exp_yr in 1:expected_len
            season = rookie_yr + exp_yr - 1
            age = entry_age + exp_yr - 1
            log_exp = log(exp_yr)
            season_c = (season - 2010) / 10.0

            olre_ft = sigma_olre > 0 ? sigma_olre * randn(rng) : 0.0
            olre_3p = sigma_olre > 0 ? sigma_olre * randn(rng) : 0.0

            eta_ft =
                beta_intercept_ft +
                pos_ft_offset[pos] +
                beta_log_exp_ft * log_exp +
                beta_era_ft * season_c +
                b0_ft +
                b1_ft * log_exp +
                olre_ft
            p_ft = logistic(eta_ft)

            eta_3p =
                beta_intercept_3p +
                pos_3p_offset[pos] +
                beta_log_exp_3p * log_exp +
                beta_era_3p * season_c +
                b0_3p +
                b1_3p * log_exp +
                olre_3p
            p_3p = logistic(eta_3p)

            games = clamp(round(Int, 62 + 15 * randn(rng)), 15, 82)
            minutes = clamp(games * (22.0 + 7.0 * randn(rng)), 120.0, 3200.0)

            fta = clamp(round(Int, (minutes / 36.0) * (3.6 + 1.5 * randn(rng))), 15, 750)
            ftm = rand(rng, Binomial(fta, p_ft))

            fga = clamp(round(Int, (minutes / 36.0) * (12.0 + 3.0 * randn(rng))), 40, 1800)
            three_par = clamp(
                pos_3par_base[pos] + 0.05 * log_exp + 0.06 * season_c + 0.05 * randn(rng),
                0.02,
                0.75,
            )
            fg3a = clamp(round(Int, fga * three_par), 0, fga)
            fg3m = fg3a > 0 ? rand(rng, Binomial(fg3a, p_3p)) : 0

            fg2a = fga - fg3a
            p_2p = clamp(0.49 - 0.005 * max(0, age - 28) + 0.04 * randn(rng), 0.30, 0.72)
            fg2m = fg2a > 0 ? rand(rng, Binomial(fg2a, p_2p)) : 0
            fgm = fg2m + fg3m
            pts = 2 * fg2m + 3 * fg3m + ftm

            push!(
                rows,
                (
                    player_id = pid,
                    player_name = pname,
                    season = season,
                    age = age,
                    rookie_season = rookie_yr,
                    position = pos,
                    games = games,
                    minutes = round(minutes; digits = 1),
                    fgm = fgm,
                    fga = fga,
                    fg3m = fg3m,
                    fg3a = fg3a,
                    ftm = ftm,
                    fta = fta,
                    points = pts,
                ),
            )
        end
    end

    df = DataFrame(rows)
    enrich_career_columns!(df; min_observed_season = start_season)
    return df
end
