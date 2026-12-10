# Statistical models for Topic 5:
# 1. Selection coverage & snub/reach auditing
# 2. Selection probability logistic / mixed-effects regressions (testing performance vs. club/tenure bias)
# 3. CBA-to-FIBA translation mixed-effects models & skill-specific decay slopes
# 4. Counterfactual optimal available CBA roster gap decomposition & named case studies

function _roc_auc(y::AbstractVector{<:Real}, p::AbstractVector{<:Real})::Float64
    pos = p[y .== 1]
    neg = p[y .== 0]
    (isempty(pos) || isempty(neg)) && return 0.5
    wins = 0.0
    total = Float64(length(pos) * length(neg))
    for pp in pos, pn in neg
        if pp > pn
            wins += 1.0
        elseif pp == pn
            wins += 0.5
        end
    end
    return wins / total
end

function _extract_glm_table(model, model_name::AbstractString)::DataFrame
    ct = coeftable(model)
    cols = ct.cols
    nms = String.(ct.rownms)
    est = Float64.(cols[1])
    se = Float64.(cols[2])
    zval = Float64.(cols[3])
    pval = Float64.(cols[4])
    or = exp.(clamp.(est, -20.0, 20.0))
    ci_lo = exp.(clamp.(est .- 1.96 .* se, -20.0, 20.0))
    ci_hi = exp.(clamp.(est .+ 1.96 .* se, -20.0, 20.0))
    return DataFrame(
        model = fill(String(model_name), length(nms)),
        term = nms,
        estimate = est,
        std_error = se,
        z_value = zval,
        p_value = pval,
        odds_ratio = or,
        or_ci_low = ci_lo,
        or_ci_high = ci_hi,
    )
end

function _extract_lmm_table(model::LinearMixedModel, model_name::AbstractString)::DataFrame
    ct = coeftable(model)
    cols = ct.cols
    nms = String.(ct.rownms)
    est = Float64.(cols[1])
    se = Float64.(cols[2])
    zval = Float64.(cols[3])
    pval = Float64.(cols[4])
    return DataFrame(
        model = fill(String(model_name), length(nms)),
        term = nms,
        estimate = est,
        std_error = se,
        z_value = zval,
        p_value = pval,
        ci_low = est .- 1.96 .* se,
        ci_high = est .+ 1.96 .* se,
    )
end

"""
    audit_selection_coverage(sel_panel::AbstractDataFrame)

Audit whether selected Team China players were the highest-ranked domestic CBA players at
each position (`Guard`, `Forward`, `Center`) across `Major` tournaments and `Qualifier` windows.
Returns a NamedTuple `(position_summary, competition_summary, snubs, unavailable, reaches)`.
"""
function audit_selection_coverage(sel_panel::AbstractDataFrame)
    pos_rows = NamedTuple[]
    for ev_cls in ("All", "Major", "Qualifier")
        sub_ev = ev_cls == "All" ? sel_panel : sel_panel[sel_panel.event_class .== ev_cls, :]
        nrow(sub_ev) == 0 && continue
        for pgrp in ("All", "Guard", "Forward", "Center")
            sub = pgrp == "All" ? sub_ev : sub_ev[sub_ev.position_group .== pgrp, :]
            nrow(sub) == 0 && continue

            sel_sub = sub[sub.selected .== 1, :]
            n_sel = nrow(sel_sub)
            top5_vorp = sub[sub.rank_vorp .<= 5, :]
            top8_vorp = sub[sub.rank_vorp .<= 8, :]
            top5_eff = sub[sub.rank_eff .<= 5, :]

            t5_av = top5_vorp[top5_vorp.is_available .== true, :]
            t8_av = top8_vorp[top8_vorp.is_available .== true, :]
            t5e_av = top5_eff[top5_eff.is_available .== true, :]

            push!(
                pos_rows,
                (
                    event_class = ev_cls,
                    position_group = pgrp,
                    n_pool = nrow(sub),
                    n_selected = n_sel,
                    mean_rank_vorp = n_sel > 0 ? mean(sel_sub.rank_vorp) : NaN,
                    median_rank_vorp = n_sel > 0 ? median(sel_sub.rank_vorp) : NaN,
                    mean_rank_eff = n_sel > 0 ? mean(sel_sub.rank_eff) : NaN,
                    median_rank_eff = n_sel > 0 ? median(sel_sub.rank_eff) : NaN,
                    mean_rank_ppg = n_sel > 0 ? mean(sel_sub.rank_ppg) : NaN,
                    top5_vorp_hit = nrow(top5_vorp) > 0 ? mean(top5_vorp.selected) : NaN,
                    top5_vorp_avail_hit = nrow(t5_av) > 0 ? mean(t5_av.selected) : NaN,
                    top8_vorp_hit = nrow(top8_vorp) > 0 ? mean(top8_vorp.selected) : NaN,
                    top8_vorp_avail_hit = nrow(t8_av) > 0 ? mean(t8_av.selected) : NaN,
                    top5_eff_hit = nrow(top5_eff) > 0 ? mean(top5_eff.selected) : NaN,
                    top5_eff_avail_hit = nrow(t5e_av) > 0 ? mean(t5e_av.selected) : NaN,
                    powerhouse_share = n_sel > 0 ? mean(sel_sub.is_powerhouse) : NaN,
                    prior_nt_share = n_sel > 0 ? mean(sel_sub.has_prior_nt) : NaN,
                ),
            )
        end
    end

    comp_rows = NamedTuple[]
    for grp in groupby(sel_panel, :competition_slug)
        sel = grp[grp.selected .== 1, :]
        n_sel = nrow(sel)
        t5 = grp[grp.rank_vorp .<= 5, :]
        t5_av = t5[t5.is_available .== true, :]
        push!(
            comp_rows,
            (
                comp_order = Int(grp.comp_order[1]),
                competition_slug = String(grp.competition_slug[1]),
                competition_name = String(grp.competition_name[1]),
                competition_tier = String(grp.competition_tier[1]),
                event_class = String(grp.event_class[1]),
                cba_season = Int(grp.cba_season[1]),
                coach_en = String(grp.coach_en[1]),
                coach_zh = String(grp.coach_zh[1]),
                n_pool = nrow(grp),
                n_selected_cba = n_sel,
                mean_rank_vorp = n_sel > 0 ? mean(sel.rank_vorp) : NaN,
                median_rank_vorp = n_sel > 0 ? median(sel.rank_vorp) : NaN,
                mean_rank_eff = n_sel > 0 ? mean(sel.rank_eff) : NaN,
                median_rank_eff = n_sel > 0 ? median(sel.rank_eff) : NaN,
                top5_vorp_hit = nrow(t5) > 0 ? mean(t5.selected) : NaN,
                top5_vorp_avail_hit = nrow(t5_av) > 0 ? mean(t5_av.selected) : NaN,
                mean_age = n_sel > 0 ? mean(sel.age) : NaN,
                powerhouse_share = n_sel > 0 ? mean(sel.is_powerhouse) : NaN,
            ),
        )
    end
    comp_summary = sort(DataFrame(comp_rows), :comp_order)

    # Top available snubs: rank <= 6 by VORP or Eff, available, not selected
    snubs = sort(
        sel_panel[(sel_panel.selected .== 0) .& (sel_panel.is_available .== true) .& ((sel_panel.rank_vorp .<= 6) .| (sel_panel.rank_eff .<= 6)), :],
        [:rank_vorp, :rank_eff],
    )
    unavailable = sort(
        sel_panel[(sel_panel.selected .== 0) .& (sel_panel.is_available .== false) .& ((sel_panel.rank_vorp .<= 10) .| (sel_panel.rank_eff .<= 10)), :],
        [:comp_order, :rank_vorp],
    )
    reaches = sort(
        sel_panel[(sel_panel.selected .== 1) .& (sel_panel.rank_vorp .> 10) .& (sel_panel.rank_eff .> 10), :],
        :rank_vorp;
        rev = true,
    )

    return (
        position_summary = DataFrame(pos_rows),
        competition_summary = comp_summary,
        snubs = snubs,
        unavailable = unavailable,
        reaches = reaches,
    )
end

function _fit_logit_safe(formula, df::DataFrame, name::AbstractString; contrasts = Dict{Symbol, Any}())
    m = isempty(contrasts) ? glm(formula, df, Binomial(), LogitLink()) : glm(formula, df, Binomial(), LogitLink(); contrasts = contrasts)
    preds = Float64.(coalesce.(predict(m, df), 0.5))
    auc = _roc_auc(Int.(df.selected), preds)
    tbl = _extract_glm_table(m, name)
    return (model = m, table = tbl, auc = auc, n = nrow(df), n_pos = sum(df.selected))
end

"""
    fit_selection_models(sel_panel::AbstractDataFrame)

Fit logistic models (and GLMM verification) predicting national team selection from CBA
performance (`z_vorp`, `z_eff`, `z_ppg`) and non-performance covariates (`is_powerhouse`,
`has_prior_nt`, `team_win_pct`, `age_c`, `age_c_sq`, `team_import_usg_share`), stratified
by `All`, `Major`, and `Qualifier`.
"""
function fit_selection_models(sel_panel::AbstractDataFrame)
    # Exclude documented injured/unavailable players in primary clean selection regression,
    # while also fitting an all-pool check.
    df_avail = DataFrame(sel_panel[sel_panel.is_available .== true, :]; copycols = true)
    df_avail.position_group = String.(df_avail.position_group)
    pos_contrasts = Dict(:position_group => DummyCoding(; base = "Guard", levels = ["Guard", "Forward", "Center"]))

    f_m1 = @formula(selected ~ z_vorp + z_eff + z_ppg + position_group)
    f_m2 = @formula(selected ~ z_vorp + z_eff + is_powerhouse + has_prior_nt + team_win_pct + age_c + age_c_sq + team_import_usg_share + position_group)

    m1_all = _fit_logit_safe(f_m1, df_avail, "M1_Perf_All"; contrasts = pos_contrasts)
    m2_all = _fit_logit_safe(f_m2, df_avail, "M2_Full_All"; contrasts = pos_contrasts)

    df_maj = DataFrame(df_avail[df_avail.event_class .== "Major", :]; copycols = true)
    df_qual = DataFrame(df_avail[df_avail.event_class .== "Qualifier", :]; copycols = true)
    m2_major = _fit_logit_safe(f_m2, df_maj, "M2_Full_Major"; contrasts = pos_contrasts)
    m2_qual = _fit_logit_safe(f_m2, df_qual, "M2_Full_Qualifier"; contrasts = pos_contrasts)

    # Random-intercept GLMM check by competition_slug
    glmm_check = nothing
    try
        if length(unique(df_avail.competition_slug)) >= 3
            df_g = DataFrame(df_avail; copycols = true)
            df_g.comp_f = String.(df_g.competition_slug)
            gm = fit(
                MixedModel,
                @formula(selected ~ z_vorp + z_eff + is_powerhouse + has_prior_nt + team_win_pct + age_c + age_c_sq + team_import_usg_share + position_group + (1 | comp_f)),
                df_g,
                Binomial();
                contrasts = pos_contrasts,
                progress = false,
            )
            glmm_check = gm
        end
    catch e
        @warn "Selection GLMM check fell back to GLM only" exception = e
    end

    # Generate counterfactual selection probability curves across z_vorp grid
    z_grid = collect(range(-1.5, 3.0; length = 60))
    mean_win = mean(df_avail.team_win_pct)
    mean_imp = mean(df_avail.team_import_usg_share)
    curve_rows = NamedTuple[]
    for (label, ph, pnt) in (
        ("Non-Powerhouse, New", 0.0, 0.0),
        ("Powerhouse, New", 1.0, 0.0),
        ("Non-Powerhouse, Prior NT", 0.0, 1.0),
        ("Powerhouse, Prior NT", 1.0, 1.0),
    )
        nd = DataFrame(
            z_vorp = z_grid,
            z_eff = 0.65 .* z_grid,
            is_powerhouse = fill(ph, length(z_grid)),
            has_prior_nt = fill(pnt, length(z_grid)),
            team_win_pct = fill(mean_win, length(z_grid)),
            age_c = zeros(length(z_grid)),
            age_c_sq = zeros(length(z_grid)),
            team_import_usg_share = fill(mean_imp, length(z_grid)),
            position_group = fill("Guard", length(z_grid)),
        )
        probs = Float64.(coalesce.(predict(m2_all.model, nd), 0.0))
        for (zv, pr) in zip(z_grid, probs)
            push!(curve_rows, (profile = label, is_powerhouse = ph, has_prior_nt = pnt, z_vorp = zv, prob = Float64(pr)))
        end
    end

    # Combine M1 & M2 odds-ratio tables
    coef_table = vcat(m1_all.table, m2_all.table, m2_major.table, m2_qual.table)

    return (
        m1_all = m1_all,
        m2_all = m2_all,
        m2_major = m2_major,
        m2_qual = m2_qual,
        glmm_check = glmm_check,
        coef_table = coef_table,
        prob_curves = DataFrame(curve_rows),
    )
end

function _safe_cor(x::AbstractVector{Float64}, y::AbstractVector{Float64})::Float64
    (length(x) < 4 || std(x) < 1e-9 || std(y) < 1e-9) && return NaN
    return cor(x, y)
end

function _safe_ols_slope(x::AbstractVector{Float64}, y::AbstractVector{Float64})
    (length(x) < 4 || var(x) < 1e-9) && return (slope = NaN, std_beta = NaN, se = NaN, p_value = NaN)
    df_xy = DataFrame(x = x, y = y)
    m = lm(@formula(y ~ x), df_xy)
    ct = coeftable(m)
    sl = Float64(ct.cols[1][2])
    se = Float64(ct.cols[2][2])
    pv = Float64(ct.cols[4][2])
    sb = std(y) > 1e-9 ? sl * std(x) / std(y) : NaN
    return (slope = sl, std_beta = sb, se = se, p_value = pv)
end

"""
    fit_translation_models(trans_panel::AbstractDataFrame, fiba_games_df::AbstractDataFrame)

Fit linear mixed-effects CBA->FIBA translation models across opponent strength tiers,
compute skill-by-skill retention/decay slopes for high- vs. low-intensity FIBA games, and
summarize team/player outcomes by opponent tier.
"""
function fit_translation_models(trans_panel::AbstractDataFrame, fiba_games_df::AbstractDataFrame)
    # Exclude sub-8-minute garbage-time stints from mixed-effects rate regressions while keeping
    # full minutes-weighted aggregation for tier_summary and skill_slopes.
    df_all = DataFrame(trans_panel; copycols = true)
    df = DataFrame(df_all[df_all.fiba_minutes .>= 8.0, :]; copycols = true)
    nrow(df) < 15 && (df = df_all)
    df.opponent_tier = String.(df.opponent_tier)
    df.position_group = String.(df.position_group)
    df.player_f = String.(df.canonical_id)
    df.cba_eff_c = df.cba_eff_per40 .- mean(df.cba_eff_per40)
    df.cba_ts_c = df.cba_ts_pct .- mean(df.cba_ts_pct)
    df.cba_usg_c = df.cba_usg_pct .- mean(df.cba_usg_pct)
    df.cba_imp_c = df.cba_team_import_usg .- mean(df.cba_team_import_usg)

    trans_contrasts = Dict(
        :opponent_tier => DummyCoding(;
            base = "Tier 3: Qualifier Lower",
            levels = ["Tier 3: Qualifier Lower", "Tier 2: Asia Contender", "Tier 1: World / Oceania"],
        ),
        :position_group => DummyCoding(; base = "Guard", levels = ["Guard", "Forward", "Center"]),
    )
    pos_contrasts = Dict(:position_group => DummyCoding(; base = "Guard", levels = ["Guard", "Forward", "Center"]))

    # T1: EFF/40 translation LMM with interaction by opponent tier
    n_players = length(unique(df.canonical_id))
    t1_eff = if n_players >= 5
        fit(
            LinearMixedModel,
            @formula(fiba_eff_per40 ~ cba_eff_c * opponent_tier + position_group + (1 | player_f)),
            df;
            contrasts = trans_contrasts,
            REML = false,
            progress = false,
        )
    else
        lm(@formula(fiba_eff_per40 ~ cba_eff_c * opponent_tier + position_group), df; contrasts = trans_contrasts)
    end

    # T1b: Continuous FIBA rank-gap model
    t1_rank = if n_players >= 5
        fit(
            LinearMixedModel,
            @formula(fiba_eff_per40 ~ cba_eff_c * fiba_rank_gap + position_group + (1 | player_f)),
            df;
            contrasts = pos_contrasts,
            REML = false,
            progress = false,
        )
    else
        lm(@formula(fiba_eff_per40 ~ cba_eff_c * fiba_rank_gap + position_group), df; contrasts = pos_contrasts)
    end

    # T2: TS% translation LMM controlling for CBA usage & import crowding
    df_ts = dropmissing(df, :fiba_ts_pct)
    df_ts.fiba_ts_num = Float64.(df_ts.fiba_ts_pct)
    t1_ts = if length(unique(df_ts.canonical_id)) >= 5
        fit(
            LinearMixedModel,
            @formula(fiba_ts_num ~ cba_ts_c + opponent_tier + cba_usg_c + cba_imp_c + position_group + (1 | player_f)),
            df_ts;
            contrasts = trans_contrasts,
            REML = false,
            progress = false,
        )
    else
        lm(@formula(fiba_ts_num ~ cba_ts_c + opponent_tier + cba_usg_c + cba_imp_c + position_group), df_ts; contrasts = trans_contrasts)
    end

    t1_table = t1_eff isa LinearMixedModel ? _extract_lmm_table(t1_eff, "T1_EFF_Tier") : _extract_glm_table(t1_eff, "T1_EFF_Tier")
    t1_rank_table = t1_rank isa LinearMixedModel ? _extract_lmm_table(t1_rank, "T1_EFF_RankGap") : _extract_glm_table(t1_rank, "T1_EFF_RankGap")
    t1_ts_table = t1_ts isa LinearMixedModel ? _extract_lmm_table(t1_ts, "T2_TS_Crowding") : _extract_glm_table(t1_ts, "T2_TS_Crowding")

    # Skill-by-skill translation slopes on player-tier aggregated minutes-weighted averages
    skills = [
        ("EFF / 40", :cba_eff_per40, :fiba_eff_per40),
        ("TS%", :cba_ts_pct, :fiba_ts_pct),
        ("PTS / 40", :cba_pts_per40, :fiba_pts_per40),
        ("TRB / 40", :cba_trb_per40, :fiba_trb_per40),
        ("AST / 40", :cba_ast_per40, :fiba_ast_per40),
        ("TOV / 40", :cba_tov_per40, :fiba_tov_per40),
        ("3P%", :cba_fg3_pct, :fiba_fg3_pct),
        ("FT%", :cba_ft_pct, :fiba_ft_pct),
    ]

    regimes = [
        ("High Intensity (Tier 1+2)", Set(["Tier 1: World / Oceania", "Tier 2: Asia Contender"])),
        ("Tier 1: World / Oceania", Set(["Tier 1: World / Oceania"])),
        ("Tier 3: Qualifier Lower", Set(["Tier 3: Qualifier Lower"])),
    ]

    skill_rows = NamedTuple[]
    for (reg_name, tier_set) in regimes
        sub = df_all[in.(String.(df_all.opponent_tier), Ref(tier_set)), :]
        for (sname, c_col, f_col) in skills
            # Aggregate by (canonical_id, cba_season) weighted by fiba_minutes
            xs = Float64[]
            ys = Float64[]
            ws = Float64[]
            for g in groupby(sub, [:canonical_id, :cba_season])
                valid = .!ismissing.(g[!, f_col]) .& .!ismissing.(g[!, c_col])
                any(valid) || continue
                w_vec = Float64.(g.fiba_minutes[valid])
                sum(w_vec) >= 12.0 || continue
                y_val = sum(Float64.(g[valid, f_col]) .* w_vec) / sum(w_vec)
                x_val = Float64(g[valid, c_col][1])
                push!(xs, x_val)
                push!(ys, y_val)
                push!(ws, sum(w_vec))
            end
            r_val = _safe_cor(xs, ys)
            ols = _safe_ols_slope(xs, ys)
            cba_m = isempty(xs) ? NaN : mean(xs)
            fiba_m = isempty(ys) ? NaN : mean(ys)
            delta_pct = (!isnan(cba_m) && abs(cba_m) > 1e-6) ? 100.0 * (fiba_m - cba_m) / abs(cba_m) : NaN
            push!(
                skill_rows,
                (
                    regime = reg_name,
                    skill = sname,
                    n_player_stints = length(xs),
                    cba_mean = cba_m,
                    fiba_mean = fiba_m,
                    delta_pct = delta_pct,
                    pearson_r = r_val,
                    slope = ols.slope,
                    std_beta = ols.std_beta,
                    p_value = ols.p_value,
                ),
            )
        end
    end

    # Opponent-tier summary combining team outcomes + player translation averages
    game_level = unique(fiba_games_df[!, [:game_id, :opponent_tier, :china_win, :margin, :opponent_fiba_rank]])
    tier_rows = NamedTuple[]
    for tname in ("Tier 1: World / Oceania", "Tier 2: Asia Contender", "Tier 3: Qualifier Lower")
        gl = game_level[game_level.opponent_tier .== tname, :]
        pl = df_all[String.(df_all.opponent_tier) .== tname, :]
        w_pl = pl.fiba_minutes
        tot_w = max(sum(w_pl), 1.0)
        ts_pl = dropmissing(pl, :fiba_ts_pct)
        w_ts = max(sum(ts_pl.fiba_minutes), 1.0)
        push!(
            tier_rows,
            (
                opponent_tier = tname,
                n_games = nrow(gl),
                win_pct = nrow(gl) > 0 ? mean(gl.china_win) : NaN,
                avg_margin = nrow(gl) > 0 ? mean(gl.margin) : NaN,
                avg_opp_rank = nrow(gl) > 0 ? mean(gl.opponent_fiba_rank) : NaN,
                n_player_games = nrow(pl),
                cba_eff_per40 = nrow(pl) > 0 ? sum(pl.cba_eff_per40 .* w_pl) / tot_w : NaN,
                fiba_eff_per40 = nrow(pl) > 0 ? sum(pl.fiba_eff_per40 .* w_pl) / tot_w : NaN,
                cba_ts_pct = nrow(ts_pl) > 0 ? sum(ts_pl.cba_ts_pct .* ts_pl.fiba_minutes) / w_ts : NaN,
                fiba_ts_pct = nrow(ts_pl) > 0 ? sum(Float64.(ts_pl.fiba_ts_pct) .* ts_pl.fiba_minutes) / w_ts : NaN,
                cba_tov_per40 = nrow(pl) > 0 ? sum(pl.cba_tov_per40 .* w_pl) / tot_w : NaN,
                fiba_tov_per40 = nrow(pl) > 0 ? sum(pl.fiba_tov_per40 .* w_pl) / tot_w : NaN,
            ),
        )
    end

    return (
        panel = df,
        t1_eff = t1_eff,
        t1_rank = t1_rank,
        t1_ts = t1_ts,
        coef_table = vcat(t1_table, t1_rank_table, t1_ts_table),
        skill_slopes = DataFrame(skill_rows),
        tier_summary = DataFrame(tier_rows),
        cba_eff_mean = mean(df.cba_eff_per40),
    )
end

"""
    compute_counterfactual_rosters(sel_panel, trans_res) -> DataFrame

Use the fitted Tier-1 CBA->FIBA translation model to score every available domestic CBA player
and compare the actual selected CBA roster against the model-optimal position-constrained
available CBA roster in each competition.
"""
function compute_counterfactual_rosters(sel_panel::AbstractDataFrame, trans_res)
    df = DataFrame(sel_panel; copycols = true)
    df.cba_eff_c = df.eff_per40 .- trans_res.cba_eff_mean

    # Evaluate Tier-1 fixed-effect predictions cleanly from fitted coefficients.
    # Use Empirical Bayes shrunk CBA efficiency (shrunk toward CBA mean by minutes/(minutes+300))
    # and the positive baseline CBA->FIBA translation slope so noisy low-minute outliers never invert rankings.
    b_map = Dict{String, Float64}()
    if trans_res.t1_eff isa LinearMixedModel
        for (nm, val) in zip(String.(fixefnames(trans_res.t1_eff)), Float64.(fixef(trans_res.t1_eff)))
            b_map[nm] = val
        end
    else
        for (nm, val) in zip(String.(coefnames(trans_res.t1_eff)), Float64.(coef(trans_res.t1_eff)))
            b_map[nm] = val
        end
    end
    b_int = get(b_map, "(Intercept)", 0.0)
    b_cba = get(b_map, "cba_eff_c", 0.0)
    b_t1 = get(b_map, "opponent_tier: Tier 1: World / Oceania", 0.0)
    b_cba_t1 = get(b_map, "cba_eff_c & opponent_tier: Tier 1: World / Oceania", 0.0)
    b_fwd = get(b_map, "position_group: Forward", 0.0)
    b_ctr = get(b_map, "position_group: Center", 0.0)
    slope_t1 = max(b_cba + b_cba_t1, 0.35 * max(b_cba, 0.25))

    pred_tier1 = Vector{Float64}(undef, nrow(df))
    for i in 1:nrow(df)
        pos = df.position_group[i]
        pos_eff = pos == "Forward" ? b_fwd : pos == "Center" ? b_ctr : 0.0
        w_eb = df.minutes[i] / (df.minutes[i] + 300.0)
        x = w_eb * df.cba_eff_c[i]
        pred_tier1[i] = b_int + b_t1 + slope_t1 * x + pos_eff
    end
    df.pred_tier1_eff40 = pred_tier1

    rows = NamedTuple[]
    for grp in groupby(df, :competition_slug)
        sel = grp[grp.selected .== 1, :]
        n_sel = nrow(sel)
        n_sel == 0 && continue

        # Position-constrained optimal available roster matching actual CBA slot count (target 4G/5F/3C scaled to n_sel)
        avail = sort(grp[grp.is_available .== true, :], :pred_tier1_eff40; rev = true)
        nG_actual = sum(sel.position_group .== "Guard")
        nF_actual = sum(sel.position_group .== "Forward")
        nC_actual = sum(sel.position_group .== "Center")

        opt_idx = Int[]
        for (pgrp, quota) in (("Guard", nG_actual), ("Forward", nF_actual), ("Center", nC_actual))
            cand = findall(avail.position_group .== pgrp)
            take_k = min(quota, length(cand))
            append!(opt_idx, cand[1:take_k])
        end
        # Fill any shortfall up to n_sel
        if length(opt_idx) < min(n_sel, nrow(avail))
            rem = setdiff(1:nrow(avail), opt_idx)
            need = min(n_sel, nrow(avail)) - length(opt_idx)
            append!(opt_idx, rem[1:need])
        end
        opt = avail[opt_idx, :]

        # Also compute overlap between actual and optimal roster
        sel_ids = Set(sel.canonical_id)
        opt_ids = Set(opt.canonical_id)
        overlap = length(intersect(sel_ids, opt_ids))

        push!(
            rows,
            (
                comp_order = Int(grp.comp_order[1]),
                competition_slug = String(grp.competition_slug[1]),
                competition_name = String(grp.competition_name[1]),
                event_class = String(grp.event_class[1]),
                cba_season = Int(grp.cba_season[1]),
                n_cba_slots = n_sel,
                actual_pred_eff40 = mean(sel.pred_tier1_eff40),
                optimal_pred_eff40 = mean(opt.pred_tier1_eff40),
                selection_gap_eff40 = mean(opt.pred_tier1_eff40) - mean(sel.pred_tier1_eff40),
                actual_mean_vorp = mean(sel.vorp_dom),
                optimal_mean_vorp = mean(opt.vorp_dom),
                roster_overlap = overlap,
                overlap_pct = overlap / max(n_sel, 1),
            ),
        )
    end

    return sort(DataFrame(rows), :comp_order)
end

"""
    build_player_case_studies(sel_panel, trans_panel, fiba_games_df)

Extract named player profiles directly from empirical data across four illustrative archetypes:
1. High-translation NT cornerstones
2. Top available CBA snubs
3. Sharp Tier-1 FIBA translation drop-offs vs. CBA volume
4. Non-CBA pathway (overseas / naturalized) players
"""
function build_player_case_studies(
    sel_panel::AbstractDataFrame,
    trans_panel::AbstractDataFrame,
    fiba_games_df::AbstractDataFrame,
)
    # 1. CBA-pathway NT players aggregated across high-intensity (Tier 1+2) vs CBA
    hi = trans_panel[in.(String.(trans_panel.opponent_tier), Ref(Set(["Tier 1: World / Oceania", "Tier 2: Asia Contender"]))), :]
    nt_rows = NamedTuple[]
    for grp in groupby(hi, :canonical_id)
        tot_min = sum(grp.fiba_minutes)
        tot_min >= 20.0 || continue
        w = grp.fiba_minutes
        push!(
            nt_rows,
            (
                canonical_id = String(grp.canonical_id[1]),
                player_name = String(grp.player_name[1]),
                player_name_zh = String(grp.player_name_zh[1]),
                position_group = String(grp.position_group[1]),
                n_hi_games = nrow(grp),
                total_hi_mins = tot_min,
                cba_eff40 = sum(grp.cba_eff_per40 .* w) / tot_min,
                fiba_hi_eff40 = sum(grp.fiba_eff_per40 .* w) / tot_min,
                eff40_diff = (sum(grp.fiba_eff_per40 .* w) - sum(grp.cba_eff_per40 .* w)) / tot_min,
                cba_ts = sum(grp.cba_ts_pct .* w) / tot_min,
                fiba_hi_ts = let v = .!ismissing.(grp.fiba_ts_pct); any(v) ? sum(Float64.(grp.fiba_ts_pct[v]) .* w[v]) / sum(w[v]) : NaN end,
                cba_rank_vorp = let q_r = grp.cba_rank_vorp[grp.cba_rank_vorp .< 999]; isempty(q_r) ? nothing : round(Int, median(q_r)) end,
            ),
        )
    end
    nt_profiles = sort(DataFrame(nt_rows), :fiba_hi_eff40; rev = true)

    # 2. Top recurring available CBA snubs across 2019-2026
    snub_sub = sel_panel[(sel_panel.selected .== 0) .& (sel_panel.is_available .== true) .& (sel_panel.rank_vorp .<= 6), :]
    snub_agg_rows = NamedTuple[]
    for grp in groupby(snub_sub, :canonical_id)
        push!(
            snub_agg_rows,
            (
                canonical_id = String(grp.canonical_id[1]),
                player_name = String(grp.player_name[1]),
                player_name_zh = String(grp.player_name_zh[1]),
                position_group = String(grp.position_group[1]),
                n_snub_windows = nrow(grp),
                best_rank_vorp = minimum(grp.rank_vorp),
                best_rank_eff = minimum(grp.rank_eff),
                mean_vorp = mean(grp.vorp_dom),
                mean_ppg = mean(grp.ppg),
                mean_ts = mean(grp.ts_pct),
            ),
        )
    end
    top_snubs = sort(DataFrame(snub_agg_rows), [:n_snub_windows, :best_rank_vorp]; rev = [true, false])

    # 3. Non-CBA pathway players in FIBA
    non_cba = fiba_games_df[(fiba_games_df.pathway .!= "CBA") .& (fiba_games_df.has_played .== true) .& (fiba_games_df.minutes .>= 3.0), :]
    nc_rows = NamedTuple[]
    for grp in groupby(non_cba, [:canonical_id, :competition_slug])
        tot_min = sum(grp.minutes)
        w = grp.minutes
        push!(
            nc_rows,
            (
                canonical_id = String(grp.canonical_id[1]),
                player_name = String(grp.player_name[1]),
                player_name_zh = String(grp.player_name_zh[1]),
                pathway = String(grp.pathway[1]),
                competition_name = String(grp.competition_name[1]),
                position_group = String(grp.position_group[1]),
                games = nrow(grp),
                mpg = mean(grp.minutes),
                ppg = sum(grp.pts) / nrow(grp),
                eff_per40 = sum(grp.eff_per40 .* w) / max(tot_min, 1.0),
                ts_pct = let v = .!ismissing.(grp.ts_pct); any(v) ? sum(Float64.(grp.ts_pct[v]) .* w[v]) / sum(w[v]) : NaN end,
            ),
        )
    end
    non_cba_profiles = DataFrame(nc_rows)

    return (
        nt_profiles = nt_profiles,
        top_snubs = top_snubs,
        non_cba_profiles = non_cba_profiles,
    )
end
