# Descriptive diagnostics, style quadrants, champion profiles, and case studies

function _quantile_bins(x::AbstractVector{<:Real}, n_bins::Int)::Vector{Int}
    n = length(x)
    n == 0 && return Int[]
    ord = sortperm(x)
    bins = Vector{Int}(undef, n)
    for (rank_i, orig_i) in enumerate(ord)
        b = clamp(ceil(Int, rank_i * n_bins / n), 1, n_bins)
        bins[orig_i] = b
    end
    return bins
end

"""
    era_possession_trends(rs_panel::DataFrame) -> DataFrame

Compute per-season league means and standard deviations (2014–2026) for offensive rating,
primary ball-handler possession time & share, team HHI concentration, touch duration,
passes made, and offensive distance/speed.
"""
function era_possession_trends(rs_panel::DataFrame)::DataFrame
    nrow(rs_panel) == 0 && return DataFrame()
    rows = NamedTuple[]
    for sdf in groupby(sort(rs_panel, :season), :season)
        push!(
            rows,
            (
                season = Int(sdf.season[1]),
                n_teams = nrow(sdf),
                off_rating_mean = mean(sdf.off_rating),
                off_rating_sd = std(sdf.off_rating),
                top1_top_pg_mean = mean(sdf.top1_top_pg),
                top1_top_pg_sd = std(sdf.top1_top_pg),
                top1_top_pg_max = maximum(sdf.top1_top_pg),
                top1_top_share_mean = mean(sdf.top1_top_share),
                top1_top_share_sd = std(sdf.top1_top_share),
                top_hhi_mean = mean(sdf.top_hhi),
                top_hhi_sd = std(sdf.top_hhi),
                top1_sec_per_touch_mean = mean(sdf.top1_sec_per_touch),
                top1_sec_per_touch_sd = std(sdf.top1_sec_per_touch),
                team_passes_pg_mean = mean(sdf.team_passes_pg),
                team_passes_pg_sd = std(sdf.team_passes_pg),
                team_dist_off_pg_mean = mean(sdf.team_dist_off_pg),
                team_dist_off_pg_sd = std(sdf.team_dist_off_pg),
                team_avg_speed_off_mean = mean(sdf.team_avg_speed_off),
                team_avg_speed_off_sd = std(sdf.team_avg_speed_off),
            ),
        )
    end
    return DataFrame(rows)
end

"""
    style_bin_summary(rs_panel::DataFrame; by_col=:top1_top_pg, n_bins=4) -> DataFrame

Stratify team-seasons into `n_bins` equal-count quantile bins of `by_col` and summarize
offensive firepower (`r_ortg`), Four Factors, winning percentage, star talent (`star_pie`),
and ball movement (`team_passes_pg`).
"""
function style_bin_summary(
    rs_panel::DataFrame;
    by_col::Symbol = :top1_top_pg,
    n_bins::Int = 4,
)::DataFrame
    nrow(rs_panel) == 0 && return DataFrame()
    hasproperty(rs_panel, by_col) || throw(ArgumentError("Column :$by_col not found in rs_panel"))

    work = DataFrame(rs_panel; copycols = true)
    work._bin = _quantile_bins(Float64.(work[!, by_col]), n_bins)

    rows = NamedTuple[]
    for b in 1:n_bins
        sub = filter(r -> r._bin == b, work)
        nrow(sub) == 0 && continue
        vals = Float64.(sub[!, by_col])
        lbl = if n_bins == 4
            ("Q1 (Lowest)", "Q2", "Q3", "Q4 (Highest)")[b]
        elseif n_bins == 3
            ("T1 (Low)", "T2 (Mid)", "T3 (High)")[b]
        else
            "Bin $b"
        end
        push!(
            rows,
            (
                bin = b,
                bin_label = lbl,
                n_teams = nrow(sub),
                metric_min = minimum(vals),
                metric_max = maximum(vals),
                metric_mean = mean(vals),
                r_ortg_mean = mean(sub.r_ortg),
                r_ortg_se = std(sub.r_ortg) / sqrt(nrow(sub)),
                w_pct_mean = mean(sub.w_pct),
                net_rating_mean = mean(sub.net_rating),
                r_efg_mean = mean(sub.r_efg),
                r_tov_mean = mean(sub.r_tov),
                r_fta_rate_mean = mean(sub.r_fta_rate),
                r_oreb_mean = mean(sub.r_oreb),
                r_ast_pct_mean = mean(sub.r_ast_pct),
                star_pie_mean = mean(sub.star_pie),
                team_passes_pg_mean = mean(sub.team_passes_pg),
                team_dist_off_pg_mean = mean(sub.team_dist_off_pg),
            ),
        )
    end
    return DataFrame(rows)
end

"""
    quadrant_summary(rs_panel::DataFrame, paired_panel::DataFrame) -> DataFrame

Split all team-seasons by the median primary handler possession time (`top1_top_pg`) and
median team passes per game (`team_passes_pg`) into four offensive style quadrants,
summarizing regular-season offense/winning and playoff progression/retention.
"""
function quadrant_summary(rs_panel::DataFrame, paired_panel::DataFrame)::DataFrame
    nrow(rs_panel) == 0 && return DataFrame()

    med_top = median(rs_panel.top1_top_pg)
    med_pass = median(rs_panel.team_passes_pg)

    po_lookup = Dict{Tuple{String, Int}, DataFrameRow}()
    for r in eachrow(paired_panel)
        po_lookup[(String(r.team_id), Int(r.season))] = r
    end

    quad_specs = [
        ("Balanced Motion", "Low TOP / High Pass", r -> r.top1_top_pg <= med_top && r.team_passes_pg > med_pass),
        ("Hybrid Motion-Star", "High TOP / High Pass", r -> r.top1_top_pg > med_top && r.team_passes_pg > med_pass),
        ("Low-Pass Dispersed", "Low TOP / Low Pass", r -> r.top1_top_pg <= med_top && r.team_passes_pg <= med_pass),
        ("Heliocentric Iso", "High TOP / Low Pass", r -> r.top1_top_pg > med_top && r.team_passes_pg <= med_pass),
    ]

    rows = NamedTuple[]
    for (qname, qshort, pred) in quad_specs
        sub = filter(pred, rs_panel)
        n = nrow(sub)
        n == 0 && continue
        po_rows = [po_lookup[(String(r.team_id), Int(r.season))] for r in eachrow(sub) if haskey(po_lookup, (String(r.team_id), Int(r.season)))]
        n_po = length(po_rows)
        n_cf = count(r -> r.made_conf_finals, po_rows)
        n_ch = count(r -> r.won_title, po_rows)
        po_delta_mean = n_po > 0 ? mean(r.po_r_ortg_delta for r in po_rows) : NaN
        po_raw_delta_mean = n_po > 0 ? mean(r.po_ortg_raw_delta for r in po_rows) : NaN

        push!(
            rows,
            (
                quadrant = qname,
                quadrant_short = qshort,
                med_top1_top_pg = med_top,
                med_team_passes_pg = med_pass,
                n_teams = n,
                top1_top_pg_mean = mean(sub.top1_top_pg),
                team_passes_pg_mean = mean(sub.team_passes_pg),
                r_ortg_mean = mean(sub.r_ortg),
                r_ortg_se = std(sub.r_ortg) / sqrt(n),
                w_pct_mean = mean(sub.w_pct),
                net_rating_mean = mean(sub.net_rating),
                r_efg_mean = mean(sub.r_efg),
                r_tov_mean = mean(sub.r_tov),
                star_pie_mean = mean(sub.star_pie),
                n_playoff = n_po,
                playoff_rate = n_po / n,
                n_conf_finals = n_cf,
                n_champions = n_ch,
                po_r_ortg_delta_mean = po_delta_mean,
                po_ortg_raw_delta_mean = po_raw_delta_mean,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    champion_profiles(rs_panel::DataFrame, paired_panel::DataFrame) -> DataFrame

Extract the possession style, ball movement, and offensive efficiency profiles of every
NBA Champion (`po_w >= 16`) in `paired_panel`, along with season-matched percentile rank
of `rs_top1_top_pg` within the champion's regular season.
"""
function champion_profiles(rs_panel::DataFrame, paired_panel::DataFrame)::DataFrame
    champs = filter(r -> r.won_title, paired_panel)
    nrow(champs) == 0 && return DataFrame()

    rows = NamedTuple[]
    for cr in eachrow(sort(champs, :season))
        yr = Int(cr.season)
        rs_yr = filter(r -> r.season == yr, rs_panel)
        pct_top = nrow(rs_yr) > 0 ? mean(rs_yr.top1_top_pg .<= cr.rs_top1_top_pg) : NaN
        pct_pass = nrow(rs_yr) > 0 ? mean(rs_yr.team_passes_pg .<= cr.rs_team_passes_pg) : NaN
        push!(
            rows,
            (
                season = yr,
                team_id = String(cr.team_id),
                team_name = String(cr.team_name),
                team_abbreviation = String(cr.team_abbreviation),
                rs_w = Int(cr.rs_w),
                rs_w_pct = Float64(cr.rs_w_pct),
                po_w = Int(cr.po_w),
                top1_player_name = String(cr.rs_top1_player_name),
                top1_player_name_ascii = String(cr.rs_top1_player_name_ascii),
                rs_top1_top_pg = Float64(cr.rs_top1_top_pg),
                rs_top1_top_share = Float64(cr.rs_top1_top_share),
                rs_top_hhi = Float64(cr.rs_top_hhi),
                rs_top1_sec_per_touch = Float64(cr.rs_top1_sec_per_touch),
                rs_team_passes_pg = Float64(cr.rs_team_passes_pg),
                rs_team_dist_off_pg = Float64(cr.rs_team_dist_off_pg),
                rs_r_ortg = Float64(cr.rs_r_ortg),
                po_r_ortg = Float64(cr.po_r_ortg),
                po_r_ortg_delta = Float64(cr.po_r_ortg_delta),
                po_ortg_raw_delta = Float64(cr.po_ortg_raw_delta),
                po_top1_top_delta = Float64(cr.po_top1_top_delta),
                top1_top_pctile = pct_top,
                passes_pctile = pct_pass,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    playoff_dropoff_by_tier(paired_panel::DataFrame; n_bins=3) -> DataFrame

Group playoff teams by Regular Season primary ball-handler possession time (`rs_top1_top_pg`)
into `n_bins` tiers and compare RS vs. PO offensive efficiency, possession concentration shift,
and deep playoff advancement rates.
"""
function playoff_dropoff_by_tier(paired_panel::DataFrame; n_bins::Int = 3)::DataFrame
    nrow(paired_panel) == 0 && return DataFrame()
    work = DataFrame(paired_panel; copycols = true)
    work._tier = _quantile_bins(Float64.(work.rs_top1_top_pg), n_bins)

    rows = NamedTuple[]
    for b in 1:n_bins
        sub = filter(r -> r._tier == b, work)
        nrow(sub) == 0 && continue
        lbl = n_bins == 3 ? ("Low Dominance", "Moderate Dominance", "High Dominance (Heliocentric)")[b] : "Tier $b"
        push!(
            rows,
            (
                tier = b,
                tier_label = lbl,
                n_teams = nrow(sub),
                rs_top1_top_pg_mean = mean(sub.rs_top1_top_pg),
                rs_team_passes_pg_mean = mean(sub.rs_team_passes_pg),
                rs_r_ortg_mean = mean(sub.rs_r_ortg),
                po_r_ortg_mean = mean(sub.po_r_ortg),
                po_r_ortg_delta_mean = mean(sub.po_r_ortg_delta),
                po_r_ortg_delta_se = std(sub.po_r_ortg_delta) / sqrt(nrow(sub)),
                po_ortg_raw_delta_mean = mean(sub.po_ortg_raw_delta),
                po_top1_top_delta_mean = mean(sub.po_top1_top_delta),
                po_passes_delta_mean = mean(sub.po_passes_delta),
                po_w_mean = mean(sub.po_w),
                conf_finals_rate = mean(sub.made_conf_finals),
                champion_rate = mean(sub.won_title),
            ),
        )
    end
    return DataFrame(rows)
end

"""
    hub_vs_heliocentric_summary(player_panel::DataFrame, rs_panel::DataFrame;
                                min_touches_pg=65.0) -> NamedTuple

Contrast high-touch primary offensive engines (`touches_pg >= min_touches_pg`) by their
seconds per touch (`avg_sec_per_touch`):
- `"Quick-Touch Hub"` (`< 3.5` sec/touch, e.g. Jokić / Sabonis / Green)
- `"Balanced Creator"` (`3.5–5.0` sec/touch, e.g. Curry / LeBron / Haliburton)
- `"Heliocentric"` (`>= 5.0` sec/touch, e.g. Harden / Dončić / Young)

Returns `(players = DataFrame, summary = DataFrame)`.
"""
function hub_vs_heliocentric_summary(
    player_panel::DataFrame,
    rs_panel::DataFrame;
    min_touches_pg::Real = 65.0,
)
    hi = filter(r -> r.touches_pg >= min_touches_pg, player_panel)
    if nrow(hi) == 0
        # Graceful fallback for smaller/synthetic panels
        hi = copy(player_panel)
    end

    team_lookup = select(
        rs_panel,
        :team_id,
        :season,
        :team_name,
        :r_ortg,
        :w_pct,
        :net_rating,
        :team_passes_pg,
        :r_ast_pct,
    )
    rename!(
        team_lookup,
        :r_ortg => :team_r_ortg,
        :w_pct => :team_w_pct,
        :net_rating => :team_net_rating,
    )
    joined = innerjoin(hi, team_lookup; on = [:team_id, :season])
    nrow(joined) == 0 && return (players = DataFrame(), summary = DataFrame())

    archetypes = String[]
    for r in eachrow(joined)
        if r.avg_sec_per_touch < 3.5
            push!(archetypes, "Quick-Touch Hub")
        elseif r.avg_sec_per_touch < 5.0
            push!(archetypes, "Balanced Creator")
        else
            push!(archetypes, "Heliocentric")
        end
    end
    joined.archetype = archetypes

    sum_rows = NamedTuple[]
    for arch in ("Quick-Touch Hub", "Balanced Creator", "Heliocentric")
        sub = filter(r -> r.archetype == arch, joined)
        nrow(sub) == 0 && continue
        push!(
            sum_rows,
            (
                archetype = arch,
                n_player_seasons = nrow(sub),
                touches_pg_mean = mean(sub.touches_pg),
                time_of_poss_pg_mean = mean(sub.time_of_poss_pg),
                avg_sec_per_touch_mean = mean(sub.avg_sec_per_touch),
                passes_made_pg_mean = mean(sub.passes_made_pg),
                passes_per_top_mean = mean(sub.passes_per_top),
                pts_per_touch_mean = mean(sub.pts_per_touch),
                usg_pct_mean = mean(sub.usg_pct),
                ts_pct_mean = mean(sub.ts_pct),
                team_r_ortg_mean = mean(sub.team_r_ortg),
                team_r_ortg_se = std(sub.team_r_ortg) / sqrt(nrow(sub)),
                team_w_pct_mean = mean(sub.team_w_pct),
                team_net_rating_mean = mean(sub.team_net_rating),
                team_passes_pg_mean = mean(sub.team_passes_pg),
            ),
        )
    end

    sort!(joined, :touches_pg; rev = true)
    return (players = joined, summary = DataFrame(sum_rows))
end

"""
    extract_case_studies(rs_panel::DataFrame, paired_panel::DataFrame,
                         player_panel::DataFrame) -> NamedTuple

Extract structured case-study tables for iconic offensive archetypes (`iconic_teams`) and
within-franchise / within-star longitudinal style transitions (`warriors_transition`,
`mavs_transition`, `nuggets_transition`, `harden_trajectory`).
"""
function extract_case_studies(
    rs_panel::DataFrame,
    paired_panel::DataFrame,
    player_panel::DataFrame,
)
    po_map = Dict{Tuple{String, Int}, DataFrameRow}()
    for r in eachrow(paired_panel)
        po_map[(String(r.team_id), Int(r.season))] = r
    end

    function _team_record(r::DataFrameRow, tag::String)
        pr = get(po_map, (String(r.team_id), Int(r.season)), nothing)
        return (
            tag = tag,
            season = Int(r.season),
            team_id = String(r.team_id),
            team_abbreviation = String(r.team_abbreviation),
            team_name = String(r.team_name),
            top1_player_name = String(r.top1_player_name),
            top1_player_name_ascii = String(r.top1_player_name_ascii),
            top1_top_pg = Float64(r.top1_top_pg),
            top1_top_share = Float64(r.top1_top_share),
            top_hhi = Float64(r.top_hhi),
            top1_sec_per_touch = Float64(r.top1_sec_per_touch),
            team_passes_pg = Float64(r.team_passes_pg),
            team_dist_off_pg = Float64(r.team_dist_off_pg),
            r_ortg = Float64(r.r_ortg),
            w_pct = Float64(r.w_pct),
            net_rating = Float64(r.net_rating),
            po_r_ortg = isnothing(pr) ? NaN : Float64(pr.po_r_ortg),
            po_r_ortg_delta = isnothing(pr) ? NaN : Float64(pr.po_r_ortg_delta),
            po_round = isnothing(pr) ? "Missed PO" : String(pr.po_round),
        )
    end

    iconic_targets = [
        (2014, "SAS", "2014 Spurs (Motion Title)"),
        (2015, "GSW", "2015 Warriors (Kerr Year 1)"),
        (2016, "GSW", "2016 Warriors (73-Win)"),
        (2017, "GSW", "2017 Warriors (KD Motion)"),
        (2018, "HOU", "2018 Rockets (Harden/CP3)"),
        (2019, "HOU", "2019 Rockets (Peak Harden)"),
        (2023, "DEN", "2023 Nuggets (Jokic Hub)"),
        (2024, "BOS", "2024 Celtics (5-Out Balance)"),
        (2024, "DAL", "2024 Mavericks (Luka/Kyrie)"),
    ]

    iconic_rows = NamedTuple[]
    seen_keys = Set{Tuple{Int, String}}()
    for (yr, abbr, tag) in iconic_targets
        sub = filter(r -> r.season == yr && r.team_abbreviation == abbr, rs_panel)
        if nrow(sub) > 0
            r = sub[1, :]
            push!(iconic_rows, _team_record(r, tag))
            push!(seen_keys, (Int(r.season), String(r.team_id)))
        end
    end

    # Ensure 2025 & 2026 Champions and all-time max top1_top_pg are included
    for cr in eachrow(filter(r -> r.won_title && r.season >= 2025, paired_panel))
        sub = filter(r -> r.season == cr.season && r.team_id == cr.team_id, rs_panel)
        if nrow(sub) > 0 && !((Int(sub.season[1]), String(sub.team_id[1])) in seen_keys)
            push!(iconic_rows, _team_record(sub[1, :], "$(cr.season) Champion"))
            push!(seen_keys, (Int(sub.season[1]), String(sub.team_id[1])))
        end
    end
    if nrow(rs_panel) > 0
        max_r = rs_panel[argmax(rs_panel.top1_top_pg), :]
        if !((Int(max_r.season), String(max_r.team_id)) in seen_keys)
            push!(iconic_rows, _team_record(max_r, "Peak Single-Handler TOP"))
            push!(seen_keys, (Int(max_r.season), String(max_r.team_id)))
        end
    end
    iconic_df = DataFrame(iconic_rows)
    nrow(iconic_df) > 0 && sort!(iconic_df, [:season, :top1_top_pg])

    function _franchise_window(abbr::String, yrs)
        sub = sort(filter(r -> r.team_abbreviation == abbr && r.season in yrs, rs_panel), :season)
        return DataFrame([_team_record(r, abbr) for r in eachrow(sub)])
    end

    warriors_df = _franchise_window("GSW", 2014:2019)
    mavs_df = _franchise_window("DAL", 2020:2026)
    nuggets_df = _franchise_window("DEN", 2018:2026)

    # James Harden longitudinal team-style trajectory
    harden_p = sort(
        filter(r -> ascii_fold(r.player_name) == "James Harden" && r.season in 2014:2026, player_panel),
        :season,
    )
    harden_rows = NamedTuple[]
    for pr in eachrow(harden_p)
        t_sub = filter(r -> r.team_id == pr.team_id && r.season == pr.season, rs_panel)
        nrow(t_sub) == 0 && continue
        tr = t_sub[1, :]
        push!(
            harden_rows,
            (
                season = Int(pr.season),
                team_abbreviation = String(pr.team_abbreviation),
                time_of_poss_pg = Float64(pr.time_of_poss_pg),
                avg_sec_per_touch = Float64(pr.avg_sec_per_touch),
                passes_made_pg = Float64(pr.passes_made_pg),
                usg_pct = Float64(pr.usg_pct),
                ts_pct = Float64(pr.ts_pct),
                team_r_ortg = Float64(tr.r_ortg),
                team_w_pct = Float64(tr.w_pct),
                team_passes_pg = Float64(tr.team_passes_pg),
            ),
        )
    end
    harden_df = DataFrame(harden_rows)

    return (
        iconic_teams = iconic_df,
        warriors_transition = warriors_df,
        mavs_transition = mavs_df,
        nuggets_transition = nuggets_df,
        harden_trajectory = harden_df,
    )
end
