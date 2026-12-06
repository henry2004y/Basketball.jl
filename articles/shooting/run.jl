# Reproducible analysis runner for Topic 1: Can NBA Shooting Be Improved? (1996-2025)
# Run via: julia --project=site articles/shooting/run.jl

using Basketball
using Basketball.Shooting
using CairoMakie
using DataFrames
using Dates
using JSON
using Statistics

function df_to_records(df::AbstractDataFrame)
    recs = Vector{Dict{String, Any}}(undef, nrow(df))
    cols = propertynames(df)
    for i in 1:nrow(df)
        d = Dict{String, Any}()
        for c in cols
            v = df[i, c]
            if ismissing(v)
                d[String(c)] = nothing
            elseif v isa AbstractFloat && (isnan(v) || isinf(v))
                d[String(c)] = nothing
            else
                d[String(c)] = v
            end
        end
        recs[i] = d
    end
    return recs
end

function nt_to_dict(nt::NamedTuple)
    d = Dict{String, Any}()
    for (k, v) in pairs(nt)
        if ismissing(v)
            d[String(k)] = nothing
        elseif v isa AbstractFloat && (isnan(v) || isinf(v))
            d[String(k)] = nothing
        elseif v isa Symbol
            d[String(k)] = String(v)
        else
            d[String(k)] = v
        end
    end
    return d
end

function save_figure_pair(fig, basepath::AbstractString)
    CairoMakie.save(basepath * ".svg", fig)
    CairoMakie.save(basepath * ".png", fig; px_per_unit = 2)
end

function run_shooting_study(;
    seasons = 1997:2025,
    source::Symbol = :sportsdataverse,
    parquet_path::Union{Nothing, AbstractString} = nothing,
    csv_path::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    mkpath(fig_dir)

    @info "Step 1/5: Loading historical NBA player-season dataset..."
    df = if !isnothing(parquet_path)
        load_seasons(parquet_path)
    elseif !isnothing(csv_path)
        import_bref_csv(csv_path)
    else
        fetch_nba_seasons(; seasons = seasons, source = source, force = force_fetch)
    end

    @info "Loaded dataset" rows = nrow(df) players = length(unique(df.player_id)) seasons = (minimum(df.season), maximum(df.season))

    @info "Step 2/5: Computing descriptive diagnostics & survivorship bias decomposition..."
    naive_ft = naive_career_curve(df; metric = :ft, min_attempts = 20, max_experience = 14)
    naive_3p = naive_career_curve(df; metric = :fg3, min_attempts = 20, max_experience = 14)
    strata_ft = survivorship_strata(df; metric = :ft, min_attempts = 20, max_experience = 14)
    paired_ft_1_5 = paired_career_change(df; metric = :ft, exp_early = 1, exp_late = 5, min_attempts = 50)
    paired_ft_1_8 = paired_career_change(df; metric = :ft, exp_early = 1, exp_late = 8, min_attempts = 50)
    paired_3p_1_5 = paired_career_change(df; metric = :fg3, exp_early = 1, exp_late = 5, min_attempts = 50)
    paired_3p_1_8 = paired_career_change(df; metric = :fg3, exp_early = 1, exp_late = 8, min_attempts = 50)
    era_df = era_summary(df)

    @info "Step 3/5: Fitting Free Throw (FT%) longitudinal Binomial GLMM suite..."
    panel_ft = prepare_shooting_panel(df; metric = :ft, min_attempts = 10, max_experience = 15)
    ft_null = fit_null_glmm(panel_ft; metric = :ft, era_control = :fixed, fast = true)
    ft_log = fit_experience_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed, fast = true)
    ft_quad = fit_experience_glmm(panel_ft; metric = :ft, shape = :quadratic, era_control = :fixed, fast = true)
    ft_fac = fit_experience_glmm(panel_ft; metric = :ft, shape = :factor, era_control = :fixed, fast = true)
    ft_rs = fit_random_slope_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed, fast = true)
    ft_olre = fit_experience_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed, olre = true, fast = true)
    ft_age = fit_age_experience_glmm(panel_ft; metric = :ft, era_control = :fixed, fast = true)
    ft_pos = fit_position_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed, fast = true)

    ft_cmp = compare_models(
        "M0: Null (No Growth)" => ft_null,
        "M1: Log Experience" => ft_log,
        "M2: Quadratic Experience" => ft_quad,
        "M3: Random Slope (Log Exp)" => ft_rs,
    )

    @info "Step 4/5: Fitting Three-Point (3P% & 3PAr) longitudinal Binomial GLMM suite..."
    panel_3p = prepare_shooting_panel(df; metric = :fg3, min_attempts = 10, max_experience = 15)
    tp_null = fit_null_glmm(panel_3p; metric = :fg3, era_control = :fixed, fast = true)
    tp_log = fit_experience_glmm(panel_3p; metric = :fg3, shape = :log, era_control = :fixed, fast = true)
    tp_fac = fit_experience_glmm(panel_3p; metric = :fg3, shape = :factor, era_control = :fixed, fast = true)
    tp_rs = fit_random_slope_glmm(panel_3p; metric = :fg3, shape = :log, era_control = :fixed, fast = true)
    tp_vol = fit_volume_glmm(panel_3p; metric = :fg3, shape = :log, era_control = :fixed, fast = true)
    tp_pos = fit_position_glmm(panel_3p; metric = :fg3, shape = :log, era_control = :fixed, fast = true)
    three_par_mod = fit_three_par_glmm(df; min_fga = 50, max_experience = 15, shape = :log, era_control = :fixed, fast = true)

    tp_cmp = compare_models(
        "M0: Null (No Growth)" => tp_null,
        "M1: Log Experience" => tp_log,
        "M2: Random Slope (Log Exp)" => tp_rs,
    )

    ft_gains = experience_gain_table(ft_rs; from_exp = 1, to_exps = [3, 5, 8, 10], baseline_probs = [0.65, 0.75, 0.85])
    tp_gains = experience_gain_table(tp_rs; from_exp = 1, to_exps = [3, 5, 8, 10], baseline_probs = [0.30, 0.35, 0.40])
    three_par_gains = experience_gain_table(three_par_mod; from_exp = 1, to_exps = [3, 5, 8, 10], baseline_probs = [0.15, 0.25, 0.35])

    top_ft = top_improvers(ft_rs; n = 15, min_career_attempts = 1000, min_seasons = 6, compare_exp = 8)
    top_3p = top_improvers(tp_rs; n = 15, min_career_attempts = 600, min_seasons = 6, compare_exp = 8)
    # Fallback threshold if synthetic/small dataset is used
    if nrow(top_ft) < 6
        top_ft = top_improvers(ft_rs; n = 15, min_career_attempts = 200, min_seasons = 4, compare_exp = 8)
    end
    if nrow(top_3p) < 6
        top_3p = top_improvers(tp_rs; n = 15, min_career_attempts = 100, min_seasons = 4, compare_exp = 8)
    end

    @info "Step 5/5: Rendering publication-quality figures & saving results.json..."
    fig1 = plot_survivorship_illusion(df; metric = :ft, min_attempts = 20, max_experience = 14)
    save_figure_pair(fig1, joinpath(fig_dir, "fig1_survivorship_ft"))

    fig2 = plot_era_drift(df)
    save_figure_pair(fig2, joinpath(fig_dir, "fig2_era_drift"))

    fig3 = plot_aging_curve(ft_rs; factor_res = ft_fac, baseline_probs = [0.65, 0.75, 0.85], max_experience = 14)
    save_figure_pair(fig3, joinpath(fig_dir, "fig3_aging_ft"))

    fig4 = plot_aging_curve(tp_rs; factor_res = tp_fac, baseline_probs = [0.30, 0.35, 0.40], max_experience = 14)
    save_figure_pair(fig4, joinpath(fig_dir, "fig4_aging_3p"))

    hl_players = first(top_ft.player_name, min(6, nrow(top_ft)))
    fig5 = plot_improvement_heterogeneity(
        ft_rs;
        highlight_players = hl_players,
        min_career_attempts = 500,
        min_seasons = 5,
        compare_exp = 8,
    )
    save_figure_pair(fig5, joinpath(fig_dir, "fig5_heterogeneity_ft"))

    legend_players = [
        "Stephen Curry",
        "LeBron James",
        "Kevin Durant",
        "Michael Jordan",
        "Kobe Bryant",
        "Kawhi Leonard",
        "Shaquille O'Neal",
        "Allen Iverson",
        "Yao Ming",
    ]
    avail_names = Set(df.player_name)
    fig6_players = [p for p in legend_players if p in avail_names]
    if isempty(fig6_players)
        fig6_players = hl_players
    end
    fig6 = plot_player_trajectories(
        df,
        ft_rs,
        fig6_players;
        metric = :ft,
        max_experience = 22,
        size = (1100, 840),
        title = "Nine NBA Legends: Seasonal FT% vs. GLMM True-Skill Trajectory (1996–2025)",
    )
    save_figure_pair(fig6, joinpath(fig_dir, "fig6_player_trajectories_ft"))

    fig7 = plot_position_comparison(ft_pos, tp_pos; max_experience = 12)
    save_figure_pair(fig7, joinpath(fig_dir, "fig7_position_comparison"))

    # Case study players: 3 famous improvers (top row) vs 3 notable bottom-tail decliners (bottom row)
    case_improvers = ["Jason Kidd", "Kawhi Leonard", "Brook Lopez"]
    case_decliners = ["Andre Iguodala", "Giannis Antetokounmpo", "Russell Westbrook"]
    case_all = vcat(case_improvers, case_decliners)
    fig8_players = [p for p in case_all if p in avail_names]
    if length(fig8_players) < 6
        bot_ft = top_improvers(ft_rs; n = 3, min_career_attempts = 200, min_seasons = 4, compare_exp = 8, ascending = true)
        fig8_players = vcat(first(top_ft.player_name, min(3, nrow(top_ft))), bot_ft.player_name)
    end
    fig8 = plot_player_trajectories(
        df,
        ft_rs,
        fig8_players;
        metric = :ft,
        max_experience = 20,
        size = (1080, 640),
        title = "Two Tails of Shooting Development: Iconic Improvers (Top) vs. Notable Decliners (Bottom)",
    )
    save_figure_pair(fig8, joinpath(fig_dir, "fig8_extremes_case_studies"))

    # Compute exact case-study table records for both EN and ZH articles
    blups_ft_all = player_improvement_blups(ft_rs; compare_exp = 8)
    blups_3p_all = player_improvement_blups(tp_rs; compare_exp = 8)
    case_records = Dict{String, Any}[]
    for (group_tag, plist) in (("improver", case_improvers), ("decliner", case_decliners))
        for nm in plist
            sub = sort(filter(r -> r.player_name == nm, df), :season)
            nrow(sub) == 0 && continue
            e1 = first(sub, min(3, nrow(sub)))
            e2 = last(sub, min(3, nrow(sub)))
            b_ft = filter(r -> r.player_name == nm, blups_ft_all)
            b_3p = filter(r -> r.player_name == nm, blups_3p_all)
            push!(
                case_records,
                Dict{String, Any}(
                    "group" => group_tag,
                    "player_name" => nm,
                    "position_group" => sub.position_group[1],
                    "seasons_observed" => nrow(sub),
                    "total_fta" => sum(sub.fta),
                    "total_fg3a" => sum(sub.fg3a),
                    "early3_ft" => sum(e1.fta) > 0 ? sum(e1.ftm) / sum(e1.fta) : nothing,
                    "late3_ft" => sum(e2.fta) > 0 ? sum(e2.ftm) / sum(e2.fta) : nothing,
                    "early3_3p" => sum(e1.fg3a) > 0 ? sum(e1.fg3m) / sum(e1.fg3a) : nothing,
                    "early3_3pa" => sum(e1.fg3a),
                    "late3_3p" => sum(e2.fg3a) > 0 ? sum(e2.fg3m) / sum(e2.fg3a) : nothing,
                    "late3_3pa" => sum(e2.fg3a),
                    "ft_y1_blup" => nrow(b_ft) > 0 ? b_ft.implied_y1_pct[1] : nothing,
                    "ft_y8_blup" => nrow(b_ft) > 0 ? b_ft.implied_cmp_pct[1] : nothing,
                    "ft_gain_blup" => nrow(b_ft) > 0 ? b_ft.implied_gain_pp[1] : nothing,
                    "tp_gain_blup" => nrow(b_3p) > 0 ? b_3p.implied_gain_pp[1] : nothing,
                ),
            )
        end
    end

    # Brook Lopez career range-unlock split (Years 1-8 vs Years 9+)
    bl_df = filter(r -> r.player_name == "Brook Lopez", df)
    lopez_split = if nrow(bl_df) > 0
        early_bl = filter(r -> r.experience <= 8, bl_df)
        late_bl = filter(r -> r.experience >= 9, bl_df)
        Dict{String, Any}(
            "early_3pa" => sum(early_bl.fg3a),
            "early_3pm" => sum(early_bl.fg3m),
            "late_3pa" => sum(late_bl.fg3a),
            "late_3pm" => sum(late_bl.fg3m),
            "late_3p_pct" => sum(late_bl.fg3a) > 0 ? sum(late_bl.fg3m) / sum(late_bl.fg3a) : nothing,
        )
    else
        Dict{String, Any}()
    end

    # Compute key headline numbers for prose templates
    naive_y1_ft = nrow(naive_ft) >= 1 ? naive_ft.agg_pct[1] : NaN
    naive_y10_ft = any(naive_ft.experience .== 10) ? filter(r -> r.experience == 10, naive_ft).agg_pct[1] : naive_ft.agg_pct[end]
    y1_short_rows = filter(r -> r.tier == "1-3 yrs" && r.experience == 1, strata_ft)
    y1_mid_rows = filter(r -> r.tier == "4-7 yrs" && r.experience == 1, strata_ft)
    y1_vet_rows = filter(r -> r.tier == "8-11 yrs" && r.experience == 1, strata_ft)
    y1_long_rows = filter(r -> r.tier == "12+ yrs" && r.experience == 1, strata_ft)
    y1_short_ft = nrow(y1_short_rows) > 0 ? y1_short_rows.agg_pct[1] : NaN
    y1_mid_ft = nrow(y1_mid_rows) > 0 ? y1_mid_rows.agg_pct[1] : NaN
    y1_vet_ft = nrow(y1_vet_rows) > 0 ? y1_vet_rows.agg_pct[1] : NaN
    y1_long_ft = nrow(y1_long_rows) > 0 ? y1_long_rows.agg_pct[1] : NaN

    results = Dict{String, Any}(
        "generated_at" => string(Dates.now()),
        "source" => isnothing(parquet_path) ? (isnothing(csv_path) ? String(source) : "csv") : "parquet",
        "dataset" => Dict(
            "n_rows" => nrow(df),
            "n_players" => length(unique(df.player_id)),
            "season_min" => minimum(df.season),
            "season_max" => maximum(df.season),
            "n_seasons" => length(unique(df.season)),
            "total_fta" => sum(df.fta),
            "total_fg3a" => sum(df.fg3a),
            "ft_panel_rows" => nrow(panel_ft),
            "ft_panel_players" => length(unique(panel_ft.player_id)),
            "tp_panel_rows" => nrow(panel_3p),
            "tp_panel_players" => length(unique(panel_3p.player_id)),
        ),
        "diagnostics" => Dict(
            "naive_y1_ft" => naive_y1_ft,
            "naive_y10_ft" => naive_y10_ft,
            "naive_ft_jump_pp" => 100.0 * (naive_y10_ft - naive_y1_ft),
            "y1_short_career_ft" => isnan(y1_short_ft) ? nothing : y1_short_ft,
            "y1_mid_career_ft" => isnan(y1_mid_ft) ? nothing : y1_mid_ft,
            "y1_vet_career_ft" => isnan(y1_vet_ft) ? nothing : y1_vet_ft,
            "y1_long_career_ft" => isnan(y1_long_ft) ? nothing : y1_long_ft,
            "paired_ft_1_5" => nt_to_dict(paired_ft_1_5.summary),
            "paired_ft_1_8" => nt_to_dict(paired_ft_1_8.summary),
            "paired_3p_1_5" => nt_to_dict(paired_3p_1_5.summary),
            "paired_3p_1_8" => nt_to_dict(paired_3p_1_8.summary),
            "era_start_ft" => era_df.ft_pct[1],
            "era_end_ft" => era_df.ft_pct[end],
            "era_start_3p" => era_df.fg3_pct[1],
            "era_end_3p" => era_df.fg3_pct[end],
            "era_start_3par" => era_df.three_par[1],
            "era_end_3par" => era_df.three_par[end],
        ),
        "ft_models" => Dict(
            "comparison" => df_to_records(ft_cmp),
            "random_slope_fe" => df_to_records(fixed_effects_table(ft_rs)),
            "random_slope_re" => nt_to_dict(random_effects_summary(ft_rs)),
            "random_slope_dispersion" => ft_rs.dispersion,
            "olre_fe" => df_to_records(fixed_effects_table(ft_olre)),
            "olre_re" => nt_to_dict(random_effects_summary(ft_olre)),
            "olre_dispersion" => ft_olre.dispersion,
            "age_experience_fe" => df_to_records(fixed_effects_table(ft_age)),
            "position_fe" => df_to_records(fixed_effects_table(ft_pos)),
            "gains" => df_to_records(ft_gains),
            "top_improvers" => df_to_records(top_ft),
        ),
        "tp_models" => Dict(
            "comparison" => df_to_records(tp_cmp),
            "random_slope_fe" => df_to_records(fixed_effects_table(tp_rs)),
            "random_slope_re" => nt_to_dict(random_effects_summary(tp_rs)),
            "random_slope_dispersion" => tp_rs.dispersion,
            "volume_fe" => df_to_records(fixed_effects_table(tp_vol)),
            "position_fe" => df_to_records(fixed_effects_table(tp_pos)),
            "three_par_fe" => df_to_records(fixed_effects_table(three_par_mod)),
            "gains" => df_to_records(tp_gains),
            "three_par_gains" => df_to_records(three_par_gains),
            "top_improvers" => df_to_records(top_3p),
        ),
        "case_studies" => Dict(
            "players" => case_records,
            "lopez_split" => lopez_split,
        ),
        "figures" => Dict(
            "fig1_survivorship_ft" => "fig1_survivorship_ft.svg",
            "fig2_era_drift" => "fig2_era_drift.svg",
            "fig3_aging_ft" => "fig3_aging_ft.svg",
            "fig4_aging_3p" => "fig4_aging_3p.svg",
            "fig5_heterogeneity_ft" => "fig5_heterogeneity_ft.svg",
            "fig6_player_trajectories_ft" => "fig6_player_trajectories_ft.svg",
            "fig7_position_comparison" => "fig7_position_comparison.svg",
            "fig8_extremes_case_studies" => "fig8_extremes_case_studies.svg",
        ),
    )

    json_path = joinpath(out_dir, "results.json")
    open(json_path, "w") do io
        JSON.print(io, results, 2)
    end
    @info "Shooting study complete!" results = json_path figures = fig_dir
    return results
end

if abspath(PROGRAM_FILE) == @__FILE__
    let source = :sportsdataverse, parquet_path = nothing, csv_path = nothing, force_fetch = false
        for arg in ARGS
            if startswith(arg, "--source=")
                source = Symbol(split(arg, "="; limit = 2)[2])
            elseif startswith(arg, "--parquet=")
                parquet_path = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--csv=")
                csv_path = split(arg, "="; limit = 2)[2]
            elseif arg == "--force"
                force_fetch = true
            end
        end
        run_shooting_study(;
            source = source,
            parquet_path = parquet_path,
            csv_path = csv_path,
            force_fetch = force_fetch,
        )
    end
end
