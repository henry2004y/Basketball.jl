# CBA domestic pool metric engineering, Empirical Bayes within-position rankings,
# FIBA game-level metrics, and CBA<->FIBA panel construction.

function _infer_pos_group(cw, bio_pos_grp::AbstractString, bio_pos_raw::AbstractString, fiba_pos::AbstractString, height_cm::Int)::Tuple{String, String}
    if cw !== nothing
        return (cw.grp, cw.pos5)
    end
    for raw in (bio_pos_raw, fiba_pos)
        nr = normalize_position(raw)
        if nr != "UNK"
            return (position_to_group(nr), nr)
        end
    end
    if bio_pos_grp in ("Guard", "Forward", "Center")
        p5 = bio_pos_grp == "Guard" ? "G" : bio_pos_grp == "Forward" ? "F" : "C"
        return (String(bio_pos_grp), p5)
    end
    if height_cm >= 207
        return ("Center", "C")
    elseif height_cm >= 197
        return ("Forward", "F")
    elseif height_cm > 0
        return ("Guard", "G")
    end
    return ("Forward", "F")
end

"""
    compute_cba_metrics(cba_players, cba_teams, cba_bios; min_games=15, min_minutes=300.0) -> DataFrame

Compute team-context covariates (import usage share, win pct, powerhouse indicator), collapse
mid-season transfers to player-season rows, restrict to PRC-eligible domestic players, and
compute Empirical Bayes Per-40 composite efficiency (`pos_z_eff`), `vorp_dom`, `ws_dom`, and
within-`(season, position_group)` rankings.
"""
function compute_cba_metrics(
    cba_players::AbstractDataFrame,
    cba_teams::AbstractDataFrame,
    cba_bios::AbstractDataFrame;
    min_games::Int = 15,
    min_minutes::Real = 300.0,
)::DataFrame
    bio_map = Dict{String, DataFrameRow}()
    for r in eachrow(cba_bios)
        bio_map[r.player_slug] = r
    end

    # 1. Compute team-level import usage & minutes share per (season, canonical_team_slug)
    team_meta = Dict{Tuple{Int, String}, NamedTuple}()
    for r in eachrow(cba_teams)
        tsl = canonical_team_slug(r.team_slug)
        poss = max(Float64(r.fga) + 0.44 * Float64(r.fta) - Float64(r.orb) + Float64(r.tov), 100.0)
        team_meta[(r.season, tsl)] = (
            team_name = String(r.team_name),
            team_games = max(Int(r.games), 1),
            wins = Int(r.wins),
            losses = Int(r.losses),
            win_pct = Float64(r.win_pct),
            playoff_wins = Int(r.playoff_wins),
            team_fga = Float64(r.fga),
            team_fta = Float64(r.fta),
            team_tov = Float64(r.tov),
            team_trb = Float64(r.trb),
            team_orb = Float64(r.orb),
            team_drb = Float64(r.drb),
            team_ast = Float64(r.ast),
            team_fgm = Float64(r.fgm),
            team_pts = Float64(r.points),
            team_poss = poss,
            team_mp = max(Float64(r.games) * 240.0, 1000.0),
        )
    end

    # Season max games (for proportional threshold if a season has fewer games e.g. 38 or 42 vs 52)
    season_max_g = Dict{Int, Int}()
    for ((yr, _), tm) in team_meta
        season_max_g[yr] = max(get(season_max_g, yr, 0), tm.team_games)
    end

    # Accumulate player-team rows for import share and player-season aggregation
    import_acc = Dict{Tuple{Int, String}, Tuple{Float64, Float64, Float64, Float64}}() # (imp_usg_num, tot_usg_num, imp_mp, tot_mp)
    player_stints = Dict{Tuple{Int, String}, Vector{DataFrameRow}}()

    for r in eachrow(cba_players)
        yr = Int(r.season)
        tsl = canonical_team_slug(r.team_slug)
        bio = get(bio_map, r.player_slug, nothing)
        bc = bio === nothing ? "" : bio.birth_country
        us_links = bio === nothing ? false : bio.has_us_pro_links
        is_prc = is_prc_domestic_player(r.player_slug, r.player_name, bc, us_links)
        is_foreign_import = !is_prc && !(lowercase(r.player_slug) in NON_PRC_PLAYER_SLUGS) && uppercase(bc) != "TPE" && uppercase(bc) != "HKG" && uppercase(bc) != "MAC"

        usg_num = Float64(r.fga) + 0.44 * Float64(r.fta) + Float64(r.tov)
        mp = Float64(r.minutes)
        prev = get(import_acc, (yr, tsl), (0.0, 0.0, 0.0, 0.0))
        import_acc[(yr, tsl)] = (
            prev[1] + (is_foreign_import ? usg_num : 0.0),
            prev[2] + usg_num,
            prev[3] + (is_foreign_import ? mp : 0.0),
            prev[4] + mp,
        )

        if is_prc
            key = (yr, String(r.player_slug))
            vec = get!(player_stints, key, DataFrameRow[])
            push!(vec, r)
        end
    end

    # 2. Collapse mid-season transfers and build domestic player-season table
    rows = NamedTuple[]
    for ((yr, pslug), stints) in player_stints
        # Primary team = stint with highest minutes
        sort!(stints; by = x -> Float64(x.minutes), rev = true)
        primary = stints[1]
        tsl = canonical_team_slug(primary.team_slug)
        tname = String(primary.team_name)

        g = sum(Int(x.games) for x in stints)
        mp = sum(Float64(x.minutes) for x in stints)
        fgm = sum(Int(x.fgm) for x in stints)
        fga = sum(Int(x.fga) for x in stints)
        fg3m = sum(Int(x.fg3m) for x in stints)
        fg3a = sum(Int(x.fg3a) for x in stints)
        fg2m = sum(Int(x.fg2m) for x in stints)
        fg2a = sum(Int(x.fg2a) for x in stints)
        ftm = sum(Int(x.ftm) for x in stints)
        fta = sum(Int(x.fta) for x in stints)
        orb = sum(Int(x.orb) for x in stints)
        drb = sum(Int(x.drb) for x in stints)
        trb = sum(Int(x.trb) for x in stints)
        ast = sum(Int(x.ast) for x in stints)
        stl = sum(Int(x.stl) for x in stints)
        blk = sum(Int(x.blk) for x in stints)
        tov = sum(Int(x.tov) for x in stints)
        pf = sum(Int(x.pf) for x in stints)
        pts = sum(Int(x.points) for x in stints)

        bio = get(bio_map, pslug, nothing)
        cw = lookup_crosswalk(; player_slug = pslug, player_name = primary.player_name)
        b_pos_grp = bio === nothing ? "Unknown" : bio.position_group
        b_pos_raw = bio === nothing ? "UNK" : bio.position_raw
        ht = bio === nothing ? 0 : Int(bio.height_cm)
        byear = bio === nothing ? 0 : Int(bio.birth_year)
        age = byear > 1970 ? Float64(yr - byear) : missing

        pos_grp, pos_5 = _infer_pos_group(cw, b_pos_grp, b_pos_raw, "UNK", ht)
        canon_id = cw !== nothing ? cw.id : pslug
        name_en = cw !== nothing ? cw.en : String(primary.player_name)
        bio_cn = (bio !== nothing && hasproperty(bio, :cn_name)) ? strip(String(bio.cn_name)) : ""
        name_zh = cw !== nothing ? cw.zh : (!isempty(bio_cn) ? bio_cn : String(primary.player_name))
        pinyin_key = normalize_pinyin_key(name_en)

        tm = get(team_meta, (yr, tsl), (
            team_name = tname,
            team_games = 46,
            wins = 23,
            losses = 23,
            win_pct = 0.5,
            playoff_wins = 0,
            team_fga = 3800.0,
            team_fta = 1000.0,
            team_tov = 650.0,
            team_trb = 2000.0,
            team_orb = 600.0,
            team_drb = 1400.0,
            team_ast = 1000.0,
            team_fgm = 1700.0,
            team_pts = 4500.0,
            team_poss = 4300.0,
            team_mp = 11040.0,
        ))

        imp_u_num, tot_u_num, imp_mp, tot_mp = get(import_acc, (yr, tsl), (0.0, 1.0, 0.0, 1.0))
        import_usg_share = tot_u_num > 0 ? imp_u_num / tot_u_num : 0.0
        import_min_share = tot_mp > 0 ? imp_mp / tot_mp : 0.0

        max_g = get(season_max_g, yr, 46)
        scale = clamp(max_g / 46.0, 0.65, 1.0)
        eff_min_g = max(10, round(Int, min_games * scale))
        eff_min_mp = Float64(min_minutes) * scale
        qual = (g >= eff_min_g) && (mp >= eff_min_mp)

        safe_g = max(g, 1)
        safe_mp = max(mp, 1.0)
        tsa = Float64(fga) + 0.44 * Float64(fta)
        ts_pct = tsa > 0 ? Float64(pts) / (2.0 * tsa) : 0.0
        efg_pct = fga > 0 ? (Float64(fgm) + 0.5 * Float64(fg3m)) / Float64(fga) : 0.0
        fg3_pct = fg3a > 0 ? Float64(fg3m) / Float64(fg3a) : 0.0
        fg2_pct = fg2a > 0 ? Float64(fg2m) / Float64(fg2a) : 0.0
        ft_pct = fta > 0 ? Float64(ftm) / Float64(fta) : 0.0

        pts_per40 = 40.0 * pts / safe_mp
        trb_per40 = 40.0 * trb / safe_mp
        orb_per40 = 40.0 * orb / safe_mp
        drb_per40 = 40.0 * drb / safe_mp
        ast_per40 = 40.0 * ast / safe_mp
        stl_per40 = 40.0 * stl / safe_mp
        blk_per40 = 40.0 * blk / safe_mp
        tov_per40 = 40.0 * tov / safe_mp
        pf_per40 = 40.0 * pf / safe_mp
        fg3a_per40 = 40.0 * fg3a / safe_mp
        stocks_per40 = stl_per40 + blk_per40

        fiba_eff_tot = Float64(pts + trb + ast + stl + blk - (fga - fgm) - (fta - ftm) - tov)
        fiba_eff_pg = fiba_eff_tot / safe_g
        eff_per40 = 40.0 * fiba_eff_tot / safe_mp

        # Standard basketball usage & rate percentages
        tm_usg_denom = max(tm.team_fga + 0.44 * tm.team_fta + tm.team_tov, 1.0)
        usg_pct = clamp(100.0 * ((Float64(fga) + 0.44 * Float64(fta) + Float64(tov)) * (tm.team_mp / 5.0)) / (safe_mp * tm_usg_denom), 0.0, 50.0)
        ast_pct = clamp(100.0 * Float64(ast) / max(((safe_mp / (tm.team_mp / 5.0)) * tm.team_fgm) - Float64(fgm), 1.0), 0.0, 60.0)
        trb_pct = clamp(100.0 * Float64(trb) * (tm.team_mp / 5.0) / (safe_mp * max(2.0 * tm.team_trb, 1.0)), 0.0, 35.0)
        tov_pct = (tsa + Float64(tov)) > 0 ? 100.0 * Float64(tov) / (tsa + Float64(tov)) : 0.0
        ast_to_tov = Float64(ast) / max(Float64(tov), 1.0)

        # Raw Per-40 composite (efficiency + creation + rebounding + defense - turnovers)
        # Centered around typical TS% ~0.55 so scoring volume interacts with true efficiency
        raw_per40_impact = (pts_per40 * (ts_pct - 0.46) / 0.12) + 1.35 * ast_per40 + 0.85 * trb_per40 + 1.5 * stl_per40 + 1.35 * blk_per40 - 1.35 * tov_per40 - 0.35 * pf_per40

        push!(
            rows,
            (
                season = yr,
                canonical_id = canon_id,
                player_slug = pslug,
                player_name = name_en,
                player_name_zh = name_zh,
                pinyin_key = pinyin_key,
                position_5 = pos_5,
                position_group = pos_grp,
                height_cm = ht,
                age = age,
                team_slug = tsl,
                team_name = tm.team_name,
                team_win_pct = tm.win_pct,
                team_playoff_wins = tm.playoff_wins,
                is_powerhouse = is_powerhouse_club(tsl, tm.team_name),
                team_import_usg_share = import_usg_share,
                team_import_min_share = import_min_share,
                games = g,
                minutes = mp,
                mpg = mp / safe_g,
                ppg = Float64(pts) / safe_g,
                rpg = Float64(trb) / safe_g,
                apg = Float64(ast) / safe_g,
                spg = Float64(stl) / safe_g,
                bpg = Float64(blk) / safe_g,
                tov_pg = Float64(tov) / safe_g,
                fiba_eff_pg = fiba_eff_pg,
                fgm = fgm,
                fga = fga,
                fg3m = fg3m,
                fg3a = fg3a,
                ftm = ftm,
                fta = fta,
                trb = trb,
                ast = ast,
                stl = stl,
                blk = blk,
                tov = tov,
                points = pts,
                ts_pct = ts_pct,
                efg_pct = efg_pct,
                fg3_pct = fg3_pct,
                fg2_pct = fg2_pct,
                ft_pct = ft_pct,
                usg_pct = usg_pct,
                ast_pct = ast_pct,
                trb_pct = trb_pct,
                tov_pct = tov_pct,
                ast_to_tov = ast_to_tov,
                pts_per40 = pts_per40,
                trb_per40 = trb_per40,
                orb_per40 = orb_per40,
                drb_per40 = drb_per40,
                ast_per40 = ast_per40,
                stl_per40 = stl_per40,
                blk_per40 = blk_per40,
                tov_per40 = tov_per40,
                pf_per40 = pf_per40,
                fg3a_per40 = fg3a_per40,
                stocks_per40 = stocks_per40,
                eff_per40 = eff_per40,
                raw_per40_impact = raw_per40_impact,
                is_qualified = qual,
            ),
        )
    end

    df = DataFrame(rows)
    nrow(df) == 0 && return df

    # 3. Empirical Bayes shrinkage + within-(season, position_group) standardization & VORP_dom / WS_dom
    n = nrow(df)
    df.eb_per40_impact = zeros(Float64, n)
    df.pos_z_eff = zeros(Float64, n)
    df.vorp_dom = zeros(Float64, n)
    df.ws_dom = zeros(Float64, n)
    df.rank_vorp = fill(999, n)
    df.rank_eff = fill(999, n)
    df.rank_ppg = fill(999, n)
    df.rank_fiba_eff = fill(999, n)

    m0 = 300.0
    for grp_df in groupby(df, [:season, :position_group])
        idx_all = parentindices(grp_df)[1]
        q_mask = grp_df.is_qualified
        if sum(q_mask) < 3
            continue
        end
        q_imp = grp_df.raw_per40_impact[q_mask]
        mu_grp = mean(q_imp)
        sd_grp = max(std(q_imp), 1.0)
        repl_lvl = quantile(q_imp, 0.25)

        # Compute EB shrunk impact for everyone in group
        for (local_i, global_i) in enumerate(idx_all)
            mp_i = df.minutes[global_i]
            w = mp_i / (mp_i + m0)
            eb_imp = w * df.raw_per40_impact[global_i] + (1.0 - w) * mu_grp
            df.eb_per40_impact[global_i] = eb_imp
            df.pos_z_eff[global_i] = (eb_imp - mu_grp) / sd_grp
            df.vorp_dom[global_i] = mp_i * (eb_imp - repl_lvl) / 40.0
            # Box-score win-shares proxy: minutes-weighted positive impact above deep bench floor
            floor_lvl = quantile(q_imp, 0.10)
            df.ws_dom[global_i] = max(0.0, mp_i * (eb_imp - floor_lvl) / 40.0) / 180.0
        end

        # Assign within-(season, position_group) dense ranks strictly among qualified domestic players
        q_global = idx_all[q_mask]
        for (col_val, col_rank) in (
            (:vorp_dom, :rank_vorp),
            (:pos_z_eff, :rank_eff),
            (:ppg, :rank_ppg),
            (:fiba_eff_pg, :rank_fiba_eff),
        )
            ord = sortperm(df[q_global, col_val]; rev = true)
            for (r_idx, gi) in enumerate(q_global[ord])
                df[gi, col_rank] = r_idx
            end
        end
    end

    return df
end

"""
    compute_fiba_metrics(fiba_boxscores, fiba_games, fiba_rosters) -> DataFrame

Enrich FIBA game-level boxscores with canonical player crosswalk IDs, position groups,
opponent strength tiers, FIBA rank gap (`opp_rank - 29`), coach attribution, preceding CBA
reference season, and per-40 rate metrics.
"""
function compute_fiba_metrics(
    fiba_boxscores::AbstractDataFrame,
    fiba_games::AbstractDataFrame,
    fiba_rosters::AbstractDataFrame,
)::DataFrame
    game_map = Dict{Int, DataFrameRow}()
    for r in eachrow(fiba_games)
        game_map[Int(r.game_id)] = r
    end

    roster_pos_map = Dict{Tuple{String, Int}, String}()
    for r in eachrow(fiba_rosters)
        roster_pos_map[(String(r.competition_slug), Int(r.person_id))] = String(r.position_raw)
    end

    rows = NamedTuple[]
    for r in eachrow(fiba_boxscores)
        gid = Int(r.game_id)
        g = get(game_map, gid, nothing)
        g === nothing && continue

        pid = Int(r.person_id)
        cw = lookup_crosswalk(; person_id = pid, player_name = r.player_name)
        rpos = get(roster_pos_map, (String(r.competition_slug), pid), String(r.position_raw))
        pos_grp, pos_5 = _infer_pos_group(cw, "Unknown", rpos, String(r.position_raw), 0)

        canon_id = cw !== nothing ? cw.id : "fiba-$(pid)"
        name_en = cw !== nothing ? cw.en : String(r.player_name)
        name_zh = cw !== nothing ? cw.zh : String(r.player_name)
        pathway = cw !== nothing ? cw.path : "CBA"

        opp = opponent_info(r.opponent_code)
        cba_season = map_game_to_cba_season(r.competition_slug, r.game_date)
        coach_en, coach_zh = competition_coach(r.competition_slug, r.game_date)
        cmeta = get(COMPETITION_META, String(r.competition_slug), nothing)
        ev_class = cmeta === nothing ? (r.competition_tier == "Qualifier" ? "Qualifier" : "Major") : cmeta.event_class
        comp_order = cmeta === nothing ? 99 : cmeta.order

        mins = Float64(r.minutes)
        safe_mp = max(mins, 1.0)
        tsa = Float64(r.fga) + 0.44 * Float64(r.fta)
        ts_pct = tsa > 0 ? Float64(r.pts) / (2.0 * tsa) : missing
        efg_pct = r.fga > 0 ? (Float64(r.fgm) + 0.5 * Float64(r.fg3m)) / Float64(r.fga) : missing

        tm_usg_denom = max(Float64(g.china_fga) + 0.44 * Float64(g.china_fta) + Float64(g.china_tov), 1.0)
        usg_pct_fiba = mins > 0.5 ? clamp(100.0 * ((Float64(r.fga) + 0.44 * Float64(r.fta) + Float64(r.tov)) * 40.0) / (mins * tm_usg_denom), 0.0, 55.0) : 0.0

        push!(
            rows,
            (
                game_id = gid,
                competition_slug = String(r.competition_slug),
                competition_name = String(r.competition_name),
                competition_tier = String(r.competition_tier),
                event_class = ev_class,
                comp_order = comp_order,
                cba_season = cba_season,
                coach_en = coach_en,
                coach_zh = coach_zh,
                game_date = String(r.game_date),
                opponent_code = String(r.opponent_code),
                opponent_name_en = opp.name_en,
                opponent_name_zh = opp.name_zh,
                opponent_tier = opp.tier,
                opponent_fiba_rank = opp.fiba_rank,
                fiba_rank_gap = Float64(opp.fiba_rank - CHN_FIBA_RANK_REF),
                china_score = Int(g.china_score),
                opponent_score = Int(g.opponent_score),
                china_win = Bool(g.china_win),
                margin = Int(g.margin),
                person_id = pid,
                canonical_id = canon_id,
                player_name = name_en,
                player_name_zh = name_zh,
                pinyin_key = normalize_pinyin_key(name_en),
                pathway = pathway,
                position_5 = pos_5,
                position_group = pos_grp,
                starter = Bool(r.starter),
                has_played = Bool(r.has_played),
                minutes = mins,
                pts = Int(r.pts),
                fgm = Int(r.fgm),
                fga = Int(r.fga),
                fg3m = Int(r.fg3m),
                fg3a = Int(r.fg3a),
                ftm = Int(r.ftm),
                fta = Int(r.fta),
                orb = Int(r.orb),
                drb = Int(r.drb),
                trb = Int(r.trb),
                ast = Int(r.ast),
                stl = Int(r.stl),
                blk = Int(r.blk),
                tov = Int(r.tov),
                pf = Int(r.pf),
                fd = Int(r.fd),
                eff = Int(r.eff),
                plus_minus = Int(r.plus_minus),
                ts_pct = ts_pct,
                efg_pct = efg_pct,
                usg_pct_fiba = usg_pct_fiba,
                pts_per40 = mins > 0 ? 40.0 * r.pts / safe_mp : 0.0,
                trb_per40 = mins > 0 ? 40.0 * r.trb / safe_mp : 0.0,
                ast_per40 = mins > 0 ? 40.0 * r.ast / safe_mp : 0.0,
                tov_per40 = mins > 0 ? 40.0 * r.tov / safe_mp : 0.0,
                stocks_per40 = mins > 0 ? 40.0 * (r.stl + r.blk) / safe_mp : 0.0,
                eff_per40 = mins > 0 ? 40.0 * r.eff / safe_mp : 0.0,
                pm_per40 = mins > 0 ? 40.0 * r.plus_minus / safe_mp : 0.0,
            ),
        )
    end
    return DataFrame(rows)
end

"""
    build_selection_panel(cba_df, fiba_games_df, fiba_rosters) -> DataFrame

Construct the CBA domestic player × FIBA competition selection panel linking each qualified
domestic CBA player in the competition's reference season to whether they were selected onto
China's FIBA roster (by `canonical_id` or `pinyin_key`), prior national-team cap count, and
unavailability/injury annotations.
"""
function build_selection_panel(
    cba_df::AbstractDataFrame,
    fiba_games_df::AbstractDataFrame,
    fiba_rosters::AbstractDataFrame,
)::DataFrame
    # Map each competition -> reference CBA season & selected player sets (by canonical_id and pinyin_key)
    comp_list = sort(
        unique(fiba_games_df[!, [:competition_slug, :competition_name, :competition_tier, :event_class, :comp_order]]),
        :comp_order,
    )

    # Selected sets from BOTH final boxscores (played/dressed) and fiba_rosters (is_on_final_roster || games_played > 0)
    selected_by_comp = Dict{String, Set{String}}()
    selected_pinyin_by_comp = Dict{String, Set{String}}()
    fiba_mins_by_comp_player = Dict{Tuple{String, String}, Float64}()

    for row in eachrow(fiba_games_df)
        cs = String(row.competition_slug)
        cid = String(row.canonical_id)
        pk = String(row.pinyin_key)
        push!(get!(selected_by_comp, cs, Set{String}()), cid)
        push!(get!(selected_pinyin_by_comp, cs, Set{String}()), pk)
        fiba_mins_by_comp_player[(cs, cid)] = get(fiba_mins_by_comp_player, (cs, cid), 0.0) + Float64(row.minutes)
    end
    for row in eachrow(fiba_rosters)
        (Bool(row.is_on_final_roster) || Int(row.games_played) > 0) || continue
        cs = String(row.competition_slug)
        pid = Int(row.person_id)
        cw = lookup_crosswalk(; person_id = pid, player_name = row.player_name)
        cid = cw !== nothing ? cw.id : "fiba-$(pid)"
        pk = normalize_pinyin_key(cw !== nothing ? cw.en : row.player_name)
        push!(get!(selected_by_comp, cs, Set{String}()), cid)
        push!(get!(selected_pinyin_by_comp, cs, Set{String}()), pk)
    end

    # Track cumulative prior national-team competition appearances up to each competition order
    prior_caps_map = Dict{String, Int}()
    rows = NamedTuple[]

    for crow in eachrow(comp_list)
        cslug = String(crow.competition_slug)
        cmeta = get(COMPETITION_META, cslug, nothing)
        ref_season = cmeta === nothing ? 2023 : cmeta.cba_season
        coach_en = cmeta === nothing ? "Unknown" : cmeta.coach_en
        coach_zh = cmeta === nothing ? "未知" : cmeta.coach_zh

        sel_cids = get(selected_by_comp, cslug, Set{String}())
        sel_pks = get(selected_pinyin_by_comp, cslug, Set{String}())

        sub_cba = cba_df[(cba_df.season .== ref_season) .& (cba_df.is_qualified .== true), :]

        # Pre-compute within-season z-scores for VORP, PPG, MPG
        vorp_vals = Float64.(sub_cba.vorp_dom)
        ppg_vals = Float64.(sub_cba.ppg)
        mu_v, sd_v = length(vorp_vals) > 1 ? (mean(vorp_vals), max(std(vorp_vals), 1e-6)) : (0.0, 1.0)
        mu_p, sd_p = length(ppg_vals) > 1 ? (mean(ppg_vals), max(std(ppg_vals), 1e-6)) : (0.0, 1.0)

        newly_selected_cids = String[]
        for r in eachrow(sub_cba)
            cid = String(r.canonical_id)
            pk = String(r.pinyin_key)
            is_sel = (cid in sel_cids) || (pk in sel_pks)
            unavail = check_unavailability_note(cid, cslug)
            prior_caps = get(prior_caps_map, cid, 0)
            age_val = ismissing(r.age) ? 25.0 : Float64(r.age)

            push!(
                rows,
                (
                    competition_slug = cslug,
                    competition_name = String(crow.competition_name),
                    competition_tier = String(crow.competition_tier),
                    event_class = String(crow.event_class),
                    comp_order = Int(crow.comp_order),
                    coach_en = coach_en,
                    coach_zh = coach_zh,
                    cba_season = ref_season,
                    canonical_id = cid,
                    player_slug = String(r.player_slug),
                    player_name = String(r.player_name),
                    player_name_zh = String(r.player_name_zh),
                    position_5 = String(r.position_5),
                    position_group = String(r.position_group),
                    age = age_val,
                    age_c = age_val - 25.0,
                    age_c_sq = (age_val - 25.0)^2,
                    team_slug = String(r.team_slug),
                    team_name = String(r.team_name),
                    team_win_pct = Float64(r.team_win_pct),
                    is_powerhouse = Bool(r.is_powerhouse) ? 1.0 : 0.0,
                    team_import_usg_share = Float64(r.team_import_usg_share),
                    games = Int(r.games),
                    minutes = Float64(r.minutes),
                    mpg = Float64(r.mpg),
                    ppg = Float64(r.ppg),
                    rpg = Float64(r.rpg),
                    apg = Float64(r.apg),
                    ts_pct = Float64(r.ts_pct),
                    fg3_pct = Float64(r.fg3_pct),
                    usg_pct = Float64(r.usg_pct),
                    fiba_eff_pg = Float64(r.fiba_eff_pg),
                    eff_per40 = Float64(r.eff_per40),
                    pos_z_eff = Float64(r.pos_z_eff),
                    vorp_dom = Float64(r.vorp_dom),
                    ws_dom = Float64(r.ws_dom),
                    z_vorp = (Float64(r.vorp_dom) - mu_v) / sd_v,
                    z_eff = Float64(r.pos_z_eff),
                    z_ppg = (Float64(r.ppg) - mu_p) / sd_p,
                    rank_vorp = Int(r.rank_vorp),
                    rank_eff = Int(r.rank_eff),
                    rank_ppg = Int(r.rank_ppg),
                    rank_fiba_eff = Int(r.rank_fiba_eff),
                    prior_nt_caps = prior_caps,
                    has_prior_nt = prior_caps > 0 ? 1.0 : 0.0,
                    selected = is_sel ? 1 : 0,
                    fiba_minutes = get(fiba_mins_by_comp_player, (cslug, cid), 0.0),
                    unavailability_note = unavail,
                    is_available = isempty(unavail),
                ),
            )
            is_sel && push!(newly_selected_cids, cid)
        end

        # Also increment prior caps for any selected FIBA player (even if injured/overseas earlier)
        for cid in sel_cids
            prior_caps_map[cid] = get(prior_caps_map, cid, 0) + 1
        end
    end

    return DataFrame(rows)
end

"""
    build_translation_panel(cba_df, fiba_games_df) -> DataFrame

Join China FIBA game-level player performances (`has_played == true && minutes >= 3.0`)
to each player's preceding/concurrent CBA season statistics (for `"CBA"` pathway players).
"""
function build_translation_panel(
    cba_df::AbstractDataFrame,
    fiba_games_df::AbstractDataFrame,
)::DataFrame
    cba_by_cid = Dict{Tuple{Int, String}, DataFrameRow}()
    cba_by_pk = Dict{Tuple{Int, String}, DataFrameRow}()
    for r in eachrow(cba_df)
        yr = Int(r.season)
        cba_by_cid[(yr, String(r.canonical_id))] = r
        cba_by_pk[(yr, String(r.pinyin_key))] = r
    end

    rows = NamedTuple[]
    for fr in eachrow(fiba_games_df)
        (Bool(fr.has_played) && Float64(fr.minutes) >= 3.0) || continue
        yr = Int(fr.cba_season)
        cid = String(fr.canonical_id)
        pk = String(fr.pinyin_key)

        cr = get(cba_by_cid, (yr, cid), get(cba_by_pk, (yr, pk), nothing))
        # Prefer a representative CBA season (>= 120 minutes) so injured 1-5 game seasons don't distort baseline
        if cr === nothing || Float64(cr.minutes) < 120.0
            best_alt = nothing
            for alt_yr in (yr - 1, yr + 1, yr - 2)
                cand = get(cba_by_cid, (alt_yr, cid), get(cba_by_pk, (alt_yr, pk), nothing))
                if cand !== nothing && Float64(cand.minutes) >= 120.0
                    best_alt = cand
                    break
                end
            end
            best_alt !== nothing && (cr = best_alt)
        end

        has_cba = (cr !== nothing) && (String(fr.pathway) == "CBA") && (Float64(cr.minutes) >= 40.0)
        has_cba || continue

        fiba_ts = ismissing(fr.ts_pct) ? missing : Float64(fr.ts_pct)
        fiba_fg3 = fr.fg3a > 0 ? Float64(fr.fg3m) / Float64(fr.fg3a) : missing
        fiba_ft = fr.fta > 0 ? Float64(fr.ftm) / Float64(fr.fta) : missing

        push!(
            rows,
            (
                game_id = Int(fr.game_id),
                competition_slug = String(fr.competition_slug),
                competition_name = String(fr.competition_name),
                competition_tier = String(fr.competition_tier),
                event_class = String(fr.event_class),
                comp_order = Int(fr.comp_order),
                cba_season = yr,
                game_date = String(fr.game_date),
                opponent_code = String(fr.opponent_code),
                opponent_name_en = String(fr.opponent_name_en),
                opponent_name_zh = String(fr.opponent_name_zh),
                opponent_tier = String(fr.opponent_tier),
                fiba_rank_gap = Float64(fr.fiba_rank_gap),
                canonical_id = cid,
                player_name = String(fr.player_name),
                player_name_zh = String(fr.player_name_zh),
                position_group = String(fr.position_group),
                position_5 = String(fr.position_5),
                fiba_minutes = Float64(fr.minutes),
                fiba_pts_per40 = Float64(fr.pts_per40),
                fiba_trb_per40 = Float64(fr.trb_per40),
                fiba_ast_per40 = Float64(fr.ast_per40),
                fiba_tov_per40 = Float64(fr.tov_per40),
                fiba_stocks_per40 = Float64(fr.stocks_per40),
                fiba_eff_per40 = Float64(fr.eff_per40),
                fiba_pm_per40 = Float64(fr.pm_per40),
                fiba_usg_pct = Float64(fr.usg_pct_fiba),
                fiba_ts_pct = fiba_ts,
                fiba_fg3_pct = fiba_fg3,
                fiba_ft_pct = fiba_ft,
                cba_minutes = Float64(cr.minutes),
                cba_ppg = Float64(cr.ppg),
                cba_pts_per40 = Float64(cr.pts_per40),
                cba_trb_per40 = Float64(cr.trb_per40),
                cba_ast_per40 = Float64(cr.ast_per40),
                cba_tov_per40 = Float64(cr.tov_per40),
                cba_stocks_per40 = Float64(cr.stocks_per40),
                cba_eff_per40 = Float64(cr.eff_per40),
                cba_pos_z_eff = Float64(cr.pos_z_eff),
                cba_vorp_dom = Float64(cr.vorp_dom),
                cba_ts_pct = Float64(cr.ts_pct),
                cba_fg3_pct = Float64(cr.fg3_pct),
                cba_ft_pct = Float64(cr.ft_pct),
                cba_usg_pct = Float64(cr.usg_pct),
                cba_rank_vorp = Int(cr.rank_vorp),
                cba_rank_eff = Int(cr.rank_eff),
                cba_team_import_usg = Float64(cr.team_import_usg_share),
            ),
        )
    end
    return DataFrame(rows)
end
