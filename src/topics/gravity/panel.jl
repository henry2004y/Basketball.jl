# Player, Playoff-Shift, Lineup, and Star-Game Panel Builders for Basketball.Gravity

const GRAVITY_ARCHETYPES = (
    "Dual-Threat High-Gravity Hub",
    "Off-Ball Shooter Gravity",
    "Neutral Spacer",
    "4v3 Playmaking Void",
    "Rim-Running/Defensive Void",
)

function _classify_gravity_archetype(
    g_tot::Float64,
    on_p::Float64,
    off_p::Float64,
    pot_ast_36::Float64,
)::String
    if g_tot >= 6.0
        if on_p >= 8.0 && (off_p - on_p) < 5.5
            return "Dual-Threat High-Gravity Hub"
        else
            return "Off-Ball Shooter Gravity"
        end
    elseif g_tot <= -2.0
        return pot_ast_36 >= 6.0 ? "4v3 Playmaking Void" : "Rim-Running/Defensive Void"
    else
        return "Neutral Spacer"
    end
end

function _safe_div(num::Real, den::Real, fallback::Float64 = 0.0)::Float64
    d = Float64(den)
    return d > 1e-9 ? Float64(num) / d : fallback
end

function _parse_group_player_ids(gid::AbstractString)::Vector{String}
    parts = split(strip(String(gid)), '-'; keepempty = false)
    return String[String(p) for p in parts if !isempty(p)]
end

"""
    build_player_gravity_panel(data::NamedTuple; min_minutes=150.0) -> DataFrame

Join player base/advanced stats, optical tracking (catch-and-shoot, pull-up, passing,
drives, speed/distance), NBA×AWS `Shot Quality`, and official NBA×AWS `Gravity`
on `(season, season_type, player_id)`. Retains all players meeting `min_minutes`
(default `150.0` for regular-season and `40.0` for playoffs) and marks whether official
`Gravity` was observed (`gravity_observed::Bool`).
"""
function build_player_gravity_panel(data::NamedTuple; min_minutes::Float64 = 150.0)::DataFrame
    pb = copy(data.player_base)
    filter!(
        r -> (r.season_type == "regular" && r.min >= min_minutes) ||
             (r.season_type == "playoffs" && r.min >= min(40.0, 0.3 * min_minutes)),
        pb,
    )
    nrow(pb) == 0 && return DataFrame()

    pa = select(
        data.player_adv,
        :season,
        :season_type,
        :player_id,
        :off_rating,
        :def_rating,
        :net_rating,
        :ast_pct,
        :tm_tov_pct,
        :efg_pct,
        :ts_pct,
        :usg_pct,
        :pie,
        :poss,
    )
    cs = data.tracking_cs
    pu = data.tracking_pu
    ps = data.tracking_pass
    dr = data.tracking_drives
    sp = data.tracking_speed
    sq = select(
        data.shot_quality,
        :season,
        :season_type,
        :player_id,
        :position,
        :fga => :sq_fga,
        :fg3a => :sq_fg3a,
        :avg_shot_quality,
        :avg_shot_quality_2pt,
        :avg_shot_quality_3pt,
        :fg_pct_above_expected,
        :fg3_pct_above_expected,
        :avg_defensive_hand_height,
        :avg_defender_ball_distance,
        :avg_shooter_speed,
        :avg_rotation_degrees,
        :avg_defender_pressure_score,
    )
    gr = select(
        data.gravity,
        :season,
        :season_type,
        :player_id,
        :frames => :grav_frames,
        :gravity_score,
        :avg_gravity_score,
        :on_ball_perimeter_gravity_score,
        :off_ball_perimeter_gravity_score,
        :on_ball_interior_gravity_score,
        :off_ball_interior_gravity_score,
    )

    df = leftjoin(pb, pa; on = [:season, :season_type, :player_id])
    for tbl in (cs, pu, ps, dr, sp, sq, gr)
        df = leftjoin(df, tbl; on = [:season, :season_type, :player_id])
    end

    n = nrow(df)
    gravity_observed = Bool[!ismissing(df.gravity_score[i]) && isfinite(Float64(df.gravity_score[i])) for i in 1:n]
    sq_observed = Bool[!ismissing(df.avg_shot_quality[i]) && isfinite(Float64(df.avg_shot_quality[i])) for i in 1:n]

    float_fill_cols = (
        :off_rating, :def_rating, :net_rating, :ast_pct, :tm_tov_pct, :efg_pct, :ts_pct, :usg_pct, :pie, :poss,
        :cs_fgm, :cs_fga, :cs_fg3m, :cs_fg3a, :cs_efg_pct,
        :pu_fgm, :pu_fga, :pu_fg3m, :pu_fg3a, :pu_efg_pct,
        :passes_made, :passes_received, :secondary_ast, :potential_ast, :ast_pts_created,
        :drives, :drive_fga, :drive_pts, :drive_passes, :drive_ast, :drive_tov,
        :dist_miles_off, :dist_miles_def, :avg_speed_off, :avg_speed_def,
    )
    for col in float_fill_cols
        df[!, col] = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df[!, col]]
    end

    df.position = String[ismissing(v) || isempty(String(v)) ? "UNK" : String(v) for v in df.position]
    df.gravity_observed = gravity_observed
    df.sq_observed = sq_observed

    for col in (
        :gravity_score,
        :avg_gravity_score,
        :on_ball_perimeter_gravity_score,
        :off_ball_perimeter_gravity_score,
        :on_ball_interior_gravity_score,
        :off_ball_interior_gravity_score,
        :avg_shot_quality,
        :avg_shot_quality_2pt,
        :avg_shot_quality_3pt,
        :fg_pct_above_expected,
        :fg3_pct_above_expected,
        :avg_defensive_hand_height,
        :avg_defender_ball_distance,
        :avg_shooter_speed,
        :avg_rotation_degrees,
        :avg_defender_pressure_score,
    )
        df[!, col] = Float64[ismissing(v) ? NaN : Float64(v) for v in df[!, col]]
    end

    # Per-36 and rate features
    mins = df.min
    df.pts_per36 = Float64[36.0 * _safe_div(df.pts[i], mins[i]) for i in 1:n]
    df.fga_per36 = Float64[36.0 * _safe_div(df.fga[i], mins[i]) for i in 1:n]
    df.fg3a_per36 = Float64[36.0 * _safe_div(df.fg3a[i], mins[i]) for i in 1:n]
    df.fta_per36 = Float64[36.0 * _safe_div(df.fta[i], mins[i]) for i in 1:n]
    df.ast_per36 = Float64[36.0 * _safe_div(df.ast[i], mins[i]) for i in 1:n]
    df.tov_per36 = Float64[36.0 * _safe_div(df.tov[i], mins[i]) for i in 1:n]
    df.fg3_pct = Float64[_safe_div(df.fg3m[i], df.fg3a[i]) for i in 1:n]
    df.fg3a_rate = Float64[_safe_div(df.fg3a[i], df.fga[i]) for i in 1:n]
    df.cs_fg3a_per36 = Float64[36.0 * _safe_div(df.cs_fg3a[i], mins[i]) for i in 1:n]
    df.pu_fg3a_per36 = Float64[36.0 * _safe_div(df.pu_fg3a[i], mins[i]) for i in 1:n]
    df.pu_fga_per36 = Float64[36.0 * _safe_div(df.pu_fga[i], mins[i]) for i in 1:n]
    df.drives_per36 = Float64[36.0 * _safe_div(df.drives[i], mins[i]) for i in 1:n]
    df.potential_ast_per36 = Float64[36.0 * _safe_div(df.potential_ast[i], mins[i]) for i in 1:n]
    df.passes_made_per36 = Float64[36.0 * _safe_div(df.passes_made[i], mins[i]) for i in 1:n]
    df.passes_rec_per36 = Float64[36.0 * _safe_div(df.passes_received[i], mins[i]) for i in 1:n]
    df.dist_off_per36 = Float64[36.0 * _safe_div(df.dist_miles_off[i], mins[i]) for i in 1:n]

    # Placeholder effective gravity columns (populated by enrich_imputed_gravity!)
    df.gravity_pred = copy(df.gravity_score)
    df.on_ball_perim_pred = copy(df.on_ball_perimeter_gravity_score)
    df.off_ball_perim_pred = copy(df.off_ball_perimeter_gravity_score)
    df.gravity_eff = Float64[isnan(v) ? 0.0 : v for v in df.gravity_score]
    df.on_ball_perim_eff = Float64[isnan(v) ? 0.0 : v for v in df.on_ball_perimeter_gravity_score]
    df.off_ball_perim_eff = Float64[isnan(v) ? 0.0 : v for v in df.off_ball_perimeter_gravity_score]
    df.is_imputed = .!df.gravity_observed
    df.archetype = String[
        df.gravity_observed[i] ?
        _classify_gravity_archetype(
            df.gravity_score[i],
            df.on_ball_perimeter_gravity_score[i],
            df.off_ball_perimeter_gravity_score[i],
            df.potential_ast_per36[i],
        ) : "Unqualified"
        for i in 1:n
    ]

    return df
end

const IMPUTATION_FEATURES = (
    :usg_pct,
    :ts_pct,
    :pts_per36,
    :fg3a_per36,
    :fg3_pct,
    :fg3a_rate,
    :cs_fg3a_per36,
    :pu_fga_per36,
    :pu_fg3a_per36,
    :drives_per36,
    :potential_ast_per36,
    :passes_rec_per36,
    :avg_speed_off,
    :fta_per36,
)

function _fit_ridge_standardized(X::Matrix{Float64}, y::Vector{Float64}, lambda::Float64)
    n, p = size(X)
    μ_x = vec(mean(X; dims = 1))
    σ_x = vec(std(X; dims = 1))
    σ_x = Float64[s < 1e-9 ? 1.0 : s for s in σ_x]
    Xs = (X .- μ_x') ./ σ_x'
    μ_y = mean(y)
    yc = y .- μ_y
    A = Xs' * Xs + lambda * Matrix{Float64}(I, p, p)
    β = A \ (Xs' * yc)
    return (μ_x = μ_x, σ_x = σ_x, μ_y = μ_y, β = β)
end

function _predict_ridge(fit, X::Matrix{Float64})::Vector{Float64}
    Xs = (X .- fit.μ_x') ./ fit.σ_x'
    return fit.μ_y .+ Xs * fit.β
end

function _build_feature_matrix(df::AbstractDataFrame, cols::Tuple{Vararg{Symbol}})::Matrix{Float64}
    n = nrow(df)
    p = length(cols)
    X = Matrix{Float64}(undef, n, p)
    for (j, c) in enumerate(cols)
        col = df[!, c]
        for i in 1:n
            v = Float64(col[i])
            X[i, j] = isfinite(v) ? v : 0.0
        end
    end
    return X
end

"""
    fit_gravity_imputation_model(panel::DataFrame; k_folds=5, lambda=10.0, rng=MersenneTwister(2026))

Fit standardized Ridge regression models on qualified regular-season players to predict
`gravity_score`, `on_ball_perimeter_gravity_score`, and `off_ball_perimeter_gravity_score`
from tracking + shooting + usage features. Evaluates `k_folds` out-of-sample CV `R²` and `RMSE`.
"""
function fit_gravity_imputation_model(
    panel::DataFrame;
    k_folds::Int = 5,
    lambda::Float64 = 10.0,
    rng::AbstractRNG = MersenneTwister(2026),
)
    train_df = panel[(panel.gravity_observed .== true) .& (panel.season_type .== "regular"), :]
    nrow(train_df) >= 20 || throw(ArgumentError("Insufficient qualified observations for gravity model: $(nrow(train_df))"))

    X = _build_feature_matrix(train_df, IMPUTATION_FEATURES)
    n = nrow(train_df)
    k = min(k_folds, max(2, div(n, 5)))
    perm = randperm(rng, n)
    fold_ids = [mod1(idx, k) for idx in 1:n]
    folds = similar(fold_ids)
    for (pos, orig_i) in enumerate(perm)
        folds[orig_i] = fold_ids[pos]
    end

    targets = (
        total = (:gravity_score, Float64.(train_df.gravity_score)),
        on_perim = (:on_ball_perimeter_gravity_score, Float64.(train_df.on_ball_perimeter_gravity_score)),
        off_perim = (:off_ball_perimeter_gravity_score, Float64.(train_df.off_ball_perimeter_gravity_score)),
    )

    fits = Dict{Symbol, Any}()
    cv_metrics = Dict{Symbol, NamedTuple{(:r2_cv, :rmse_cv, :mae_cv, :r2_in), NTuple{4, Float64}}}()

    for (key, (_, y)) in pairs(targets)
        oof = similar(y)
        for f in 1:k
            tr_mask = folds .!= f
            va_mask = folds .== f
            fit_f = _fit_ridge_standardized(X[tr_mask, :], y[tr_mask], lambda)
            oof[va_mask] = _predict_ridge(fit_f, X[va_mask, :])
        end
        full_fit = _fit_ridge_standardized(X, y, lambda)
        yhat_in = _predict_ridge(full_fit, X)
        ss_tot = sum((y .- mean(y)).^2)
        ss_res_cv = sum((y .- oof).^2)
        ss_res_in = sum((y .- yhat_in).^2)
        r2_cv = ss_tot > 0 ? 1.0 - ss_res_cv / ss_tot : 0.0
        r2_in = ss_tot > 0 ? 1.0 - ss_res_in / ss_tot : 0.0
        rmse_cv = sqrt(mean((y .- oof).^2))
        mae_cv = mean(abs.(y .- oof))
        fits[key] = full_fit
        cv_metrics[key] = (r2_cv = r2_cv, rmse_cv = rmse_cv, mae_cv = mae_cv, r2_in = r2_in)
    end

    importance = DataFrame(
        feature = String.(collect(IMPUTATION_FEATURES)),
        beta_total = Float64.(fits[:total].β),
        beta_on_perim = Float64.(fits[:on_perim].β),
        beta_off_perim = Float64.(fits[:off_perim].β),
    )
    importance.abs_total = abs.(importance.beta_total)
    sort!(importance, :abs_total; rev = true)

    return (
        features = IMPUTATION_FEATURES,
        lambda = lambda,
        n_train = n,
        k_folds = k,
        fits = fits,
        cv_metrics = cv_metrics,
        importance = importance,
    )
end

"""
    enrich_imputed_gravity!(panel::DataFrame, imp_model) -> DataFrame

Populate `gravity_pred`, `gravity_eff` (observed if available, otherwise out-of-sample
model prediction), `on_ball_perim_eff`, `off_ball_perim_eff`, and `archetype` on `panel`.
"""
function enrich_imputed_gravity!(panel::DataFrame, imp_model)::DataFrame
    nrow(panel) == 0 && return panel
    X = _build_feature_matrix(panel, imp_model.features)
    p_tot = _predict_ridge(imp_model.fits[:total], X)
    p_on = _predict_ridge(imp_model.fits[:on_perim], X)
    p_off = _predict_ridge(imp_model.fits[:off_perim], X)

    panel.gravity_pred = p_tot
    panel.on_ball_perim_pred = p_on
    panel.off_ball_perim_pred = p_off

    n = nrow(panel)
    for i in 1:n
        if panel.gravity_observed[i]
            panel.gravity_eff[i] = panel.gravity_score[i]
            panel.on_ball_perim_eff[i] = panel.on_ball_perimeter_gravity_score[i]
            panel.off_ball_perim_eff[i] = panel.off_ball_perimeter_gravity_score[i]
        else
            panel.gravity_eff[i] = p_tot[i]
            panel.on_ball_perim_eff[i] = p_on[i]
            panel.off_ball_perim_eff[i] = p_off[i]
        end
        panel.archetype[i] = _classify_gravity_archetype(
            panel.gravity_eff[i],
            panel.on_ball_perim_eff[i],
            panel.off_ball_perim_eff[i],
            panel.potential_ast_per36[i],
        )
    end
    return panel
end

"""
    build_playoff_gravity_shift(data::NamedTuple; season=2026) -> DataFrame

Match players observed in both Regular Season and Playoffs within `season` and compute
gravity escalation (`delta_total`, `delta_on_perim`, `delta_off_perim`).
"""
function build_playoff_gravity_shift(data::NamedTuple; season::Int = 2026)::DataFrame
    g = data.gravity[data.gravity.season .== season, :]
    reg = g[g.season_type .== "regular", :]
    po = g[g.season_type .== "playoffs", :]
    (nrow(reg) == 0 || nrow(po) == 0) && return DataFrame()

    reg_sub = select(
        reg,
        :player_id,
        :player_name => :player_name_reg,
        :team_abbreviation => :team_reg,
        :games_played => :gp_reg,
        :gravity_score => :grav_reg,
        :on_ball_perimeter_gravity_score => :on_perim_reg,
        :off_ball_perimeter_gravity_score => :off_perim_reg,
    )
    po_sub = select(
        po,
        :player_id,
        :player_name,
        :team_abbreviation,
        :games_played => :gp_po,
        :minutes => :min_pg_po,
        :gravity_score => :grav_po,
        :on_ball_perimeter_gravity_score => :on_perim_po,
        :off_ball_perimeter_gravity_score => :off_perim_po,
    )
    joined = innerjoin(reg_sub, po_sub; on = :player_id)
    nrow(joined) == 0 && return DataFrame()

    joined.delta_total = joined.grav_po .- joined.grav_reg
    joined.delta_on_perim = joined.on_perim_po .- joined.on_perim_reg
    joined.delta_off_perim = joined.off_perim_po .- joined.off_perim_reg
    sort!(joined, :grav_po; rev = true)
    return joined
end

"""
    build_lineup_gravity_panel(data::NamedTuple, player_panel::DataFrame; group_quantity=5, min_poss=40.0, season_type="regular") -> DataFrame

Map player-level effective gravity, observation flags, and potential-assist playmaking rates
onto `group_quantity`-man lineups (default 5-man lineups) and compute additive, extreme-value,
and negative-gravity playmaking interaction features.
"""
function build_lineup_gravity_panel(
    data::NamedTuple,
    player_panel::DataFrame;
    group_quantity::Int = 5,
    min_poss::Float64 = 40.0,
    season_type::AbstractString = "regular",
)::DataFrame
    adv = data.lineups_adv[(data.lineups_adv.group_quantity .== group_quantity) .&
                           (data.lineups_adv.season_type .== season_type) .&
                           (data.lineups_adv.poss .>= min_poss), :]
    nrow(adv) == 0 && return DataFrame()

    ff = select(
        data.lineups_ff[data.lineups_ff.group_quantity .== group_quantity, :],
        :season,
        :season_type,
        :group_id,
        :team_id,
        :fta_rate,
        :opp_efg_pct,
        :opp_tov_pct,
    )
    df = leftjoin(adv, ff; on = [:season, :season_type, :group_id, :team_id])

    # Lookup map keyed by (season, season_type, player_id) with fallback across season_type="regular"
    pmap = Dict{Tuple{Int, String, String}, NamedTuple{(:grav, :obs, :past, :offp, :fg3a36), Tuple{Float64, Bool, Float64, Float64, Float64}}}()
    for r in eachrow(player_panel)
        pmap[(Int(r.season), String(r.season_type), String(r.player_id))] = (
            grav = Float64(r.gravity_eff),
            obs = Bool(r.gravity_observed),
            past = Float64(r.potential_ast_per36),
            offp = Float64(r.off_ball_perim_eff),
            fg3a36 = Float64(r.fg3a_per36),
        )
    end

    n = nrow(df)
    n_known_eff = Vector{Int}(undef, n)
    n_known_obs = Vector{Int}(undef, n)
    all_observed = Vector{Bool}(undef, n)
    sum_gravity = Vector{Float64}(undef, n)
    mean_gravity = Vector{Float64}(undef, n)
    max_gravity = Vector{Float64}(undef, n)
    min_gravity = Vector{Float64}(undef, n)
    second_gravity = Vector{Float64}(undef, n)
    gravity_sd = Vector{Float64}(undef, n)
    n_neg_gravity = Vector{Int}(undef, n)
    has_neg_playmaker = Vector{Bool}(undef, n)
    neg_playmaker_pot_ast = Vector{Float64}(undef, n)
    neg_nonplaymaker_count = Vector{Int}(undef, n)
    lineup_fg3a36 = Vector{Float64}(undef, n)

    for i in 1:n
        pids = _parse_group_player_ids(df.group_id[i])
        yr = Int(df.season[i])
        st = String(df.season_type[i])
        vals = Float64[]
        pasts = Float64[]
        fg3s = Float64[]
        obs_cnt = 0
        for pid in pids
            rec = get(pmap, (yr, st, pid), get(pmap, (yr, "regular", pid), nothing))
            if !isnothing(rec)
                push!(vals, rec.grav)
                push!(pasts, rec.past)
                push!(fg3s, rec.fg3a36)
                rec.obs && (obs_cnt += 1)
            end
        end
        k_eff = length(vals)
        n_known_eff[i] = k_eff
        n_known_obs[i] = obs_cnt
        all_observed[i] = (k_eff == group_quantity) && (obs_cnt == group_quantity)
        if k_eff == 0
            sum_gravity[i] = 0.0
            mean_gravity[i] = 0.0
            max_gravity[i] = 0.0
            min_gravity[i] = 0.0
            second_gravity[i] = 0.0
            gravity_sd[i] = 0.0
            n_neg_gravity[i] = 0
            has_neg_playmaker[i] = false
            neg_playmaker_pot_ast[i] = 0.0
            neg_nonplaymaker_count[i] = 0
            lineup_fg3a36[i] = 0.0
        else
            svals = sort(vals; rev = true)
            sum_gravity[i] = sum(vals)
            mean_gravity[i] = mean(vals)
            max_gravity[i] = svals[1]
            min_gravity[i] = svals[end]
            second_gravity[i] = length(svals) >= 2 ? svals[2] : svals[1]
            gravity_sd[i] = k_eff >= 2 ? std(vals) : 0.0
            neg_idxs = [j for j in 1:k_eff if vals[j] < -2.0]
            n_neg_gravity[i] = length(neg_idxs)
            if isempty(neg_idxs)
                has_neg_playmaker[i] = false
                neg_playmaker_pot_ast[i] = 0.0
                neg_nonplaymaker_count[i] = 0
            else
                max_neg_past = maximum(pasts[j] for j in neg_idxs)
                has_neg_playmaker[i] = max_neg_past >= 6.0
                neg_playmaker_pot_ast[i] = max_neg_past
                neg_nonplaymaker_count[i] = count(j -> pasts[j] < 6.0, neg_idxs)
            end
            lineup_fg3a36[i] = sum(fg3s)
        end
    end

    df.n_known_eff = n_known_eff
    df.n_known_obs = n_known_obs
    df.all_observed = all_observed
    df.sum_gravity = sum_gravity
    df.mean_gravity = mean_gravity
    df.max_gravity = max_gravity
    df.min_gravity = min_gravity
    df.second_gravity = second_gravity
    df.gravity_sd = gravity_sd
    df.n_neg_gravity = n_neg_gravity
    df.has_neg_playmaker = has_neg_playmaker
    df.neg_playmaker_pot_ast = neg_playmaker_pot_ast
    df.neg_nonplaymaker_count = neg_nonplaymaker_count
    df.lineup_fg3a36 = lineup_fg3a36
    df.fta_rate = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df.fta_rate]
    df.opp_efg_pct = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df.opp_efg_pct]

    return df[df.n_known_eff .== group_quantity, :]
end

"""
    build_duo_splits(data::NamedTuple, player_panel::DataFrame; min_poss=80.0) -> DataFrame

Extract 2-man lineup pairings (`group_quantity == 2`) enriched with each partner's
effective gravity and archetype, enabling direct inspection of pairings like
`Stephen Curry - Draymond Green`, `Anthony Edwards - Rudy Gobert`, and `Kevin Durant - Amen Thompson`.
"""
function build_duo_splits(
    data::NamedTuple,
    player_panel::DataFrame;
    min_poss::Float64 = 80.0,
)::DataFrame
    duos = build_lineup_gravity_panel(data, player_panel; group_quantity = 2, min_poss = min_poss, season_type = "regular")
    nrow(duos) == 0 && return duos
    sort!(duos, :poss; rev = true)
    return duos
end

"""
    build_star_game_panel(data::NamedTuple, player_panel::DataFrame; min_gravity=8.0, extra_player_ids=["201939"], min_minutes=20.0) -> DataFrame

Build a game-level panel for high-gravity stars (plus explicit focal stars such as
Stephen Curry `"201939"`), joining `player_game_logs`, `team_game_logs`, and aggregated
`game_matchups` on `(game_id, player_id)` to test single-coverage vs. double-team outcomes.
"""
function build_star_game_panel(
    data::NamedTuple,
    player_panel::DataFrame;
    min_gravity::Float64 = 8.0,
    extra_player_ids::Vector{String} = ["201939"],
    min_minutes::Float64 = 20.0,
)::DataFrame
    reg_p = player_panel[player_panel.season_type .== "regular", :]
    star_keys = Set{Tuple{Int, String}}()
    grav_lookup = Dict{Tuple{Int, String}, Float64}()
    for r in eachrow(reg_p)
        yr = Int(r.season)
        pid = String(r.player_id)
        g = Float64(r.gravity_eff)
        grav_lookup[(yr, pid)] = g
        if g >= min_gravity || (pid in extra_player_ids)
            push!(star_keys, (yr, pid))
        end
    end

    pgl = copy(data.player_game_logs)
    filter!(
        r -> r.season_type == "regular" &&
             r.min >= min_minutes &&
             ((Int(r.season), String(r.player_id)) in star_keys),
        pgl,
    )
    nrow(pgl) == 0 && return DataFrame()

    tgl = select(
        data.team_game_logs[data.team_game_logs.season_type .== "regular", :],
        :game_id,
        :team_id,
        :fga => :team_fga,
        :fgm => :team_fgm,
        :fg3m => :team_fg3m,
        :fg3a => :team_fg3a,
        :fta => :team_fta,
        :oreb => :team_oreb,
        :ast => :team_ast,
        :tov => :team_tov,
        :pts => :team_pts,
        :plus_minus => :team_plus_minus,
        :wl => :team_wl,
    )
    df = innerjoin(pgl, tgl; on = [:game_id, :team_id])
    nrow(df) == 0 && return DataFrame()

    # Aggregate game_matchups by (game_id, off_person_id)
    gm = data.game_matchups[data.game_matchups.season_type .== "regular", :]
    gm_agg = if nrow(gm) > 0
        combine(
            groupby(gm, [:game_id, :off_person_id]),
            :partial_possessions => sum => :matchup_poss,
            :switches_on => sum => :switches_on,
            :help_fga => sum => :help_fga,
            :matchup_potential_assists => sum => :matchup_pot_ast,
            :team_points => sum => :matchup_team_pts,
        )
    else
        DataFrame(
            game_id = String[],
            off_person_id = String[],
            matchup_poss = Float64[],
            switches_on = Float64[],
            help_fga = Float64[],
            matchup_pot_ast = Float64[],
            matchup_team_pts = Float64[],
        )
    end
    rename!(gm_agg, :off_person_id => :player_id)
    df = leftjoin(df, gm_agg; on = [:game_id, :player_id])

    n = nrow(df)
    team_poss = Float64[max(1.0, df.team_fga[i] + 0.44 * df.team_fta[i] - df.team_oreb[i] + df.team_tov[i]) for i in 1:n]
    df.team_poss = team_poss
    df.team_ortg = Float64[100.0 * df.team_pts[i] / team_poss[i] for i in 1:n]
    df.team_efg = Float64[_safe_div(df.team_fgm[i] + 0.5 * df.team_fg3m[i], df.team_fga[i]) for i in 1:n]
    df.won = Bool[uppercase(strip(String(df.team_wl[i]))) == "W" for i in 1:n]

    df.star_grav = Float64[get(grav_lookup, (Int(df.season[i]), String(df.player_id[i])), 0.0) for i in 1:n]
    df.star_fga_share = Float64[_safe_div(df.fga[i], df.team_fga[i]) for i in 1:n]
    df.star_ts = Float64[_safe_div(df.pts[i], 2.0 * (df.fga[i] + 0.44 * df.fta[i])) for i in 1:n]
    df.star_ast_to_fga = Float64[_safe_div(df.ast[i], max(df.fga[i], 1.0)) for i in 1:n]
    df.teammate_pts = Float64[max(0.0, df.team_pts[i] - df.pts[i]) for i in 1:n]
    tm_fga = Float64[max(1.0, df.team_fga[i] - df.fga[i]) for i in 1:n]
    tm_fgm = Float64[max(0.0, df.team_fgm[i] - df.fgm[i]) for i in 1:n]
    tm_fg3m = Float64[max(0.0, df.team_fg3m[i] - df.fg3m[i]) for i in 1:n]
    df.teammate_efg = Float64[(tm_fgm[i] + 0.5 * tm_fg3m[i]) / tm_fga[i] for i in 1:n]

    df.matchup_poss = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df.matchup_poss]
    df.switches_on = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df.switches_on]
    df.help_fga = Float64[ismissing(v) ? 0.0 : Float64(v) for v in df.help_fga]
    df.switches_per_100 = Float64[df.matchup_poss[i] > 5.0 ? 100.0 * df.switches_on[i] / df.matchup_poss[i] : NaN for i in 1:n]
    df.help_fga_rate = Float64[df.matchup_poss[i] > 5.0 ? 100.0 * df.help_fga[i] / df.matchup_poss[i] : NaN for i in 1:n]

    return df
end
