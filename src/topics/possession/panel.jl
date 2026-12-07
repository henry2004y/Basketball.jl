# Panel builders, multi-dimensional possession metrics, and era-relative outcome standardization

const _DIACRITIC_MAP = Dict{Char, Char}(
    'á' => 'a', 'à' => 'a', 'â' => 'a', 'ä' => 'a', 'ã' => 'a', 'å' => 'a', 'ā' => 'a', 'ă' => 'a', 'ą' => 'a',
    'Á' => 'A', 'À' => 'A', 'Â' => 'A', 'Ä' => 'A', 'Ã' => 'A', 'Å' => 'A', 'Ā' => 'A', 'Ă' => 'A', 'Ą' => 'A',
    'ć' => 'c', 'č' => 'c', 'ç' => 'c', 'ĉ' => 'c', 'ċ' => 'c',
    'Ć' => 'C', 'Č' => 'C', 'Ç' => 'C', 'Ĉ' => 'C', 'Ċ' => 'C',
    'ď' => 'd', 'đ' => 'd', 'ð' => 'd',
    'Ď' => 'D', 'Đ' => 'D', 'Ð' => 'D',
    'é' => 'e', 'è' => 'e', 'ê' => 'e', 'ë' => 'e', 'ē' => 'e', 'ė' => 'e', 'ę' => 'e', 'ě' => 'e',
    'É' => 'E', 'È' => 'E', 'Ê' => 'E', 'Ë' => 'E', 'Ē' => 'E', 'Ė' => 'E', 'Ę' => 'E', 'Ě' => 'E',
    'ğ' => 'g', 'ģ' => 'g', 'ĝ' => 'g', 'ġ' => 'g',
    'Ğ' => 'G', 'Ģ' => 'G', 'Ĝ' => 'G', 'Ġ' => 'G',
    'í' => 'i', 'ì' => 'i', 'î' => 'i', 'ï' => 'i', 'ī' => 'i', 'į' => 'i', 'ı' => 'i',
    'Í' => 'I', 'Ì' => 'I', 'Î' => 'I', 'Ï' => 'I', 'Ī' => 'I', 'Į' => 'I', 'İ' => 'I',
    'ķ' => 'k', 'Ķ' => 'K',
    'ļ' => 'l', 'ł' => 'l', 'ľ' => 'l', 'ĺ' => 'l',
    'Ļ' => 'L', 'Ł' => 'L', 'Ľ' => 'L', 'Ĺ' => 'L',
    'ñ' => 'n', 'ń' => 'n', 'ň' => 'n', 'ņ' => 'n',
    'Ñ' => 'N', 'Ń' => 'N', 'Ň' => 'N', 'Ņ' => 'N',
    'ó' => 'o', 'ò' => 'o', 'ô' => 'o', 'ö' => 'o', 'õ' => 'o', 'ø' => 'o', 'ō' => 'o', 'ő' => 'o',
    'Ó' => 'O', 'Ò' => 'O', 'Ô' => 'O', 'Ö' => 'O', 'Õ' => 'O', 'Ø' => 'O', 'Ō' => 'O', 'Ő' => 'O',
    'ŕ' => 'r', 'ř' => 'r', 'ŗ' => 'r',
    'Ŕ' => 'R', 'Ř' => 'R', 'Ŗ' => 'R',
    'ś' => 's', 'š' => 's', 'ş' => 's', 'ŝ' => 's',
    'Ś' => 'S', 'Š' => 'S', 'Ş' => 'S', 'Ŝ' => 'S',
    'ť' => 't', 'ţ' => 't', 'ŧ' => 't',
    'Ť' => 'T', 'Ţ' => 'T', 'Ŧ' => 'T',
    'ú' => 'u', 'ù' => 'u', 'û' => 'u', 'ü' => 'u', 'ū' => 'u', 'ů' => 'u', 'ű' => 'u', 'ų' => 'u',
    'Ú' => 'U', 'Ù' => 'U', 'Û' => 'U', 'Ü' => 'U', 'Ū' => 'U', 'Ů' => 'U', 'Ű' => 'U', 'Ų' => 'U',
    'ý' => 'y', 'ÿ' => 'y', 'Ý' => 'Y', 'Ÿ' => 'Y',
    'ź' => 'z', 'ż' => 'z', 'ž' => 'z',
    'Ź' => 'Z', 'Ż' => 'Z', 'Ž' => 'Z',
)

"""
    ascii_fold(s::AbstractString) -> String

Fold common European diacritics (e.g. `"Luka Dončić"` -> `"Luka Doncic"`,
`"Nikola Jokić"` -> `"Nikola Jokic"`) to plain ASCII characters for reliable player matching.
"""
function ascii_fold(s::AbstractString)::String
    buf = IOBuffer()
    for ch in s
        write(buf, get(_DIACRITIC_MAP, ch, ch))
    end
    return String(take!(buf))
end

function _zscore(v::AbstractVector{<:Real})::Vector{Float64}
    x = Float64.(v)
    length(x) <= 1 && return zeros(Float64, length(x))
    s = std(x)
    (isnan(s) || s <= 1e-12) && return zeros(Float64, length(x))
    return (x .- mean(x)) ./ s
end

function _join_player_tracking_and_adv(
    player_tracking::AbstractDataFrame,
    player_advanced::AbstractDataFrame,
    season_type::AbstractString,
)::DataFrame
    pt = filter(r -> r.season_type == season_type, player_tracking)
    pa = filter(r -> r.season_type == season_type, player_advanced)
    pa_sub = select(
        pa,
        :player_id,
        :season,
        :season_type,
        :age,
        :off_rating,
        :def_rating,
        :net_rating,
        :ast_pct,
        :ts_pct,
        :efg_pct,
        :usg_pct,
        :tm_tov_pct,
        :pie,
        :pace,
        :poss,
        :team_count,
    )
    joined = leftjoin(pt, pa_sub; on = [:player_id, :season, :season_type])
    for (col, default_val) in (
        (:age, 25),
        (:team_count, 1),
        (:off_rating, 110.0),
        (:def_rating, 110.0),
        (:net_rating, 0.0),
        (:ast_pct, 0.15),
        (:ts_pct, 0.55),
        (:efg_pct, 0.52),
        (:usg_pct, 0.18),
        (:tm_tov_pct, 0.12),
        (:pie, 0.08),
        (:pace, 98.0),
        (:poss, 1000.0),
    )
        if col in (:age, :team_count)
            joined[!, col] = Int[ismissing(v) ? default_val : Int(v) for v in joined[!, col]]
        else
            joined[!, col] = Float64[ismissing(v) ? default_val : Float64(v) for v in joined[!, col]]
        end
    end
    return joined
end

"""
    build_player_possession_panel(player_tracking, player_advanced;
                                  season_type="Regular Season",
                                  min_gp=20, min_minutes=500.0) -> DataFrame

Construct a qualified player-season panel combining optical tracking possession, passing,
and movement rates with advanced efficiency and usage metrics.
"""
function build_player_possession_panel(
    player_tracking::AbstractDataFrame,
    player_advanced::AbstractDataFrame;
    season_type::AbstractString = "Regular Season",
    min_gp::Int = 20,
    min_minutes::Real = 500.0,
)::DataFrame
    df = _join_player_tracking_and_adv(player_tracking, player_advanced, season_type)
    filter!(r -> r.gp >= min_gp && r.min >= min_minutes, df)
    nrow(df) == 0 && return df

    gp_f = max.(Float64.(df.gp), 1.0)
    min_f = max.(Float64.(df.min), 1e-6)
    top_f = max.(Float64.(df.time_of_poss), 1e-6)

    df.player_name_ascii = ascii_fold.(df.player_name)
    df.min_pg = df.min ./ gp_f
    df.points_pg = df.points ./ gp_f
    df.time_of_poss_pg = df.time_of_poss ./ gp_f
    df.time_of_poss_per36 = df.time_of_poss ./ min_f .* 36.0
    df.touches_pg = df.touches ./ gp_f
    df.front_ct_touches_pg = df.front_ct_touches ./ gp_f
    df.passes_made_pg = df.passes_made ./ gp_f
    df.passes_received_pg = df.passes_received ./ gp_f
    df.ast_pg = df.ast ./ gp_f
    df.secondary_ast_pg = df.secondary_ast ./ gp_f
    df.potential_ast_pg = df.potential_ast ./ gp_f
    df.ast_pts_created_pg = df.ast_pts_created ./ gp_f
    df.dist_off_pg = df.dist_miles_off ./ gp_f
    df.dist_off_per36 = df.dist_miles_off ./ min_f .* 36.0
    df.passes_per_top = df.passes_made ./ top_f
    df.season_id = string.(df.season)
    df.team_key = string.(df.team_id)

    sort!(df, [:season, :team_id, :time_of_poss_pg]; rev = [false, false, true])
    return df
end

"""
    build_team_possession_panel(player_tracking, player_advanced, team_stats;
                                season_type="Regular Season",
                                min_player_gp=nothing, min_player_min=nothing) -> DataFrame

Aggregate player optical tracking and advanced star-talent metrics into a team-season
panel with era-adjusted offensive outcomes (`r_ortg`, Four Factors), primary/secondary
ball-handler concentration (`top1_top_pg`, `top1_top_share`, `top_hhi`), touch duration
(`top1_sec_per_touch`), ball movement (`team_passes_pg`, `team_dist_off_pg`), and
standardized z-scores for mixed-effects modeling.
"""
function build_team_possession_panel(
    player_tracking::AbstractDataFrame,
    player_advanced::AbstractDataFrame,
    team_stats::AbstractDataFrame;
    season_type::AbstractString = "Regular Season",
    min_player_gp::Union{Nothing, Int} = nothing,
    min_player_min::Union{Nothing, Real} = nothing,
)::DataFrame
    eff_gp = isnothing(min_player_gp) ? (season_type == "Playoffs" ? 3 : 20) : min_player_gp
    eff_min = isnothing(min_player_min) ? (season_type == "Playoffs" ? 40.0 : 500.0) : Float64(min_player_min)

    ts = filter(r -> r.season_type == season_type, team_stats)
    nrow(ts) == 0 && return DataFrame()

    p_joined = _join_player_tracking_and_adv(player_tracking, player_advanced, season_type)
    p_joined.top_pg = p_joined.time_of_poss ./ max.(Float64.(p_joined.gp), 1.0)
    p_joined.touches_pg = p_joined.touches ./ max.(Float64.(p_joined.gp), 1.0)
    p_joined.passes_pg = p_joined.passes_made ./ max.(Float64.(p_joined.gp), 1.0)

    # Index player rows by (team_id, season) for fast lookup
    grouped_players = Dict{Tuple{String, Int}, SubDataFrame}()
    for sdf in groupby(p_joined, [:team_id, :season])
        grouped_players[(String(sdf.team_id[1]), Int(sdf.season[1]))] = sdf
    end

    rows = NamedTuple[]
    for tr in eachrow(ts)
        tid = String(tr.team_id)
        yr = Int(tr.season)
        key = (tid, yr)
        haskey(grouped_players, key) || continue

        roster = DataFrame(grouped_players[key]; copycols = true)
        filter!(r -> r.min > 0.0, roster)
        nrow(roster) == 0 && continue

        tgp = max(Float64(tr.gp), 1.0)
        team_min_tot = 5.0 * Float64(tr.min)
        sum_pmin = max(sum(roster.min), 1.0)
        min_scale = team_min_tot / sum_pmin

        # Normalize team-level tracking aggregates against mid-season trade cumulative totals
        team_top_pg = (sum(roster.time_of_poss) * min_scale) / tgp
        team_touches_pg = (sum(roster.touches) * min_scale) / tgp
        team_passes_pg = (sum(roster.passes_made) * min_scale) / tgp
        team_sec_ast_pg = (sum(roster.secondary_ast) * min_scale) / tgp
        team_pot_ast_pg = (sum(roster.potential_ast) * min_scale) / tgp
        team_dist_off_pg = (sum(roster.dist_miles_off) * min_scale) / tgp
        team_avg_speed_off = sum(roster.avg_speed_off .* roster.min) / sum_pmin
        sum_touches = max(sum(roster.touches), 1.0)
        team_sec_per_touch = sum(roster.avg_sec_per_touch .* roster.touches) / sum_touches
        team_drib_per_touch = sum(roster.avg_drib_per_touch .* roster.touches) / sum_touches
        passes_per_top = team_passes_pg / max(team_top_pg, 1e-6)

        # HHI across all players on roster & rotation top-8 per-game HHI
        tot_top = max(sum(roster.time_of_poss), 1e-6)
        shares_all = roster.time_of_poss ./ tot_top
        top_hhi = sum(shares_all .^ 2)
        eff_handlers = 1.0 / max(top_hhi, 1e-6)

        sort!(roster, :min; rev = true)
        rot8 = first(roster, min(8, nrow(roster)))
        rot_top_pg_sum = max(sum(rot8.top_pg), 1e-6)
        shares_rot = rot8.top_pg ./ rot_top_pg_sum
        top_hhi_rot = sum(shares_rot .^ 2)

        # Qualified players for primary/secondary handler identification & talent proxies
        qual = filter(r -> r.gp >= eff_gp && r.min >= eff_min, roster)
        if nrow(qual) < min(2, nrow(roster))
            qual = copy(roster)
        end
        sort!(qual, :top_pg; rev = true)

        p1 = qual[1, :]
        p2 = nrow(qual) >= 2 ? qual[2, :] : p1

        top1_top_pg = Float64(p1.top_pg)
        top2_top_pg = nrow(qual) >= 2 ? Float64(p2.top_pg) : 0.0
        top1_top_share = top1_top_pg / max(team_top_pg, 1e-6)
        top2_top_share = (top1_top_pg + top2_top_pg) / max(team_top_pg, 1e-6)
        handler_balance = top2_top_pg / max(top1_top_pg, 1e-6)

        # Star & core talent proxies (from qualified roster)
        star_pie = maximum(qual.pie)
        pie_sorted = sort(qual.pie; rev = true)
        top2_pie = mean(first(pie_sorted, min(2, length(pie_sorted))))

        qual_usg = sort(qual, :usg_pct; rev = true)
        core_n = min(2, nrow(qual_usg))
        core_w = max.(qual_usg.usg_pct[1:core_n] .* qual_usg.min[1:core_n], 1e-6)
        core_ts_pct = sum(qual_usg.ts_pct[1:core_n] .* core_w) / sum(core_w)
        n_high_usg = count(>=(0.22), qual.usg_pct)

        push!(
            rows,
            (
                team_id = tid,
                team_name = String(tr.team_name),
                team_abbreviation = String(p1.team_abbreviation),
                season = yr,
                season_type = String(tr.season_type),
                gp = Int(tr.gp),
                w = Int(tr.w),
                l = Int(tr.l),
                w_pct = Float64(tr.w_pct),
                w_pct_100 = 100.0 * Float64(tr.w_pct),
                wins_82 = 82.0 * Float64(tr.w_pct),
                off_rating = Float64(tr.off_rating),
                def_rating = Float64(tr.def_rating),
                net_rating = Float64(tr.net_rating),
                efg_pct = Float64(tr.efg_pct),
                ts_pct = Float64(tr.ts_pct),
                tm_tov_pct = Float64(tr.tm_tov_pct),
                fta_rate = Float64(tr.fta_rate),
                oreb_pct = Float64(tr.oreb_pct),
                ast_pct = Float64(tr.ast_pct),
                ast_to = Float64(tr.ast_to),
                ast_ratio = Float64(tr.ast_ratio),
                pace = Float64(tr.pace),
                pie = Float64(tr.pie),
                min_scale = min_scale,
                team_top_pg = team_top_pg,
                team_touches_pg = team_touches_pg,
                team_passes_pg = team_passes_pg,
                team_sec_ast_pg = team_sec_ast_pg,
                team_pot_ast_pg = team_pot_ast_pg,
                team_dist_off_pg = team_dist_off_pg,
                team_avg_speed_off = team_avg_speed_off,
                team_sec_per_touch = team_sec_per_touch,
                team_drib_per_touch = team_drib_per_touch,
                passes_per_top = passes_per_top,
                top_hhi = top_hhi,
                top_hhi_rot = top_hhi_rot,
                eff_handlers = eff_handlers,
                top1_player_id = String(p1.player_id),
                top1_player_name = String(p1.player_name),
                top1_player_name_ascii = ascii_fold(String(p1.player_name)),
                top1_traded = Bool(p1.team_count > 1),
                top1_top_pg = top1_top_pg,
                top1_top_share = top1_top_share,
                top1_sec_per_touch = Float64(p1.avg_sec_per_touch),
                top1_drib_per_touch = Float64(p1.avg_drib_per_touch),
                top1_touches_pg = Float64(p1.touches_pg),
                top1_passes_pg = Float64(p1.passes_pg),
                top1_usg_pct = Float64(p1.usg_pct),
                top1_ts_pct = Float64(p1.ts_pct),
                top1_pie = Float64(p1.pie),
                top2_player_name = String(p2.player_name),
                top2_top_pg = top2_top_pg,
                top2_top_share = top2_top_share,
                handler_balance = handler_balance,
                star_pie = star_pie,
                top2_pie = top2_pie,
                core_ts_pct = core_ts_pct,
                n_high_usg = n_high_usg,
            ),
        )
    end

    df = DataFrame(rows)
    nrow(df) == 0 && return df

    # Era-adjusted relative outcomes (centered within each season & season_type)
    n = nrow(df)
    r_ortg = Vector{Float64}(undef, n)
    r_drtg = Vector{Float64}(undef, n)
    r_efg = Vector{Float64}(undef, n)
    r_ts = Vector{Float64}(undef, n)
    r_tov = Vector{Float64}(undef, n)
    r_fta_rate = Vector{Float64}(undef, n)
    r_oreb = Vector{Float64}(undef, n)
    r_ast_pct = Vector{Float64}(undef, n)

    season_means = Dict{Int, NamedTuple}()
    for sdf in groupby(df, :season)
        yr = Int(sdf.season[1])
        season_means[yr] = (
            ortg = mean(sdf.off_rating),
            drtg = mean(sdf.def_rating),
            efg = mean(sdf.efg_pct),
            ts = mean(sdf.ts_pct),
            tov = mean(sdf.tm_tov_pct),
            fta = mean(sdf.fta_rate),
            oreb = mean(sdf.oreb_pct),
            ast = mean(sdf.ast_pct),
        )
    end

    for i in 1:n
        m = season_means[df.season[i]]
        r_ortg[i] = df.off_rating[i] - m.ortg
        r_drtg[i] = df.def_rating[i] - m.drtg
        r_efg[i] = 100.0 * (df.efg_pct[i] - m.efg)
        r_ts[i] = 100.0 * (df.ts_pct[i] - m.ts)
        r_tov[i] = 100.0 * (df.tm_tov_pct[i] - m.tov)
        r_fta_rate[i] = 100.0 * (df.fta_rate[i] - m.fta)
        r_oreb[i] = 100.0 * (df.oreb_pct[i] - m.oreb)
        r_ast_pct[i] = 100.0 * (df.ast_pct[i] - m.ast)
    end

    df.r_ortg = r_ortg
    df.r_drtg = r_drtg
    df.r_efg = r_efg
    df.r_ts = r_ts
    df.r_tov = r_tov
    df.r_fta_rate = r_fta_rate
    df.r_oreb = r_oreb
    df.r_ast_pct = r_ast_pct

    # Standardized predictors for LMM comparability
    df.z_top1_top_pg = _zscore(df.top1_top_pg)
    df.z_top1_top_pg_sq = df.z_top1_top_pg .^ 2
    df.z_top1_top_share = _zscore(df.top1_top_share)
    df.z_top_hhi = _zscore(df.top_hhi)
    df.z_top_hhi_rot = _zscore(df.top_hhi_rot)
    df.z_top1_sec_per_touch = _zscore(df.top1_sec_per_touch)
    df.z_team_passes_pg = _zscore(df.team_passes_pg)
    df.z_team_dist_off_pg = _zscore(df.team_dist_off_pg)
    df.z_team_avg_speed_off = _zscore(df.team_avg_speed_off)
    df.z_star_pie = _zscore(df.star_pie)
    df.z_top2_pie = _zscore(df.top2_pie)
    df.z_core_ts_pct = _zscore(df.core_ts_pct)

    df.season_id = string.(df.season)
    df.team_key = string.(df.team_id)

    sort!(df, [:season, :team_id])
    return df
end

function _playoff_round_label(po_w::Int)::String
    po_w >= 16 && return "Champion"
    po_w >= 12 && return "Finals"
    po_w >= 8 && return "Conf Finals"
    po_w >= 4 && return "2nd Round"
    return "1st Round"
end

"""
    build_playoff_paired_panel(rs_panel::DataFrame, po_panel::DataFrame) -> DataFrame

Pair Regular Season team profiles with their same-season Playoff outcomes (`[:team_id, :season]`),
computing offensive retention (`po_r_ortg_delta`, `po_ortg_raw_delta`), Four Factors changes,
possession concentration shifts, and playoff round reached.
"""
function build_playoff_paired_panel(rs_panel::DataFrame, po_panel::DataFrame)::DataFrame
    (nrow(rs_panel) == 0 || nrow(po_panel) == 0) && return DataFrame()

    rs_sel = DataFrame(
        team_id = rs_panel.team_id,
        team_name = rs_panel.team_name,
        team_abbreviation = rs_panel.team_abbreviation,
        season = rs_panel.season,
        season_id = rs_panel.season_id,
        team_key = rs_panel.team_key,
        rs_w = rs_panel.w,
        rs_w_pct = rs_panel.w_pct,
        rs_off_rating = rs_panel.off_rating,
        rs_def_rating = rs_panel.def_rating,
        rs_net_rating = rs_panel.net_rating,
        rs_r_ortg = rs_panel.r_ortg,
        rs_efg_pct = rs_panel.efg_pct,
        rs_tm_tov_pct = rs_panel.tm_tov_pct,
        rs_top1_player_name = rs_panel.top1_player_name,
        rs_top1_player_name_ascii = rs_panel.top1_player_name_ascii,
        rs_top1_top_pg = rs_panel.top1_top_pg,
        rs_top1_top_share = rs_panel.top1_top_share,
        rs_top_hhi = rs_panel.top_hhi,
        rs_top1_sec_per_touch = rs_panel.top1_sec_per_touch,
        rs_team_passes_pg = rs_panel.team_passes_pg,
        rs_team_dist_off_pg = rs_panel.team_dist_off_pg,
        rs_team_avg_speed_off = rs_panel.team_avg_speed_off,
        rs_star_pie = rs_panel.star_pie,
        rs_core_ts_pct = rs_panel.core_ts_pct,
    )

    po_sel = DataFrame(
        team_id = po_panel.team_id,
        season = po_panel.season,
        po_gp = po_panel.gp,
        po_w = po_panel.w,
        po_l = po_panel.l,
        po_w_pct = po_panel.w_pct,
        po_off_rating = po_panel.off_rating,
        po_def_rating = po_panel.def_rating,
        po_net_rating = po_panel.net_rating,
        po_r_ortg = po_panel.r_ortg,
        po_efg_pct = po_panel.efg_pct,
        po_tm_tov_pct = po_panel.tm_tov_pct,
        po_top1_player_name = po_panel.top1_player_name,
        po_top1_top_pg = po_panel.top1_top_pg,
        po_top1_top_share = po_panel.top1_top_share,
        po_top_hhi = po_panel.top_hhi,
        po_top1_sec_per_touch = po_panel.top1_sec_per_touch,
        po_team_passes_pg = po_panel.team_passes_pg,
        po_team_dist_off_pg = po_panel.team_dist_off_pg,
    )

    paired = innerjoin(rs_sel, po_sel; on = [:team_id, :season])
    nrow(paired) == 0 && return paired

    paired.po_r_ortg_delta = paired.po_r_ortg .- paired.rs_r_ortg
    paired.po_ortg_raw_delta = paired.po_off_rating .- paired.rs_off_rating
    paired.po_efg_delta = 100.0 .* (paired.po_efg_pct .- paired.rs_efg_pct)
    paired.po_tov_delta = 100.0 .* (paired.po_tm_tov_pct .- paired.rs_tm_tov_pct)
    paired.po_top1_top_delta = paired.po_top1_top_pg .- paired.rs_top1_top_pg
    paired.po_passes_delta = paired.po_team_passes_pg .- paired.rs_team_passes_pg
    paired.po_round = _playoff_round_label.(paired.po_w)
    paired.won_title = paired.po_w .>= 16
    paired.made_conf_finals = paired.po_w .>= 8

    # Re-standardize RS predictors inside the paired playoff sample
    paired.z_rs_top1_top_pg = _zscore(paired.rs_top1_top_pg)
    paired.z_rs_top1_top_pg_sq = paired.z_rs_top1_top_pg .^ 2
    paired.z_rs_top1_top_share = _zscore(paired.rs_top1_top_share)
    paired.z_rs_top_hhi = _zscore(paired.rs_top_hhi)
    paired.z_rs_top1_sec_per_touch = _zscore(paired.rs_top1_sec_per_touch)
    paired.z_rs_team_passes_pg = _zscore(paired.rs_team_passes_pg)
    paired.z_rs_team_dist_off_pg = _zscore(paired.rs_team_dist_off_pg)
    paired.z_rs_r_ortg = _zscore(paired.rs_r_ortg)
    paired.z_rs_star_pie = _zscore(paired.rs_star_pie)
    paired.z_rs_core_ts_pct = _zscore(paired.rs_core_ts_pct)

    sort!(paired, [:season, :po_w]; rev = [false, true])
    return paired
end
