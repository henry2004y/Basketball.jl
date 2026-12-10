# Topic-agnostic CBA (Basketball-Reference) and FIBA China (fiba.basketball) ingestion,
# validation, Parquet I/O, and synthetic simulation for offline tests.

const BREF_CBA_HEADERS = [
    "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept" => "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language" => "en-US,en;q=0.9",
]

const FIBA_WEB_HEADERS = [
    "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept" => "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language" => "en-US,en;q=0.9",
]

"""
    DEFAULT_FIBA_CHINA_COMPETITIONS

Metadata tuples `(slug, competition_name, competition_tier, year)` for official FIBA
senior men's competitions involving China (2019–2026).
"""
const DEFAULT_FIBA_CHINA_COMPETITIONS = [
    (slug = "fiba-basketball-world-cup-9472", name = "2019 FIBA World Cup", tier = "World", year = 2019),
    (slug = "fiba-asia-cup-2021-qualifiers-208126", name = "2021 FIBA Asia Cup Qualifiers", tier = "Qualifier", year = 2021),
    (slug = "fiba-olympic-qualifying-tournament-victoria-canada-208180", name = "2021 FIBA Olympic Qualifying Tournament", tier = "World", year = 2021),
    (slug = "fiba-basketball-world-cup-2023-asian-qualifiers-208423", name = "2023 FIBA World Cup Asian Qualifiers", tier = "Qualifier", year = 2022),
    (slug = "fiba-asia-cup-9554", name = "2022 FIBA Asia Cup", tier = "Asia", year = 2022),
    (slug = "fiba-basketball-world-cup-208182", name = "2023 FIBA World Cup", tier = "World", year = 2023),
    (slug = "fiba-asiacup-2025-qualifiers", name = "2025 FIBA Asia Cup Qualifiers", tier = "Qualifier", year = 2024),
    (slug = "fiba-asiacup-2025", name = "2025 FIBA Asia Cup", tier = "Asia", year = 2025),
    (slug = "fiba-basketball-world-cup-2027-asian-qualifiers", name = "2027 FIBA World Cup Asian Qualifiers", tier = "Qualifier", year = 2026),
]

const REQUIRED_CBA_PLAYER_COLS = (
    :season,
    :player_slug,
    :player_name,
    :team_name,
    :team_slug,
    :games,
    :minutes,
    :fgm,
    :fga,
    :fg3m,
    :fg3a,
    :fg2m,
    :fg2a,
    :ftm,
    :fta,
    :orb,
    :drb,
    :trb,
    :ast,
    :stl,
    :blk,
    :tov,
    :pf,
    :points,
)

const REQUIRED_CBA_TEAM_COLS = (
    :season,
    :team_name,
    :team_slug,
    :games,
    :wins,
    :losses,
    :win_pct,
    :playoff_wins,
    :playoff_losses,
    :fgm,
    :fga,
    :fg3m,
    :fg3a,
    :ftm,
    :fta,
    :orb,
    :drb,
    :trb,
    :ast,
    :stl,
    :blk,
    :tov,
    :pf,
    :points,
)

const REQUIRED_CBA_BIO_COLS = (
    :player_slug,
    :player_name,
    :cn_name,
    :position_raw,
    :position_group,
    :height_cm,
    :weight_kg,
    :birth_year,
    :birth_country,
    :has_us_pro_links,
)

const REQUIRED_FIBA_GAME_COLS = (
    :game_id,
    :competition_slug,
    :competition_name,
    :competition_tier,
    :game_date,
    :opponent_code,
    :opponent_name,
    :china_score,
    :opponent_score,
    :china_win,
    :margin,
    :china_fga,
    :china_fta,
    :china_orb,
    :china_tov,
    :opp_fga,
    :opp_fta,
    :opp_orb,
    :opp_tov,
    :is_completed,
)

const REQUIRED_FIBA_BOX_COLS = (
    :game_id,
    :competition_slug,
    :competition_name,
    :competition_tier,
    :game_date,
    :opponent_code,
    :person_id,
    :player_name,
    :position_raw,
    :starter,
    :has_played,
    :minutes,
    :pts,
    :fgm,
    :fga,
    :fg2m,
    :fg2a,
    :fg3m,
    :fg3a,
    :ftm,
    :fta,
    :orb,
    :drb,
    :trb,
    :ast,
    :stl,
    :blk,
    :tov,
    :pf,
    :fd,
    :eff,
    :plus_minus,
)

const REQUIRED_FIBA_ROSTER_COLS = (
    :competition_slug,
    :competition_name,
    :competition_tier,
    :person_id,
    :player_name,
    :position_raw,
    :date_of_birth,
    :height_cm,
    :club_name,
    :nationality,
    :games_played,
    :is_on_final_roster,
)

function _download_text(
    url::AbstractString;
    headers = BREF_CBA_HEADERS,
    timeout::Real = 25.0,
    retries::Int = 4,
    base_wait::Real = 1.5,
)::String
    last_err = nothing
    for attempt in 1:retries
        try
            io = IOBuffer()
            resp = Downloads.request(url; output = io, headers = headers, timeout = Float64(timeout))
            if resp.status == 429 || resp.status >= 500
                error("HTTP $(resp.status) for $url")
            elseif resp.status != 200
                error("Unexpected HTTP $(resp.status) for $url")
            end
            return String(take!(io))
        catch e
            last_err = e
            if attempt < retries
                wait_s = Float64(base_wait) * (2.0^(attempt - 1))
                @warn "Download attempt $attempt/$retries failed for $url; retrying in $(wait_s)s..." exception = e
                sleep(wait_s)
            end
        end
    end
    throw(last_err)
end

function _strip_html(s::AbstractString)::String
    txt = replace(s, r"<[^>]+>" => " ")
    txt = replace(txt, "&nbsp;" => " ", "&amp;" => "&", "&#39;" => "'", "&quot;" => "\"", "&lt;" => "<", "&gt;" => ">")
    return strip(replace(txt, r"\s+" => " "))
end

function _parse_int_cell(s::AbstractString)::Int
    t = strip(s)
    isempty(t) && return 0
    v = tryparse(Int, replace(t, "," => ""))
    if v !== nothing
        return v
    end
    fv = tryparse(Float64, replace(t, "," => ""))
    return fv === nothing ? 0 : round(Int, fv)
end

function _parse_float_cell(s::AbstractString)::Float64
    t = strip(s)
    isempty(t) && return 0.0
    v = tryparse(Float64, replace(t, "," => ""))
    return v === nothing ? 0.0 : v
end

function _extract_href_slug(cell_html::AbstractString, prefix::AbstractString)::String
    m = match(Regex("href=['\"]" * prefix * "([^'\"]+?)['\"]"), cell_html)
    m === nothing && return ""
    slug = String(m.captures[1])
    slug = replace(slug, r"\.html$" => "")
    return strip(slug, '/')
end

function _clean_team_label(s::AbstractString)::String
    t = _strip_html(s)
    t = replace(t, r"\s*\*+$" => "")
    return strip(t)
end

function _parse_bref_table_rows(html::AbstractString, table_id::AbstractString)::Vector{Dict{String, Tuple{String, String}}}
    # Match <table ... id="table_id" ...>...</table>, checking HTML comments as fallback
    pat = Regex("<table[^>]*id=['\"]" * table_id * "['\"][\\s\\S]*?</table>")
    m = match(pat, html)
    if m === nothing
        return Dict{String, Tuple{String, String}}[]
    end
    rows = Dict{String, Tuple{String, String}}[]
    for tr in eachmatch(r"<tr[^>]*>([\s\S]*?)</tr>", m.match)
        row_html = tr.captures[1]
        occursin("class=\"thead", tr.match) && continue
        occursin("class=\"over_header", tr.match) && continue
        cells = Dict{String, Tuple{String, String}}()
        for c in eachmatch(r"<t[hd][^>]*data-stat=['\"]([^'\"]+)['\"][^>]*>([\s\S]*?)</t[hd]>", row_html)
            k = String(c.captures[1])
            raw_cell = String(c.captures[2])
            cells[k] = (_strip_html(raw_cell), raw_cell)
        end
        isempty(cells) && continue
        push!(rows, cells)
    end
    return rows
end

function _normalize_bref_team_slug(team_slug::AbstractString, team_name::AbstractString)::String
    isempty(team_slug) && return lowercase(replace(team_name, r"[^a-zA-Z0-9]+" => "-"))
    # e.g. jiangsu-tongxi/2025 -> jiangsu-tongxi
    parts = split(team_slug, '/')
    return String(parts[1])
end

function _parse_cba_totals_page(html::AbstractString, season::Int)::DataFrame
    rows = _parse_bref_table_rows(html, "totals-stats-$(season)")
    recs = NamedTuple[]
    for r in rows
        haskey(r, "player") || continue
        pname, phtml = r["player"]
        (isempty(pname) || pname == "Player") && continue
        pslug = _extract_href_slug(phtml, "/international/players/")
        isempty(pslug) && (pslug = lowercase(replace(pname, r"[^a-zA-Z0-9]+" => "-")))

        tname, thtml = get(r, "team_name", ("", ""))
        tname_clean = _clean_team_label(tname)
        tslug_raw = _extract_href_slug(thtml, "/international/teams/")
        tslug = _normalize_bref_team_slug(tslug_raw, tname_clean)

        g = _parse_int_cell(get(r, "g", ("0", ""))[1])
        mp = _parse_float_cell(get(r, "mp", ("0", ""))[1])
        fgm = _parse_int_cell(get(r, "fg", ("0", ""))[1])
        fga = _parse_int_cell(get(r, "fga", ("0", ""))[1])
        fg3m = _parse_int_cell(get(r, "fg3", ("0", ""))[1])
        fg3a = _parse_int_cell(get(r, "fg3a", ("0", ""))[1])
        fg2m = _parse_int_cell(get(r, "fg2", ("0", ""))[1])
        fg2a = _parse_int_cell(get(r, "fg2a", ("0", ""))[1])
        ftm = _parse_int_cell(get(r, "ft", ("0", ""))[1])
        fta = _parse_int_cell(get(r, "fta", ("0", ""))[1])
        orb = _parse_int_cell(get(r, "orb", ("0", ""))[1])
        drb = _parse_int_cell(get(r, "drb", ("0", ""))[1])
        trb = _parse_int_cell(get(r, "trb", ("0", ""))[1])
        ast = _parse_int_cell(get(r, "ast", ("0", ""))[1])
        stl = _parse_int_cell(get(r, "stl", ("0", ""))[1])
        blk = _parse_int_cell(get(r, "blk", ("0", ""))[1])
        tov = _parse_int_cell(get(r, "tov", ("0", ""))[1])
        pf = _parse_int_cell(get(r, "pf", ("0", ""))[1])
        pts = _parse_int_cell(get(r, "pts", ("0", ""))[1])

        push!(
            recs,
            (
                season = season,
                player_slug = pslug,
                player_name = String(pname),
                team_name = String(tname_clean),
                team_slug = String(tslug),
                games = g,
                minutes = mp,
                fgm = fgm,
                fga = fga,
                fg3m = fg3m,
                fg3a = fg3a,
                fg2m = fg2m,
                fg2a = fg2a,
                ftm = ftm,
                fta = fta,
                orb = orb,
                drb = drb,
                trb = trb,
                ast = ast,
                stl = stl,
                blk = blk,
                tov = tov,
                pf = pf,
                points = pts,
            ),
        )
    end
    df = DataFrame(recs)
    nrow(df) == 0 && return _empty_cba_players_df()
    # Deduplicate exact BRef duplicate spelling rows on the same team-season (same stats + team)
    # Keep the first row per (season, player_slug, team_slug) and also guard identical stat clones on same team
    df = unique(df, [:season, :player_slug, :team_slug])
    df = unique(df, [:season, :team_slug, :games, :minutes, :points, :fga, :trb, :ast])
    return df
end

function _empty_cba_players_df()
    return DataFrame(
        season = Int[],
        player_slug = String[],
        player_name = String[],
        team_name = String[],
        team_slug = String[],
        games = Int[],
        minutes = Float64[],
        fgm = Int[],
        fga = Int[],
        fg3m = Int[],
        fg3a = Int[],
        fg2m = Int[],
        fg2a = Int[],
        ftm = Int[],
        fta = Int[],
        orb = Int[],
        drb = Int[],
        trb = Int[],
        ast = Int[],
        stl = Int[],
        blk = Int[],
        tov = Int[],
        pf = Int[],
        points = Int[],
    )
end

function _parse_cba_teams_page(html::AbstractString, season::Int)::DataFrame
    st_rows = _parse_bref_table_rows(html, "chn_standings")
    tot_rows = _parse_bref_table_rows(html, "team_stats_totals")

    standings_map = Dict{String, NamedTuple}()
    for r in st_rows
        t_raw = get(r, "team", ("", ""))
        tname = _clean_team_label(t_raw[1])
        (isempty(tname) || tname == "Team") && continue
        tslug = _normalize_bref_team_slug(_extract_href_slug(t_raw[2], "/international/teams/"), tname)
        w = _parse_int_cell(get(r, "wins|regular-season", ("0", ""))[1])
        l = _parse_int_cell(get(r, "losses|regular-season", ("0", ""))[1])
        wp = _parse_float_cell(get(r, "win_loss_pct|regular-season", ("0", ""))[1])
        if wp == 0.0 && (w + l) > 0
            wp = w / (w + l)
        end
        pw = _parse_int_cell(get(r, "wins|playoffs", ("0", ""))[1])
        pl = _parse_int_cell(get(r, "losses|playoffs", ("0", ""))[1])
        standings_map[tslug] = (team_name = tname, wins = w, losses = l, win_pct = wp, playoff_wins = pw, playoff_losses = pl)
        standings_map[lowercase(tname)] = standings_map[tslug]
    end

    recs = NamedTuple[]
    for r in tot_rows
        t_raw = get(r, "team_name", ("", ""))
        tname = _clean_team_label(t_raw[1])
        (isempty(tname) || tname == "Club") && continue
        tslug = _normalize_bref_team_slug(_extract_href_slug(t_raw[2], "/international/teams/"), tname)
        st = get(standings_map, tslug, get(standings_map, lowercase(tname), (team_name = tname, wins = 0, losses = 0, win_pct = 0.5, playoff_wins = 0, playoff_losses = 0)))

        push!(
            recs,
            (
                season = season,
                team_name = String(tname),
                team_slug = String(tslug),
                games = _parse_int_cell(get(r, "g", ("0", ""))[1]),
                wins = st.wins,
                losses = st.losses,
                win_pct = st.win_pct,
                playoff_wins = st.playoff_wins,
                playoff_losses = st.playoff_losses,
                fgm = _parse_int_cell(get(r, "fg", ("0", ""))[1]),
                fga = _parse_int_cell(get(r, "fga", ("0", ""))[1]),
                fg3m = _parse_int_cell(get(r, "fg3", ("0", ""))[1]),
                fg3a = _parse_int_cell(get(r, "fg3a", ("0", ""))[1]),
                ftm = _parse_int_cell(get(r, "ft", ("0", ""))[1]),
                fta = _parse_int_cell(get(r, "fta", ("0", ""))[1]),
                orb = _parse_int_cell(get(r, "orb", ("0", ""))[1]),
                drb = _parse_int_cell(get(r, "drb", ("0", ""))[1]),
                trb = _parse_int_cell(get(r, "trb", ("0", ""))[1]),
                ast = _parse_int_cell(get(r, "ast", ("0", ""))[1]),
                stl = _parse_int_cell(get(r, "stl", ("0", ""))[1]),
                blk = _parse_int_cell(get(r, "blk", ("0", ""))[1]),
                tov = _parse_int_cell(get(r, "tov", ("0", ""))[1]),
                pf = _parse_int_cell(get(r, "pf", ("0", ""))[1]),
                points = _parse_int_cell(get(r, "pts", ("0", ""))[1]),
            ),
        )
    end
    return DataFrame(recs)
end

"""
    validate_cba_seasons(players::AbstractDataFrame, teams::AbstractDataFrame) -> Bool

Validate column presence and non-negative counting invariants for CBA player and team tables.
"""
function validate_cba_seasons(players::AbstractDataFrame, teams::AbstractDataFrame)::Bool
    for c in REQUIRED_CBA_PLAYER_COLS
        hasproperty(players, c) || throw(ArgumentError("Missing CBA player column: $c"))
    end
    for c in REQUIRED_CBA_TEAM_COLS
        hasproperty(teams, c) || throw(ArgumentError("Missing CBA team column: $c"))
    end
    nrow(players) > 0 || throw(ArgumentError("CBA players DataFrame cannot be empty."))
    nrow(teams) > 0 || throw(ArgumentError("CBA teams DataFrame cannot be empty."))
    any(x -> x < 0, players.games) && throw(ArgumentError("CBA player games cannot be negative."))
    any(x -> x < 0, players.minutes) && throw(ArgumentError("CBA player minutes cannot be negative."))
    return true
end

"""
    save_cba_seasons(players_path, teams_path, players, teams) -> Tuple{String, String}

Validate and save CBA player-season and team-season tables to Parquet.
"""
function save_cba_seasons(
    players_path::AbstractString,
    teams_path::AbstractString,
    players::AbstractDataFrame,
    teams::AbstractDataFrame,
)::Tuple{String, String}
    validate_cba_seasons(players, teams)
    for (p, df) in ((players_path, players), (teams_path, teams))
        dir = dirname(abspath(p))
        isdir(dir) || mkpath(dir)
        Parquet2.writefile(p, _materialize_for_parquet(df))
    end
    return (String(players_path), String(teams_path))
end

"""
    load_cba_seasons(players_path, teams_path) -> Tuple{DataFrame, DataFrame}

Load CBA player-season and team-season Parquet files via memory buffer (Windows-safe).
"""
function load_cba_seasons(players_path::AbstractString, teams_path::AbstractString)::Tuple{DataFrame, DataFrame}
    isfile(players_path) || throw(ArgumentError("Missing CBA players Parquet: $players_path"))
    isfile(teams_path) || throw(ArgumentError("Missing CBA teams Parquet: $teams_path"))

    ds_p = Parquet2.Dataset(read(players_path))
    players = DataFrame(ds_p; copycols = true)
    close(ds_p)

    ds_t = Parquet2.Dataset(read(teams_path))
    teams = DataFrame(ds_t; copycols = true)
    close(ds_t)

    for c in (:player_slug, :player_name, :team_name, :team_slug)
        players[!, c] = String.(coalesce.(players[!, c], ""))
    end
    for c in (:season, :games, :fgm, :fga, :fg3m, :fg3a, :fg2m, :fg2a, :ftm, :fta, :orb, :drb, :trb, :ast, :stl, :blk, :tov, :pf, :points)
        players[!, c] = Int.(coalesce.(players[!, c], 0))
    end
    players.minutes = Float64.(coalesce.(players.minutes, 0.0))

    for c in (:team_name, :team_slug)
        teams[!, c] = String.(coalesce.(teams[!, c], ""))
    end
    for c in (:season, :games, :wins, :losses, :playoff_wins, :playoff_losses, :fgm, :fga, :fg3m, :fg3a, :ftm, :fta, :orb, :drb, :trb, :ast, :stl, :blk, :tov, :pf, :points)
        teams[!, c] = Int.(coalesce.(teams[!, c], 0))
    end
    teams.win_pct = Float64.(coalesce.(teams.win_pct, 0.0))

    validate_cba_seasons(players, teams)
    return (players, teams)
end

"""
    fetch_cba_seasons(; seasons=2019:2026, cache_dir=default_cache_dir(), force=false, players_parquet=nothing, teams_parquet=nothing)

Fetch (or load from cache) CBA player season totals and team standings/totals from Basketball-Reference.
"""
function fetch_cba_seasons(;
    seasons = 2019:2026,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    players_parquet::Union{Nothing, AbstractString} = nothing,
    teams_parquet::Union{Nothing, AbstractString} = nothing,
)::Tuple{DataFrame, DataFrame}
    season_list = sort(collect(Int, seasons))
    p_path = isnothing(players_parquet) ? joinpath(cache_dir, "cba_players_$(first(season_list))_$(last(season_list)).parquet") : String(players_parquet)
    t_path = isnothing(teams_parquet) ? joinpath(cache_dir, "cba_teams_$(first(season_list))_$(last(season_list)).parquet") : String(teams_parquet)

    if !force && isfile(p_path) && isfile(t_path)
        return load_cba_seasons(p_path, t_path)
    end

    p_dfs = DataFrame[]
    t_dfs = DataFrame[]
    for yr in season_list
        @info "Fetching Basketball-Reference CBA season $(yr)..."
        p_html = _download_text("https://www.basketball-reference.com/international/cba-china/$(yr)_totals.html"; headers = BREF_CBA_HEADERS)
        push!(p_dfs, _parse_cba_totals_page(p_html, yr))
        sleep(0.5)
        t_html = _download_text("https://www.basketball-reference.com/international/cba-china/$(yr).html"; headers = BREF_CBA_HEADERS)
        push!(t_dfs, _parse_cba_teams_page(t_html, yr))
        sleep(0.5)
    end

    players = vcat(p_dfs...; cols = :union)
    teams = vcat(t_dfs...; cols = :union)
    save_cba_seasons(p_path, t_path, players, teams)
    return (players, teams)
end

function _parse_bref_player_bio(html::AbstractString, slug::AbstractString)::NamedTuple
    m_meta = match(r"<div id=\"meta\"[\s\S]*?<div id=\"bottom_nav", html)
    meta_block = m_meta === nothing ? (let m2 = match(r"<div id=\"meta\"[\s\S]*?</div>\s*</div>", html); m2 === nothing ? "" : m2.match end) : m_meta.match

    m_name = match(r"<h1[^>]*>([\s\S]*?)</h1>", meta_block)
    pname = m_name === nothing ? slug : replace(_strip_html(m_name.captures[1]), r"\s+International Stats$" => "")

    m_pos = match(r"Position:\s*</strong>\s*([^<\n\r]+)", meta_block)
    pos_raw = m_pos === nothing ? "UNK" : strip(_strip_html(m_pos.captures[1]))
    # BRef sometimes puts "Guard ▪ ..." or "Point Guard"
    pos_clean = strip(split(pos_raw, r"[▪,]")[1])
    pos_norm = normalize_position(pos_clean)
    if pos_norm == "UNK"
        # fallback matching full words like "Point Guard", "Shooting Guard", "Small Forward", "Power Forward"
        low = lowercase(pos_clean)
        if occursin("point guard", low)
            pos_norm = "PG"
        elseif occursin("shooting guard", low)
            pos_norm = "SG"
        elseif occursin("small forward", low)
            pos_norm = "SF"
        elseif occursin("power forward", low)
            pos_norm = "PF"
        elseif occursin("guard", low) && occursin("forward", low)
            pos_norm = "G-F"
        elseif occursin("forward", low) && occursin("center", low)
            pos_norm = "F-C"
        elseif occursin("guard", low)
            pos_norm = "G"
        elseif occursin("forward", low)
            pos_norm = "F"
        elseif occursin("center", low)
            pos_norm = "C"
        end
    end
    pos_grp = position_to_group(pos_norm)

    m_cm = match(r"\((\d{3})cm", meta_block)
    height_cm = m_cm === nothing ? 0 : parse(Int, m_cm.captures[1])

    m_kg = match(r"(\d{2,3})kg\)", meta_block)
    weight_kg = m_kg === nothing ? 0 : parse(Int, m_kg.captures[1])

    m_born = match(r"Born:[\s\S]*?\b(19\d{2}|20\d{2})\b", meta_block)
    birth_year = m_born === nothing ? 0 : parse(Int, m_born.captures[1])

    # Country code from flag class e.g. f-cn, f-us, f-tw, or "in China"
    m_flag = match(r"class=\"f-i f-([a-z]{2})\"", meta_block)
    country = ""
    if m_flag !== nothing
        cc = uppercase(m_flag.captures[1])
        country = cc == "CN" ? "CHN" : cc == "TW" ? "TPE" : cc == "HK" ? "HKG" : cc == "MO" ? "MAC" : cc == "US" ? "USA" : cc
    elseif occursin(r"in\s+[^<]*China\b"i, _strip_html(meta_block))
        country = "CHN"
    elseif occursin(r"in\s+[^<]*Taiwan\b"i, _strip_html(meta_block))
        country = "TPE"
    end

    has_us_pro_links = occursin("Other Pages:", meta_block) &&
        (occursin("NBA Stats", meta_block) || occursin("G-League Stats", meta_block) || occursin("College Stats", meta_block))

    return (
        player_slug = String(slug),
        player_name = String(strip(pname)),
        position_raw = String(pos_clean),
        position_group = String(pos_grp),
        height_cm = height_cm,
        weight_kg = weight_kg,
        birth_year = birth_year,
        birth_country = String(country),
        has_us_pro_links = has_us_pro_links,
    )
end

"""
    validate_cba_bios(bios::AbstractDataFrame) -> Bool

Validate column presence for CBA player bio metadata.
"""
function validate_cba_bios(bios::AbstractDataFrame)::Bool
    for c in REQUIRED_CBA_BIO_COLS
        hasproperty(bios, c) || throw(ArgumentError("Missing CBA bio column: $c"))
    end
    return true
end

function save_cba_bios(path::AbstractString, bios::AbstractDataFrame)::String
    validate_cba_bios(bios)
    dir = dirname(abspath(path))
    isdir(dir) || mkpath(dir)
    Parquet2.writefile(path, _materialize_for_parquet(bios))
    return String(path)
end

function load_cba_bios(path::AbstractString)::DataFrame
    isfile(path) || throw(ArgumentError("Missing CBA bios Parquet: $path"))
    ds = Parquet2.Dataset(read(path))
    df = DataFrame(ds; copycols = true)
    close(ds)
    hasproperty(df, :cn_name) || (df.cn_name = fill("", nrow(df)))
    for c in (:player_slug, :player_name, :cn_name, :position_raw, :position_group, :birth_country)
        df[!, c] = String.(coalesce.(df[!, c], ""))
    end
    for c in (:height_cm, :weight_kg, :birth_year)
        df[!, c] = Int.(coalesce.(df[!, c], 0))
    end
    df.has_us_pro_links = Bool.(coalesce.(df.has_us_pro_links, false))
    validate_cba_bios(df)
    return df
end

const _CBA_API_PUBLIC_KEY = Vector{UInt8}(codeunits("uVayqL4ONKjFbVzQ"))

const _AES_SBOX = UInt8[
    0x63,0x7c,0x77,0x7b,0xf2,0x6b,0x6f,0xc5,0x30,0x01,0x67,0x2b,0xfe,0xd7,0xab,0x76,
    0xca,0x82,0xc9,0x7d,0xfa,0x59,0x47,0xf0,0xad,0xd4,0xa2,0xaf,0x9c,0xa4,0x72,0xc0,
    0xb7,0xfd,0x93,0x26,0x36,0x3f,0xf7,0xcc,0x34,0xa5,0xe5,0xf1,0x71,0xd8,0x31,0x15,
    0x04,0xc7,0x23,0xc3,0x18,0x96,0x05,0x9a,0x07,0x12,0x80,0xe2,0xeb,0x27,0xb2,0x75,
    0x09,0x83,0x2c,0x1a,0x1b,0x6e,0x5a,0xa0,0x52,0x3b,0xd6,0xb3,0x29,0xe3,0x2f,0x84,
    0x53,0xd1,0x00,0xed,0x20,0xfc,0xb1,0x5b,0x6a,0xcb,0xbe,0x39,0x4a,0x4c,0x58,0xcf,
    0xd0,0xef,0xaa,0xfb,0x43,0x4d,0x33,0x85,0x45,0xf9,0x02,0x7f,0x50,0x3c,0x9f,0xa8,
    0x51,0xa3,0x40,0x8f,0x92,0x9d,0x38,0xf5,0xbc,0xb6,0xda,0x21,0x10,0xff,0xf3,0xd2,
    0xcd,0x0c,0x13,0xec,0x5f,0x97,0x44,0x17,0xc4,0xa7,0x7e,0x3d,0x64,0x5d,0x19,0x73,
    0x60,0x81,0x4f,0xdc,0x22,0x2a,0x90,0x88,0x46,0xee,0xb8,0x14,0xde,0x5e,0x0b,0xdb,
    0xe0,0x32,0x3a,0x0a,0x49,0x06,0x24,0x5c,0xc2,0xd3,0xac,0x62,0x91,0x95,0xe4,0x79,
    0xe7,0xc8,0x37,0x6d,0x8d,0xd5,0x4e,0xa9,0x6c,0x56,0xf4,0xea,0x65,0x7a,0xae,0x08,
    0xba,0x78,0x25,0x2e,0x1c,0xa6,0xb4,0xc6,0xe8,0xdd,0x74,0x1f,0x4b,0xbd,0x8b,0x8a,
    0x70,0x3e,0xb5,0x66,0x48,0x03,0xf6,0x0e,0x61,0x35,0x57,0xb9,0x86,0xc1,0x1d,0x9e,
    0xe1,0xf8,0x98,0x11,0x69,0xd9,0x8e,0x94,0x9b,0x1e,0x87,0xe9,0xce,0x55,0x28,0xdf,
    0x8c,0xa1,0x89,0x0d,0xbf,0xe6,0x42,0x68,0x41,0x99,0x2d,0x0f,0xb0,0x54,0xbb,0x16,
]

const _AES_INV_SBOX = UInt8[
    0x52,0x09,0x6a,0xd5,0x30,0x36,0xa5,0x38,0xbf,0x40,0xa3,0x9e,0x81,0xf3,0xd7,0xfb,
    0x7c,0xe3,0x39,0x82,0x9b,0x2f,0xff,0x87,0x34,0x8e,0x43,0x44,0xc4,0xde,0xe9,0xcb,
    0x54,0x7b,0x94,0x32,0xa6,0xc2,0x23,0x3d,0xee,0x4c,0x95,0x0b,0x42,0xfa,0xc3,0x4e,
    0x08,0x2e,0xa1,0x66,0x28,0xd9,0x24,0xb2,0x76,0x5b,0xa2,0x49,0x6d,0x8b,0xd1,0x25,
    0x72,0xf8,0xf6,0x64,0x86,0x68,0x98,0x16,0xd4,0xa4,0x5c,0xcc,0x5d,0x65,0xb6,0x92,
    0x6c,0x70,0x48,0x50,0xfd,0xed,0xb9,0xda,0x5e,0x15,0x46,0x57,0xa7,0x8d,0x9d,0x84,
    0x90,0xd8,0xab,0x00,0x8c,0xbc,0xd3,0x0a,0xf7,0xe4,0x58,0x05,0xb8,0xb3,0x45,0x06,
    0xd0,0x2c,0x1e,0x8f,0xca,0x3f,0x0f,0x02,0xc1,0xaf,0xbd,0x03,0x01,0x13,0x8a,0x6b,
    0x3a,0x91,0x11,0x41,0x4f,0x67,0xdc,0xea,0x97,0xf2,0xcf,0xce,0xf0,0xb4,0xe6,0x73,
    0x96,0xac,0x74,0x22,0xe7,0xad,0x35,0x85,0xe2,0xf9,0x37,0xe8,0x1c,0x75,0xdf,0x6e,
    0x47,0xf1,0x1a,0x71,0x1d,0x29,0xc5,0x89,0x6f,0xb7,0x62,0x0e,0xaa,0x18,0xbe,0x1b,
    0xfc,0x56,0x3e,0x4b,0xc6,0xd2,0x79,0x20,0x9a,0xdb,0xc0,0xfe,0x78,0xcd,0x5a,0xf4,
    0x1f,0xdd,0xa8,0x33,0x88,0x07,0xc7,0x31,0xb1,0x12,0x10,0x59,0x27,0x80,0xec,0x5f,
    0x60,0x51,0x7f,0xa9,0x19,0xb5,0x4a,0x0d,0x2d,0xe5,0x7a,0x9f,0x93,0xc9,0x9c,0xef,
    0xa0,0xe0,0x3b,0x4d,0xae,0x2a,0xf5,0xb0,0xc8,0xeb,0xbb,0x3c,0x83,0x53,0x99,0x61,
    0x17,0x2b,0x04,0x7e,0xba,0x77,0xd6,0x26,0xe1,0x69,0x14,0x63,0x55,0x21,0x0c,0x7d,
]

const _AES_RCON = UInt8[0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80, 0x1b, 0x36]

function _base64_decode(s::AbstractString)::Vector{UInt8}
    clean = strip(String(s), ['"', ' ', '\n', '\r', '\t'])
    out = UInt8[]
    sizehint!(out, (ncodeunits(clean) * 3) ÷ 4)
    buf = UInt32(0)
    bits = 0
    for c in codeunits(clean)
        val = if UInt8('A') <= c <= UInt8('Z')
            Int(c - UInt8('A'))
        elseif UInt8('a') <= c <= UInt8('z')
            Int(c - UInt8('a') + 26)
        elseif UInt8('0') <= c <= UInt8('9')
            Int(c - UInt8('0') + 52)
        elseif c == UInt8('+')
            62
        elseif c == UInt8('/')
            63
        else
            continue
        end
        buf = (buf << 6) | UInt32(val)
        bits += 6
        if bits >= 8
            bits -= 8
            push!(out, UInt8((buf >> bits) & 0xff))
        end
    end
    return out
end

@inline function _gf_mul(a::UInt8, b::UInt8)::UInt8
    p = UInt8(0)
    aa = a
    bb = b
    for _ in 1:8
        (bb & 0x01) != 0 && (p ⊻= aa)
        hi = (aa & 0x80) != 0
        aa = aa << 1
        hi && (aa ⊻= 0x1b)
        bb = bb >> 1
    end
    return p
end

function _aes128_key_expansion(key::Vector{UInt8})::Vector{UInt8}
    w = Vector{UInt8}(undef, 176)
    copyto!(w, 1, key, 1, 16)
    bytes = 16
    rcon_i = 1
    tmp = Vector{UInt8}(undef, 4)
    while bytes < 176
        for i in 1:4
            tmp[i] = w[bytes - 4 + i]
        end
        if bytes % 16 == 0
            t = tmp[1]
            tmp[1] = _AES_SBOX[Int(tmp[2]) + 1] ⊻ _AES_RCON[rcon_i]
            tmp[2] = _AES_SBOX[Int(tmp[3]) + 1]
            tmp[3] = _AES_SBOX[Int(tmp[4]) + 1]
            tmp[4] = _AES_SBOX[Int(t) + 1]
            rcon_i += 1
        end
        for i in 1:4
            w[bytes + i] = w[bytes - 16 + i] ⊻ tmp[i]
        end
        bytes += 4
    end
    return w
end

function _aes128_ecb_decrypt(ct::Vector{UInt8}, key::Vector{UInt8} = _CBA_API_PUBLIC_KEY)::String
    length(ct) % 16 == 0 || throw(ArgumentError("Ciphertext length must be a multiple of 16."))
    rk = _aes128_key_expansion(key)
    out = Vector{UInt8}(undef, length(ct))
    st = Vector{UInt8}(undef, 16)

    for blk in 0:16:(length(ct) - 16)
        for i in 1:16
            st[i] = ct[blk + i] ⊻ rk[160 + i]
        end
        for rnd in 9:-1:0
            # InvShiftRows
            t1 = st[14]; st[14] = st[10]; st[10] = st[6]; st[6] = st[2]; st[2] = t1
            t2 = st[3]; st[3] = st[11]; st[11] = t2; t3 = st[7]; st[7] = st[15]; st[15] = t3
            t4 = st[4]; st[4] = st[8]; st[8] = st[12]; st[12] = st[16]; st[16] = t4
            # InvSubBytes + AddRoundKey
            off = rnd * 16
            for i in 1:16
                st[i] = _AES_INV_SBOX[Int(st[i]) + 1] ⊻ rk[off + i]
            end
            # InvMixColumns (skip in round 0)
            if rnd > 0
                for c in 0:4:12
                    s0, s1, s2, s3 = st[c + 1], st[c + 2], st[c + 3], st[c + 4]
                    st[c + 1] = _gf_mul(0x0e, s0) ⊻ _gf_mul(0x0b, s1) ⊻ _gf_mul(0x0d, s2) ⊻ _gf_mul(0x09, s3)
                    st[c + 2] = _gf_mul(0x09, s0) ⊻ _gf_mul(0x0e, s1) ⊻ _gf_mul(0x0b, s2) ⊻ _gf_mul(0x0d, s3)
                    st[c + 3] = _gf_mul(0x0d, s0) ⊻ _gf_mul(0x09, s1) ⊻ _gf_mul(0x0e, s2) ⊻ _gf_mul(0x0b, s3)
                    st[c + 4] = _gf_mul(0x0b, s0) ⊻ _gf_mul(0x0d, s1) ⊻ _gf_mul(0x09, s2) ⊻ _gf_mul(0x0e, s3)
                end
            end
        end
        for i in 1:16
            out[blk + i] = st[i]
        end
    end

    isempty(out) && return ""
    pad = Int(out[end])
    if 1 <= pad <= 16 && length(out) >= pad
        return String(out[1:(end - pad)])
    end
    return String(out)
end

function _post_cbaleague_json(url::AbstractString, body_str::AbstractString)
    hdrs = [
        "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36",
        "Content-Type" => "application/json",
        "Accept" => "application/json, text/plain, */*",
    ]
    io_out = IOBuffer()
    io_in = IOBuffer(body_str)
    resp = Downloads.request(url; method = "POST", input = io_in, output = io_out, headers = hdrs, timeout = 25.0)
    resp.status == 200 || error("HTTP $(resp.status) from $url")
    raw = String(take!(io_out))
    plain = _aes128_ecb_decrypt(_base64_decode(raw))
    return JSON.parse(plain)
end

function _map_cba_nationality(nat::AbstractString)::String
    s = strip(String(nat))
    s == "中国" && return "CHN"
    s == "中国台湾" && return "TPE"
    s == "中国香港" && return "HKG"
    s == "中国澳门" && return "MAC"
    isempty(s) && return ""
    return "FOREIGN"
end

function _map_cba_position(pos_str::AbstractString, pos_num)::Tuple{String, String}
    if pos_num !== nothing
        pn = round(Int, Float64(pos_num))
        pn == 1 && return ("PG", "Guard")
        pn == 2 && return ("SG", "Guard")
        pn == 3 && return ("SF", "Forward")
        pn == 4 && return ("PF", "Forward")
        pn == 5 && return ("C", "Center")
    end
    s = strip(String(pos_str))
    occursin("控球", s) && return ("PG", "Guard")
    occursin("得分", s) && return ("SG", "Guard")
    occursin("后卫", s) && return ("G", "Guard")
    occursin("小前", s) && return ("SF", "Forward")
    occursin("大前", s) && return ("PF", "Forward")
    occursin("前锋", s) && return ("F", "Forward")
    occursin("中锋", s) && return ("C", "Center")
    return ("UNK", "Unknown")
end

"""
    fetch_cba_player_bios(cba_players::AbstractDataFrame; cache_dir=default_cache_dir(), force=false, parquet_path=nothing) -> DataFrame

Fetch official CBA player metadata (Chinese name, nationality, position, birth year) from the
official CBA API (`data-server.cbaleague.com`) and match to Basketball-Reference `player_slug`
entries per season by statistical fingerprint. Cached cleanly to Parquet.
"""
function fetch_cba_player_bios(
    cba_players::AbstractDataFrame;
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    parquet_path::Union{Nothing, AbstractString} = nothing,
)::DataFrame
    b_path = isnothing(parquet_path) ? joinpath(cache_dir, "cba_player_bios.parquet") : String(parquet_path)
    if !force && isfile(b_path)
        return load_cba_bios(b_path)
    end

    # Collapse BRef stints per (season, player_slug) so multi-team players match season totals
    bref_season_rows = Dict{Int, Vector{NamedTuple}}()
    for grp in groupby(cba_players, [:season, :player_slug])
        yr = Int(grp.season[1])
        g = sum(Int.(grp.games))
        mp = sum(Float64.(grp.minutes))
        pts = sum(Int.(grp.points))
        trb = sum(Int.(grp.trb))
        ast = sum(Int.(grp.ast))
        g > 0 || continue
        v = get!(bref_season_rows, yr, NamedTuple[])
        push!(
            v,
            (
                player_slug = String(grp.player_slug[1]),
                player_name = String(grp.player_name[1]),
                g = Float64(g),
                mpg = mp / g,
                ppg = pts / g,
                rpg = trb / g,
                apg = ast / g,
            ),
        )
    end

    # Aggregate best-matched bio fields across seasons per player_slug
    bio_acc = Dict{String, NamedTuple}()

    for yr in sort(collect(keys(bref_season_rows)))
        cba_start_yr = yr - 1
        @info "Fetching official CBA player metadata for season $(cba_start_yr)-$(mod(yr, 100))..."
        by_pid = Dict{Int, Dict{String, Any}}()
        for mt in (1, 2)
            try
                body = "{\"season\":$(cba_start_yr),\"matchTypeId\":$(mt),\"countRanger\":1}"
                js = _post_cbaleague_json("https://data-server.cbaleague.com/api/player-base-list?pageNumber=1&pageSize=600", body)
                recs = get(js, "records", Any[])
                for r in recs
                    r isa AbstractDict || continue
                    pid_v = get(r, "playerId", nothing)
                    pid_v === nothing && continue
                    pid = Int(pid_v)
                    g_mt = Float64(something(get(r, "playerTimes", 0.0), 0.0))
                    g_mt > 0 || continue
                    mpg_mt = something(tryparse(Float64, string(get(r, "minutes", "0"))), 0.0)
                    ppg_mt = something(tryparse(Float64, string(get(r, "points", "0"))), 0.0)
                    rpg_mt = something(tryparse(Float64, string(get(r, "rebounds", "0"))), 0.0)
                    apg_mt = something(tryparse(Float64, string(get(r, "assists", "0"))), 0.0)
                    if !haskey(by_pid, pid)
                        by_pid[pid] = Dict{String, Any}(
                            "cnAlias" => String(something(get(r, "cnAlias", ""), "")),
                            "nationality" => String(something(get(r, "nationality", ""), "")),
                            "position" => String(something(get(r, "position", ""), "")),
                            "positionNum" => get(r, "positionNum", nothing),
                            "birthDate" => String(something(get(r, "birthDate", ""), "")),
                            "g_reg" => g_mt,
                            "mp_reg" => g_mt * mpg_mt,
                            "pts_reg" => g_mt * ppg_mt,
                            "trb_reg" => g_mt * rpg_mt,
                            "ast_reg" => g_mt * apg_mt,
                            "g_tot" => g_mt,
                            "mp_tot" => g_mt * mpg_mt,
                            "pts_tot" => g_mt * ppg_mt,
                            "trb_tot" => g_mt * rpg_mt,
                            "ast_tot" => g_mt * apg_mt,
                        )
                    else
                        cur = by_pid[pid]
                        cur["g_tot"] += g_mt
                        cur["mp_tot"] += g_mt * mpg_mt
                        cur["pts_tot"] += g_mt * ppg_mt
                        cur["trb_tot"] += g_mt * rpg_mt
                        cur["ast_tot"] += g_mt * apg_mt
                    end
                end
            catch e
                @warn "CBA API failed for season $(cba_start_yr) matchTypeId=$(mt)" exception = e
            end
            sleep(0.2)
        end

        cands = collect(values(by_pid))
        brows = bref_season_rows[yr]
        # Build all candidate pairs (bref_idx, cba_idx, dist) and match greedily 1-to-1
        pairs_dist = Tuple{Float64, Int, Int}[]
        for (bi, br) in enumerate(brows)
            for (ci, cr) in enumerate(cands)
                g_t = cr["g_tot"]
                d_tot = 1.6 * abs(br.g - g_t) +
                    1.5 * abs(br.ppg - cr["pts_tot"] / g_t) +
                    1.2 * abs(br.rpg - cr["trb_tot"] / g_t) +
                    1.2 * abs(br.apg - cr["ast_tot"] / g_t) +
                    0.8 * abs(br.mpg - cr["mp_tot"] / g_t)
                g_r = cr["g_reg"]
                d_reg = 1.6 * abs(br.g - g_r) +
                    1.5 * abs(br.ppg - cr["pts_reg"] / g_r) +
                    1.2 * abs(br.rpg - cr["trb_reg"] / g_r) +
                    1.2 * abs(br.apg - cr["ast_reg"] / g_r) +
                    0.8 * abs(br.mpg - cr["mp_reg"] / g_r)
                d = min(d_tot, d_reg)
                d <= 7.5 && push!(pairs_dist, (d, bi, ci))
            end
        end
        sort!(pairs_dist; by = x -> x[1])
        used_b = falses(length(brows))
        used_c = falses(length(cands))
        matched_cnt = 0
        for (d, bi, ci) in pairs_dist
            (used_b[bi] || used_c[ci]) && continue
            used_b[bi] = true
            used_c[ci] = true
            matched_cnt += 1
            br = brows[bi]
            cr = cands[ci]

            pos_raw, pos_grp = _map_cba_position(cr["position"], cr["positionNum"])
            nat_code = _map_cba_nationality(cr["nationality"])
            bdate = cr["birthDate"]
            byr = length(bdate) >= 4 ? something(tryparse(Int, bdate[1:4]), 0) : 0
            bio_acc[br.player_slug] = (
                player_slug = br.player_slug,
                player_name = br.player_name,
                cn_name = cr["cnAlias"],
                position_raw = pos_raw,
                position_group = pos_grp,
                height_cm = 0,
                weight_kg = 0,
                birth_year = byr,
                birth_country = nat_code,
                has_us_pro_links = (nat_code == "FOREIGN"),
            )
        end
        @info "  Matched $(matched_cnt) / $(length(brows)) BRef CBA players in $(yr)."
    end

    # Ensure every slug in cba_players has a bio row (defaulting unmatched low-minute scrubs)
    for grp in groupby(cba_players, :player_slug)
        sl = String(grp.player_slug[1])
        if !haskey(bio_acc, sl)
            bio_acc[sl] = (
                player_slug = sl,
                player_name = String(grp.player_name[1]),
                cn_name = "",
                position_raw = "UNK",
                position_group = "Unknown",
                height_cm = 0,
                weight_kg = 0,
                birth_year = 0,
                birth_country = "",
                has_us_pro_links = false,
            )
        end
    end

    df = DataFrame(collect(values(bio_acc)))
    save_cba_bios(b_path, df)
    return df
end

function fetch_cba_player_bios(
    player_slugs::AbstractVector{<:AbstractString};
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    parquet_path::Union{Nothing, AbstractString} = nothing,
    sleep_sec::Real = 0.0,
)::DataFrame
    _ = sleep_sec
    b_path = isnothing(parquet_path) ? joinpath(cache_dir, "cba_player_bios.parquet") : String(parquet_path)
    if !force && isfile(b_path)
        return load_cba_bios(b_path)
    end
    return DataFrame(
        player_slug = String[String(s) for s in unique(player_slugs)],
        player_name = String[String(s) for s in unique(player_slugs)],
        cn_name = fill("", length(unique(player_slugs))),
        position_raw = fill("UNK", length(unique(player_slugs))),
        position_group = fill("Unknown", length(unique(player_slugs))),
        height_cm = zeros(Int, length(unique(player_slugs))),
        weight_kg = zeros(Int, length(unique(player_slugs))),
        birth_year = zeros(Int, length(unique(player_slugs))),
        birth_country = fill("", length(unique(player_slugs))),
        has_us_pro_links = falses(length(unique(player_slugs))),
    )
end

# ---------------------------------------------------------------------------
# Official FIBA China Crawler & Boxscore Parser
# ---------------------------------------------------------------------------

function _extract_rsc_unescaped_chunks(html::AbstractString)::Vector{String}
    chunks = String[]
    for m in eachmatch(r"self\.__next_f\.push\(\[1,\"([\s\S]*?)\"\]\)", html)
        raw = m.captures[1]
        try
            push!(chunks, JSON.parse("\"" * raw * "\""))
        catch
            # Fallback manual unescape if a chunk contains unusual escape sequences
            u = replace(raw, "\\\"" => "\"", "\\\\" => "\\")
            push!(chunks, u)
        end
    end
    return chunks
end

function _slugify_fiba_name(first_name::AbstractString, last_name::AbstractString)::String
    raw = lowercase(strip(first_name) * "-" * strip(last_name))
    raw = replace(raw, r"[^a-z0-9]+" => "-")
    return strip(raw, '-')
end

function _parse_fiba_team_roster(html::AbstractString, comp)::Vector{NamedTuple}
    chunks = _extract_rsc_unescaped_chunks(html)
    recs_by_pid = Dict{Int, NamedTuple}()

    for ch in chunks
        # 1. Modern event roster objects (has personId, heightInCm, clubName, isOnFinalRoster)
        for m in eachmatch(
            r"\{\"personId\":(\d+),\"firstName\":\"([^\"]*)\",\"lastName\":\"([^\"]*)\",\"gender\":\"[^\"]*\",\"dateOfBirth\":\"([^\"]*)\",\"uniformNumber\":\"[^\"]*\",\"uniformName\":\"[^\"]*\",\"position\":\"([^\"]*)\",\"heightInCm\":(\d+|null)[\s\S]{0,260}?\"nationality\":\"([^\"]*)\",\"isOnFinalRoster\":(true|false),\"gamesPlayed\":(\d+)(?:,\"clubId\":[^,]+,\"clubName\":(\"[^\"]*\"|null))?",
            ch,
        )
            pid = parse(Int, m.captures[1])
            fn = String(m.captures[2])
            ln = String(m.captures[3])
            dob = String(m.captures[4])
            pos = String(m.captures[5])
            ht = m.captures[6] == "null" ? 0 : parse(Int, m.captures[6])
            nat = String(m.captures[7])
            on_final = m.captures[8] == "true"
            gp = parse(Int, m.captures[9])
            club = (m.captures[10] === nothing || m.captures[10] == "null") ? "" : strip(String(m.captures[10]), '"')

            recs_by_pid[pid] = (
                competition_slug = String(comp.slug),
                competition_name = String(comp.name),
                competition_tier = String(comp.tier),
                person_id = pid,
                player_name = strip(fn * " " * ln),
                position_raw = pos,
                date_of_birth = dob,
                height_cm = ht,
                club_name = club,
                nationality = nat,
                games_played = gp,
                is_on_final_roster = on_final,
                _profile_slug = "$(pid)-$(_slugify_fiba_name(fn, ln))",
            )
        end

        # 2. Historical & shared "players":[{...}] array (has playerId, firstName, lastName, positionCode, gamesPlayed)
        idx = 1
        while (rng_pl = findnext("\"players\":[{", ch, idx)) !== nothing
            arr_start = last(rng_pl) - 1
            # Walk matching brackets for the JSON array
            depth = 0
            in_str = false
            esc = false
            end_pos = 0
            pos_i = arr_start
            n_ch = ncodeunits(ch)
            while pos_i <= n_ch
                c = ch[pos_i]
                if esc
                    esc = false
                elseif c == '\\'
                    esc = true
                elseif c == '"'
                    in_str = !in_str
                elseif !in_str
                    if c == '['
                        depth += 1
                    elseif c == ']'
                        depth -= 1
                        if depth == 0
                            end_pos = pos_i
                            break
                        end
                    end
                end
                pos_i = nextind(ch, pos_i)
            end
            if end_pos > arr_start
                try
                    arr = JSON.parse(ch[arr_start:end_pos])
                    for p in arr
                        p isa AbstractDict || continue
                        pid_val = get(p, "playerId", get(p, "personId", nothing))
                        pid_val === nothing && continue
                        pid = Int(pid_val)
                        haskey(recs_by_pid, pid) && continue
                        fn = String(get(p, "firstName", ""))
                        ln = String(get(p, "lastName", ""))
                        pos = String(get(p, "positionCode", get(p, "position", "UNK")))
                        dob = String(get(p, "dateOfBirth", ""))
                        nat = String(get(p, "nationality", "CHN"))
                        gp = Int(something(get(p, "gamesPlayed", 0), 0))
                        recs_by_pid[pid] = (
                            competition_slug = String(comp.slug),
                            competition_name = String(comp.name),
                            competition_tier = String(comp.tier),
                            person_id = pid,
                            player_name = strip(fn * " " * ln),
                            position_raw = pos,
                            date_of_birth = dob,
                            height_cm = 0,
                            club_name = "",
                            nationality = nat,
                            games_played = gp,
                            is_on_final_roster = true,
                            _profile_slug = "$(pid)-$(_slugify_fiba_name(fn, ln))",
                        )
                    end
                catch
                end
            end
            idx = end_pos > arr_start ? end_pos + 1 : last(rng_pl) + 1
        end
    end

    return collect(values(recs_by_pid))
end

function _parse_fiba_minutes(tp::AbstractString)::Float64
    t = strip(tp)
    isempty(t) && return 0.0
    if occursin(":", t)
        parts = split(t, ":")
        m = tryparse(Float64, parts[1])
        s = tryparse(Float64, parts[2])
        if m !== nothing && s !== nothing
            return m + s / 60.0
        end
    end
    v = tryparse(Float64, t)
    return v === nothing ? 0.0 : v
end

function _extract_json_object_at(s::AbstractString, start_brace::Int)::String
    depth = 0
    in_str = false
    esc = false
    n = ncodeunits(s)
    i = start_brace
    while i <= n
        c = s[i]
        if esc
            esc = false
        elseif c == '\\'
            esc = true
        elseif c == '"'
            in_str = !in_str
        elseif !in_str
            if c == '{'
                depth += 1
            elseif c == '}'
                depth -= 1
                if depth == 0
                    return s[start_brace:i]
                end
            end
        end
        i = nextind(s, i)
    end
    return ""
end

function _parse_fiba_game_page(html::AbstractString, game_url::AbstractString, comp)
    chunks = _extract_rsc_unescaped_chunks(html)
    big_chunk = ""
    for ch in chunks
        if occursin("\"gameDetails\"", ch) && occursin("\"Children\"", ch)
            big_chunk = ch
            break
        end
    end
    isempty(big_chunk) && return nothing

    # Extract game metadata object ("game":{...})
    g_match = match(r"\"game\":(\{\"gameId\":\d+)", big_chunk)
    g_obj = if g_match !== nothing
        idx = first(findfirst("\"game\":{", big_chunk)) + 7
        raw_g = _extract_json_object_at(big_chunk, idx)
        isempty(raw_g) ? Dict{String, Any}() : JSON.parse(raw_g)
    else
        Dict{String, Any}()
    end

    # Extract gameDetails object
    gd_range = findfirst("\"gameDetails\":{", big_chunk)
    gd_range === nothing && return nothing
    gd_raw = _extract_json_object_at(big_chunk, last(gd_range))
    isempty(gd_raw) && return nothing
    gd_obj = JSON.parse(gd_raw)

    # Extract player names & positions from playersTeamA / playersTeamB
    pmeta = Dict{Int, Tuple{String, String}}()
    for m in eachmatch(r"\"personId\":(\d+),\"firstName\":\"([^\"]*)\",\"lastName\":\"([^\"]*)\",\"uniformNumber\":\"[^\"]*\",\"isCaptain\":(?:true|false),\"position\":\"([^\"]*)\"", big_chunk)
        pid = parse(Int, m.captures[1])
        pmeta[pid] = (strip(m.captures[2] * " " * m.captures[3]), String(m.captures[4]))
    end
    # Also check fuller roster objects in case starter/sub list misses someone
    for m in eachmatch(r"\"personId\":(\d+),\"firstName\":\"([^\"]*)\",\"lastName\":\"([^\"]*)\",\"gender\":\"[^\"]*\",\"dateOfBirth\":\"[^\"]*\",\"uniformNumber\":\"[^\"]*\",\"uniformName\":\"[^\"]*\",\"position\":\"([^\"]*)\"", big_chunk)
        pid = parse(Int, m.captures[1])
        if !haskey(pmeta, pid)
            pmeta[pid] = (strip(m.captures[2] * " " * m.captures[3]), String(m.captures[4]))
        end
    end

    gid_m = match(r"/games/(\d+)-([A-Z]{3})-([A-Z]{3})", game_url)
    game_id = get(g_obj, "gameId", gid_m === nothing ? 0 : parse(Int, gid_m.captures[1]))
    teamA = get(g_obj, "teamA", Dict{String, Any}())
    teamB = get(g_obj, "teamB", Dict{String, Any}())
    codeA = String(get(teamA, "code", gid_m === nothing ? "" : gid_m.captures[2]))
    codeB = String(get(teamB, "code", gid_m === nothing ? "" : gid_m.captures[3]))
    nameA = String(get(teamA, "officialName", codeA))
    nameB = String(get(teamB, "officialName", codeB))
    orgA = get(teamA, "organisationId", codeA == "CHN" ? 39 : 0)
    orgB = get(teamB, "organisationId", codeB == "CHN" ? 39 : 0)

    is_chn_A = (codeA == "CHN" || orgA == 39)
    opp_code = is_chn_A ? codeB : codeA
    opp_name = is_chn_A ? nameB : nameA
    gdate_raw = String(get(g_obj, "gameDateTime", ""))
    gdate = length(gdate_raw) >= 10 ? gdate_raw[1:10] : gdate_raw

    teams_c = get(gd_obj, "c", Any[])
    length(teams_c) < 2 && return nothing

    chn_node = nothing
    opp_node = nothing
    for tc in teams_c
        tid_str = String(get(tc, "Id", ""))
        if tid_str == "T_39"
            chn_node = tc
        else
            opp_node = tc
        end
    end
    if chn_node === nothing
        chn_node = is_chn_A ? teams_c[1] : teams_c[2]
        opp_node = is_chn_A ? teams_c[2] : teams_c[1]
    end

    chn_score = Int(get(chn_node, "Score", 0))
    opp_score = Int(get(opp_node, "Score", 0))
    chn_stats = get(chn_node, "Stats", Dict{String, Any}())
    opp_stats = get(opp_node, "Stats", Dict{String, Any}())

    game_row = (
        game_id = Int(game_id),
        competition_slug = String(comp.slug),
        competition_name = String(comp.name),
        competition_tier = String(comp.tier),
        game_date = String(gdate),
        opponent_code = String(opp_code),
        opponent_name = String(opp_name),
        china_score = chn_score,
        opponent_score = opp_score,
        china_win = chn_score > opp_score,
        margin = chn_score - opp_score,
        china_fga = Int(get(chn_stats, "FGA", 0)),
        china_fta = Int(get(chn_stats, "FTA", 0)),
        china_orb = Int(get(chn_stats, "OR", 0)),
        china_tov = Int(get(chn_stats, "TO", 0)),
        opp_fga = Int(get(opp_stats, "FGA", 0)),
        opp_fta = Int(get(opp_stats, "FTA", 0)),
        opp_orb = Int(get(opp_stats, "OR", 0)),
        opp_tov = Int(get(opp_stats, "TO", 0)),
        is_completed = (chn_score > 0 || opp_score > 0),
    )

    box_rows = NamedTuple[]
    for child in get(chn_node, "Children", Any[])
        pid_str = String(get(child, "Id", ""))
        startswith(pid_str, "P_") || continue
        pid = tryparse(Int, pid_str[3:end])
        pid === nothing && continue
        st = get(child, "Stats", Dict{String, Any}())
        mins = _parse_fiba_minutes(String(get(st, "TP", "0:00")))
        has_played = Bool(get(st, "HasPlayed", mins > 0.0))
        pname, praw = get(pmeta, pid, ("Player_$pid", "UNK"))

        push!(
            box_rows,
            (
                game_id = Int(game_id),
                competition_slug = String(comp.slug),
                competition_name = String(comp.name),
                competition_tier = String(comp.tier),
                game_date = String(gdate),
                opponent_code = String(opp_code),
                person_id = pid,
                player_name = String(pname),
                position_raw = String(praw),
                starter = Bool(get(st, "Starter", false)),
                has_played = has_played,
                minutes = mins,
                pts = Int(get(st, "PTS", 0)),
                fgm = Int(get(st, "FGM", 0)),
                fga = Int(get(st, "FGA", 0)),
                fg2m = Int(get(st, "FG2M", 0)),
                fg2a = Int(get(st, "FG2A", 0)),
                fg3m = Int(get(st, "FG3M", 0)),
                fg3a = Int(get(st, "FG3A", 0)),
                ftm = Int(get(st, "FTM", 0)),
                fta = Int(get(st, "FTA", 0)),
                orb = Int(get(st, "OR", 0)),
                drb = Int(get(st, "DR", 0)),
                trb = Int(get(st, "REB", 0)),
                ast = Int(get(st, "AS", 0)),
                stl = Int(get(st, "ST", 0)),
                blk = Int(get(st, "BS", 0)),
                tov = Int(get(st, "TO", 0)),
                pf = Int(get(st, "PF", 0)),
                fd = Int(get(st, "FD", 0)),
                eff = Int(get(st, "EFF", 0)),
                plus_minus = Int(get(st, "PM", 0)),
            ),
        )
    end

    return (game = game_row, boxscores = box_rows)
end

"""
    validate_fiba_china_games(boxscores, games, rosters) -> Bool

Validate column presence and basic consistency of FIBA China game, boxscore, and roster DataFrames.
"""
function validate_fiba_china_games(
    boxscores::AbstractDataFrame,
    games::AbstractDataFrame,
    rosters::AbstractDataFrame,
)::Bool
    for c in REQUIRED_FIBA_BOX_COLS
        hasproperty(boxscores, c) || throw(ArgumentError("Missing FIBA boxscore column: $c"))
    end
    for c in REQUIRED_FIBA_GAME_COLS
        hasproperty(games, c) || throw(ArgumentError("Missing FIBA game column: $c"))
    end
    for c in REQUIRED_FIBA_ROSTER_COLS
        hasproperty(rosters, c) || throw(ArgumentError("Missing FIBA roster column: $c"))
    end
    nrow(games) > 0 || throw(ArgumentError("FIBA games DataFrame cannot be empty."))
    nrow(boxscores) > 0 || throw(ArgumentError("FIBA boxscores DataFrame cannot be empty."))
    return true
end

function save_fiba_china_games(
    box_path::AbstractString,
    games_path::AbstractString,
    rosters_path::AbstractString,
    boxscores::AbstractDataFrame,
    games::AbstractDataFrame,
    rosters::AbstractDataFrame,
)
    validate_fiba_china_games(boxscores, games, rosters)
    for (p, df) in ((box_path, boxscores), (games_path, games), (rosters_path, rosters))
        dir = dirname(abspath(p))
        isdir(dir) || mkpath(dir)
        Parquet2.writefile(p, _materialize_for_parquet(df))
    end
    return (String(box_path), String(games_path), String(rosters_path))
end

function load_fiba_china_games(
    box_path::AbstractString,
    games_path::AbstractString,
    rosters_path::AbstractString,
)::Tuple{DataFrame, DataFrame, DataFrame}
    for p in (box_path, games_path, rosters_path)
        isfile(p) || throw(ArgumentError("Missing FIBA Parquet file: $p"))
    end

    ds_b = Parquet2.Dataset(read(box_path))
    boxscores = DataFrame(ds_b; copycols = true)
    close(ds_b)

    ds_g = Parquet2.Dataset(read(games_path))
    games = DataFrame(ds_g; copycols = true)
    close(ds_g)

    ds_r = Parquet2.Dataset(read(rosters_path))
    rosters = DataFrame(ds_r; copycols = true)
    close(ds_r)

    for c in (:competition_slug, :competition_name, :competition_tier, :game_date, :opponent_code, :player_name, :position_raw)
        boxscores[!, c] = String.(coalesce.(boxscores[!, c], ""))
    end
    for c in (:game_id, :person_id, :pts, :fgm, :fga, :fg2m, :fg2a, :fg3m, :fg3a, :ftm, :fta, :orb, :drb, :trb, :ast, :stl, :blk, :tov, :pf, :fd, :eff, :plus_minus)
        boxscores[!, c] = Int.(coalesce.(boxscores[!, c], 0))
    end
    boxscores.starter = Bool.(coalesce.(boxscores.starter, false))
    boxscores.has_played = Bool.(coalesce.(boxscores.has_played, false))
    boxscores.minutes = Float64.(coalesce.(boxscores.minutes, 0.0))

    for c in (:competition_slug, :competition_name, :competition_tier, :game_date, :opponent_code, :opponent_name)
        games[!, c] = String.(coalesce.(games[!, c], ""))
    end
    for c in (:game_id, :china_score, :opponent_score, :margin, :china_fga, :china_fta, :china_orb, :china_tov, :opp_fga, :opp_fta, :opp_orb, :opp_tov)
        games[!, c] = Int.(coalesce.(games[!, c], 0))
    end
    games.china_win = Bool.(coalesce.(games.china_win, false))
    games.is_completed = Bool.(coalesce.(games.is_completed, false))

    for c in (:competition_slug, :competition_name, :competition_tier, :player_name, :position_raw, :date_of_birth, :club_name, :nationality)
        rosters[!, c] = String.(coalesce.(rosters[!, c], ""))
    end
    for c in (:person_id, :height_cm, :games_played)
        rosters[!, c] = Int.(coalesce.(rosters[!, c], 0))
    end
    rosters.is_on_final_roster = Bool.(coalesce.(rosters.is_on_final_roster, false))

    validate_fiba_china_games(boxscores, games, rosters)
    return (boxscores, games, rosters)
end

"""
    fetch_fiba_china_games(; competitions=DEFAULT_FIBA_CHINA_COMPETITIONS, cache_dir=default_cache_dir(), force=false, ...)

Fetch (or load from cache) official FIBA China game boxscores, game results, and tournament rosters
from `fiba.basketball` across all specified competitions.
"""
function fetch_fiba_china_games(;
    competitions = DEFAULT_FIBA_CHINA_COMPETITIONS,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    boxscores_parquet::Union{Nothing, AbstractString} = nothing,
    games_parquet::Union{Nothing, AbstractString} = nothing,
    rosters_parquet::Union{Nothing, AbstractString} = nothing,
)::Tuple{DataFrame, DataFrame, DataFrame}
    b_path = isnothing(boxscores_parquet) ? joinpath(cache_dir, "fiba_china_boxscores.parquet") : String(boxscores_parquet)
    g_path = isnothing(games_parquet) ? joinpath(cache_dir, "fiba_china_games.parquet") : String(games_parquet)
    r_path = isnothing(rosters_parquet) ? joinpath(cache_dir, "fiba_china_rosters.parquet") : String(rosters_parquet)

    if !force && isfile(b_path) && isfile(g_path) && isfile(r_path)
        return load_fiba_china_games(b_path, g_path, r_path)
    end

    all_roster_rows = NamedTuple[]
    all_game_rows = NamedTuple[]
    all_box_rows = NamedTuple[]
    seen_game_ids = Set{Int}()

    for comp in competitions
        @info "Fetching FIBA China roster & game links for $(comp.name)..."
        team_url = "https://www.fiba.basketball/en/events/$(comp.slug)/teams/china"
        t_html = _download_text(team_url; headers = FIBA_WEB_HEADERS, timeout = 25.0)
        r_recs = _parse_fiba_team_roster(t_html, comp)
        if isempty(r_recs)
            @warn "No roster entries parsed from $team_url"
            continue
        end

        for r in r_recs
            push!(
                all_roster_rows,
                (
                    competition_slug = r.competition_slug,
                    competition_name = r.competition_name,
                    competition_tier = r.competition_tier,
                    person_id = r.person_id,
                    player_name = r.player_name,
                    position_raw = r.position_raw,
                    date_of_birth = r.date_of_birth,
                    height_cm = r.height_cm,
                    club_name = r.club_name,
                    nationality = r.nationality,
                    games_played = r.games_played,
                    is_on_final_roster = r.is_on_final_roster,
                ),
            )
        end

        # Discover China's exact game URLs by querying top-capped roster players' event profile pages.
        # Sort by games_played desc; for Qualifiers (multi-window) check up to 8 diverse players
        # so every window is captured even if different squads played different windows.
        sorted_r = sort(r_recs; by = x -> x.games_played, rev = true)
        max_probe = comp.tier == "Qualifier" ? min(length(sorted_r), 24) : min(length(sorted_r), 5)
        comp_game_paths = Dict{Int, String}()

        for pr in sorted_r[1:max_probe]
            p_url = "https://www.fiba.basketball/en/events/$(comp.slug)/teams/china/$(pr._profile_slug)"
            try
                p_html = _download_text(p_url; headers = FIBA_WEB_HEADERS, timeout = 20.0, retries = 2)
                for m in eachmatch(r"(/en/(?:history|events)/[^\"'\\\s<]*games/(\d+)-([A-Z]{3})-([A-Z]{3}))", p_html)
                    gpath = String(m.captures[1])
                    gid = parse(Int, m.captures[2])
                    c1, c2 = String(m.captures[3]), String(m.captures[4])
                    (c1 == "CHN" || c2 == "CHN") || continue
                    comp_game_paths[gid] = gpath
                end
            catch e
                @warn "Failed probing FIBA player profile $p_url" exception = e
            end
            sleep(0.25)
        end

        @info "  Discovered $(length(comp_game_paths)) China games in $(comp.name)."
        for gid in sort(collect(keys(comp_game_paths)))
            gid in seen_game_ids && continue
            gpath = comp_game_paths[gid]
            g_url = "https://www.fiba.basketball" * gpath
            try
                g_html = _download_text(g_url; headers = FIBA_WEB_HEADERS, timeout = 25.0)
                parsed = _parse_fiba_game_page(g_html, g_url, comp)
                if parsed !== nothing && parsed.game.is_completed
                    push!(seen_game_ids, gid)
                    push!(all_game_rows, parsed.game)
                    append!(all_box_rows, parsed.boxscores)
                end
            catch e
                @warn "Failed parsing FIBA game $g_url" exception = e
            end
            sleep(0.25)
        end
    end

    boxscores = DataFrame(all_box_rows)
    games = DataFrame(all_game_rows)
    rosters = DataFrame(all_roster_rows)
    save_fiba_china_games(b_path, g_path, r_path, boxscores, games, rosters)
    return (boxscores, games, rosters)
end

"""
    simulate_nationalteam_data(; seed=2026, n_seasons=5, n_domestic_per_season=120)

Generate deterministic, realistic synthetic CBA + FIBA China datasets matching exact production
schemas for fast offline unit testing.
"""
function simulate_nationalteam_data(;
    seed::Int = 2026,
    n_seasons::Int = 8,
    n_domestic_per_season::Int = 120,
)
    rng = MersenneTwister(seed)
    base_seasons = collect((2026 - n_seasons + 1):2026)

    teams_meta = [
        ("liaoning-flying-leopards", "Liaoning Flying Leopards"),
        ("guangdong-southern-tigers", "Guangdong Southern Tigers"),
        ("zhejiang-guangsha-lions", "Zhejiang Guangsha Lions"),
        ("zhejiang-golden-bulls", "Zhejiang Golden Bulls"),
        ("xinjiang-flying-tigers", "Xinjiang Flying Tigers"),
        ("shanghai-sharks", "Shanghai Sharks"),
        ("beijing-ducks", "Beijing Ducks"),
        ("shanxi-loongs", "Shanxi Loongs"),
        ("shenzhen-leopards", "Shenzhen Leopards"),
        ("guangzhou-loong-lions", "Guangzhou Loong Lions"),
    ]

    pos_choices = ["PG", "SG", "SF", "PF", "C"]
    pos_groups = Dict("PG" => "Guard", "SG" => "Guard", "SF" => "Forward", "PF" => "Forward", "C" => "Center")

    # Create persistent domestic players with latent true talent & true FIBA translation
    n_players = n_domestic_per_season
    p_slugs = ["dom-player-$(lpad(i, 3, '0'))" for i in 1:n_players]
    p_names = ["Player $(lpad(i, 3, '0'))" for i in 1:n_players]
    p_pos = [pos_choices[mod1(i, 5)] for i in 1:n_players]
    p_team_idx = [mod1(i, length(teams_meta)) for i in 1:n_players]
    p_birth = [rand(rng, 1993:2004) for _ in 1:n_players]
    p_latent = randn(rng, n_players)

    # Also add 20 foreign imports and 4 TPE players
    imp_slugs = ["import-player-$(lpad(i, 2, '0'))" for i in 1:20]
    tpe_slugs = ["tpe-player-$(lpad(i, 2, '0'))" for i in 1:4]

    bio_rows = NamedTuple[]
    for i in 1:n_players
        pg = pos_groups[p_pos[i]]
        ht = pg == "Guard" ? rand(rng, 185:195) : pg == "Forward" ? rand(rng, 198:207) : rand(rng, 208:218)
        push!(
            bio_rows,
            (
                player_slug = p_slugs[i],
                player_name = p_names[i],
                cn_name = p_names[i],
                position_raw = p_pos[i],
                position_group = pg,
                height_cm = ht,
                weight_kg = ht - 105,
                birth_year = p_birth[i],
                birth_country = "CHN",
                has_us_pro_links = false,
            ),
        )
    end
    for (j, sl) in enumerate(imp_slugs)
        push!(
            bio_rows,
            (
                player_slug = sl,
                player_name = "Import $(j)",
                cn_name = "外援 $(j)",
                position_raw = pos_choices[mod1(j, 5)],
                position_group = pos_groups[pos_choices[mod1(j, 5)]],
                height_cm = 198,
                weight_kg = 98,
                birth_year = 1995,
                birth_country = "USA",
                has_us_pro_links = true,
            ),
        )
    end
    for (j, sl) in enumerate(tpe_slugs)
        push!(
            bio_rows,
            (
                player_slug = sl,
                player_name = "TPE Star $(j)",
                cn_name = "省队球员 $(j)",
                position_raw = "PG",
                position_group = "Guard",
                height_cm = 186,
                weight_kg = 84,
                birth_year = 1996,
                birth_country = "TPE",
                has_us_pro_links = false,
            ),
        )
    end
    cba_bios = DataFrame(bio_rows)

    cba_player_rows = NamedTuple[]
    cba_team_rows = NamedTuple[]

    for yr in base_seasons
        team_acc = Dict(i => Dict("fga" => 0, "fta" => 0, "orb" => 0, "drb" => 0, "ast" => 0, "stl" => 0, "blk" => 0, "tov" => 0, "pf" => 0, "pts" => 0, "fgm" => 0, "fg3m" => 0, "fg3a" => 0, "ftm" => 0) for i in 1:length(teams_meta))

        for i in 1:n_players
            t_idx = p_team_idx[i]
            tslug, tname = teams_meta[t_idx]
            g = rand(rng, 22:46)
            mp = clamp(g * (16.0 + 5.5 * p_latent[i] + 3.0 * randn(rng)), 180.0, g * 38.0)
            rate = clamp(0.45 + 0.14 * p_latent[i] + 0.05 * randn(rng), 0.15, 0.95)
            fga = max(10, round(Int, mp * (0.28 + 0.12 * rate)))
            fg3_share = pos_groups[p_pos[i]] == "Center" ? 0.12 : 0.38
            fg3a = round(Int, fga * fg3_share)
            fg2a = fga - fg3a
            fg2m = rand(rng, Binomial(fg2a, clamp(0.47 + 0.05 * p_latent[i], 0.32, 0.68)))
            fg3m = rand(rng, Binomial(fg3a, clamp(0.32 + 0.035 * p_latent[i], 0.20, 0.45)))
            fgm = fg2m + fg3m
            fta = max(2, round(Int, fga * (0.24 + 0.06 * rate)))
            ftm = rand(rng, Binomial(fta, clamp(0.73 + 0.04 * p_latent[i], 0.55, 0.90)))
            pts = 2 * fg2m + 3 * fg3m + ftm
            orb = round(Int, mp * (pos_groups[p_pos[i]] == "Center" ? 0.08 : 0.03) * (0.8 + 0.4 * rand(rng)))
            drb = round(Int, mp * (pos_groups[p_pos[i]] == "Center" ? 0.18 : 0.09) * (0.8 + 0.4 * rand(rng)))
            trb = orb + drb
            ast = round(Int, mp * (pos_groups[p_pos[i]] == "Guard" ? 0.15 : 0.06) * clamp(0.7 + 0.3 * rate, 0.3, 1.6))
            stl = round(Int, mp * 0.03 * (0.6 + 0.8 * rand(rng)))
            blk = round(Int, mp * (pos_groups[p_pos[i]] == "Center" ? 0.045 : 0.01) * (0.6 + 0.8 * rand(rng)))
            tov = round(Int, mp * 0.055 * (0.7 + 0.6 * rand(rng)))
            pf = round(Int, mp * 0.075)

            push!(
                cba_player_rows,
                (
                    season = yr,
                    player_slug = p_slugs[i],
                    player_name = p_names[i],
                    team_name = tname,
                    team_slug = tslug,
                    games = g,
                    minutes = round(mp; digits = 1),
                    fgm = fgm,
                    fga = fga,
                    fg3m = fg3m,
                    fg3a = fg3a,
                    fg2m = fg2m,
                    fg2a = fg2a,
                    ftm = ftm,
                    fta = fta,
                    orb = orb,
                    drb = drb,
                    trb = trb,
                    ast = ast,
                    stl = stl,
                    blk = blk,
                    tov = tov,
                    pf = pf,
                    points = pts,
                ),
            )

            ta = team_acc[t_idx]
            ta["fga"] += fga; ta["fta"] += fta; ta["orb"] += orb; ta["drb"] += drb
            ta["ast"] += ast; ta["stl"] += stl; ta["blk"] += blk; ta["tov"] += tov
            ta["pf"] += pf; ta["pts"] += pts; ta["fgm"] += fgm; ta["fg3m"] += fg3m
            ta["fg3a"] += fg3a; ta["ftm"] += ftm
        end

        # Add 2 foreign imports per team so team_import_usg_share is realistic (~35-45%)
        for (j, sl) in enumerate(imp_slugs)
            t_idx = mod1(j, length(teams_meta))
            tslug, tname = teams_meta[t_idx]
            g = 40
            mp = 1280.0
            fga = 680; fg3a = 240; fg2a = 440; fg2m = 235; fg3m = 86; fgm = 321; fta = 220; ftm = 178
            pts = 2 * fg2m + 3 * fg3m + ftm
            push!(
                cba_player_rows,
                (
                    season = yr,
                    player_slug = sl,
                    player_name = "Import $(j)",
                    team_name = tname,
                    team_slug = tslug,
                    games = g,
                    minutes = mp,
                    fgm = fgm,
                    fga = fga,
                    fg3m = fg3m,
                    fg3a = fg3a,
                    fg2m = fg2m,
                    fg2a = fg2a,
                    ftm = ftm,
                    fta = fta,
                    orb = 60,
                    drb = 220,
                    trb = 280,
                    ast = 210,
                    stl = 52,
                    blk = 20,
                    tov = 115,
                    pf = 85,
                    points = pts,
                ),
            )
            ta = team_acc[t_idx]
            ta["fga"] += fga; ta["fta"] += fta; ta["orb"] += 60; ta["drb"] += 220
            ta["ast"] += 210; ta["stl"] += 52; ta["blk"] += 20; ta["tov"] += 115
            ta["pf"] += 85; ta["pts"] += pts; ta["fgm"] += fgm; ta["fg3m"] += fg3m
            ta["fg3a"] += fg3a; ta["ftm"] += ftm
        end

        # Add TPE players so exclusion logic is exercised
        for (j, sl) in enumerate(tpe_slugs)
            t_idx = mod1(j + 5, length(teams_meta))
            tslug, tname = teams_meta[t_idx]
            push!(
                cba_player_rows,
                (
                    season = yr,
                    player_slug = sl,
                    player_name = "TPE Star $(j)",
                    team_name = tname,
                    team_slug = tslug,
                    games = 42,
                    minutes = 1400.0,
                    fgm = 260,
                    fga = 560,
                    fg3m = 90,
                    fg3a = 240,
                    fg2m = 170,
                    fg2a = 320,
                    ftm = 110,
                    fta = 135,
                    orb = 25,
                    drb = 120,
                    trb = 145,
                    ast = 260,
                    stl = 60,
                    blk = 6,
                    tov = 95,
                    pf = 90,
                    points = 720,
                ),
            )
        end

        for t_idx in 1:length(teams_meta)
            tslug, tname = teams_meta[t_idx]
            ta = team_acc[t_idx]
            w = clamp(34 - 2 * (t_idx - 1) + rand(rng, -3:3), 10, 42)
            l = 46 - w
            push!(
                cba_team_rows,
                (
                    season = yr,
                    team_name = tname,
                    team_slug = tslug,
                    games = 46,
                    wins = w,
                    losses = l,
                    win_pct = w / 46.0,
                    playoff_wins = w >= 24 ? rand(rng, 2:10) : 0,
                    playoff_losses = w >= 24 ? 4 : 0,
                    fgm = ta["fgm"],
                    fga = ta["fga"],
                    fg3m = ta["fg3m"],
                    fg3a = ta["fg3a"],
                    ftm = ta["ftm"],
                    fta = ta["fta"],
                    orb = ta["orb"],
                    drb = ta["drb"],
                    trb = ta["orb"] + ta["drb"],
                    ast = ta["ast"],
                    stl = ta["stl"],
                    blk = ta["blk"],
                    tov = ta["tov"],
                    pf = ta["pf"],
                    points = ta["pts"],
                ),
            )
        end
    end

    # Build synthetic FIBA competitions aligned with DEFAULT_FIBA_CHINA_COMPETITIONS subset
    comps = [
        (slug = "fiba-basketball-world-cup-9472", name = "2019 FIBA World Cup", tier = "World", date = "2019-09-02", opps = [("CIV", "Cote d'Ivoire"), ("POL", "Poland"), ("VEN", "Venezuela"), ("KOR", "Korea"), ("NGR", "Nigeria")]),
        (slug = "fiba-asia-cup-9554", name = "2022 FIBA Asia Cup", tier = "Asia", date = "2022-07-14", opps = [("KOR", "Korea"), ("BRN", "Bahrain"), ("TPE", "Chinese Taipei"), ("INA", "Indonesia"), ("LBN", "Lebanon")]),
        (slug = "fiba-basketball-world-cup-208182", name = "2023 FIBA World Cup", tier = "World", date = "2023-08-26", opps = [("SRB", "Serbia"), ("SSD", "South Sudan"), ("PUR", "Puerto Rico"), ("ANG", "Angola"), ("PHI", "Philippines")]),
        (slug = "fiba-asiacup-2025-qualifiers", name = "2025 FIBA Asia Cup Qualifiers", tier = "Qualifier", date = "2024-11-21", opps = [("MGL", "Mongolia"), ("JPN", "Japan"), ("GUM", "Guam"), ("JPN", "Japan")]),
        (slug = "fiba-asiacup-2025", name = "2025 FIBA Asia Cup", tier = "Asia", date = "2025-08-05", opps = [("KSA", "Saudi Arabia"), ("IND", "India"), ("JOR", "Jordan"), ("KOR", "Korea"), ("NZL", "New Zealand"), ("AUS", "Australia")]),
    ]

    # Select 12 players per event: top 8 by latent + 4 powerhouse/veteran reaches, plus 1 naturalized non-CBA player
    sorted_idx = sortperm(p_latent; rev = true)
    fiba_roster_rows = NamedTuple[]
    fiba_game_rows = NamedTuple[]
    fiba_box_rows = NamedTuple[]
    gid_counter = 90000

    for comp in comps
        sel_idx = vcat(sorted_idx[1:8], [i for i in 1:n_players if p_team_idx[i] <= 3 && !(i in sorted_idx[1:8])][1:4])
        for idx in sel_idx
            pid = 200000 + idx
            push!(
                fiba_roster_rows,
                (
                    competition_slug = comp.slug,
                    competition_name = comp.name,
                    competition_tier = comp.tier,
                    person_id = pid,
                    player_name = p_names[idx],
                    position_raw = p_pos[idx],
                    date_of_birth = "$(p_birth[idx])-05-15",
                    height_cm = 198,
                    club_name = teams_meta[p_team_idx[idx]][2],
                    nationality = "CHN",
                    games_played = length(comp.opps),
                    is_on_final_roster = true,
                ),
            )
        end
        # Non-CBA naturalized / overseas player
        push!(
            fiba_roster_rows,
            (
                competition_slug = comp.slug,
                competition_name = comp.name,
                competition_tier = comp.tier,
                person_id = 173710,
                player_name = "Kaier Li",
                position_raw = "SF",
                date_of_birth = "1993-09-20",
                height_cm = 206,
                club_name = "Minnesota Timberwolves",
                nationality = "CHN",
                games_played = length(comp.opps),
                is_on_final_roster = true,
            ),
        )

        for (ocode, oname) in comp.opps
            gid_counter += 1
            tier_shift = ocode in ("SRB", "AUS", "POL", "NZL") ? -7 : (ocode in ("MGL", "GUM", "IND", "BRN") ? 18 : 2)
            chn_sc = 74 + round(Int, 0.5 * tier_shift + 5 * randn(rng))
            opp_sc = 74 - round(Int, 0.5 * tier_shift + 5 * randn(rng))
            push!(
                fiba_game_rows,
                (
                    game_id = gid_counter,
                    competition_slug = comp.slug,
                    competition_name = comp.name,
                    competition_tier = comp.tier,
                    game_date = comp.date,
                    opponent_code = ocode,
                    opponent_name = oname,
                    china_score = max(55, chn_sc),
                    opponent_score = max(50, opp_sc),
                    china_win = chn_sc > opp_sc,
                    margin = chn_sc - opp_sc,
                    china_fga = 62,
                    china_fta = 20,
                    china_orb = 10,
                    china_tov = 13,
                    opp_fga = 64,
                    opp_fta = 18,
                    opp_orb = 10,
                    opp_tov = 12,
                    is_completed = true,
                ),
            )

            all_pids = vcat([(200000 + idx, p_names[idx], p_pos[idx], p_latent[idx]) for idx in sel_idx], [(173710, "Kaier Li", "SF", 1.2)])
            for (k, (pid, nm, pr, lat)) in enumerate(all_pids)
                mins = k <= 5 ? 24.0 + 4.0 * rand(rng) : 11.0 + 5.0 * rand(rng)
                opp_penalty = ocode in ("SRB", "AUS", "POL") ? -0.25 : (ocode in ("MGL", "GUM", "IND") ? 0.35 : 0.0)
                fga = max(1, round(Int, mins * (0.28 + 0.06 * lat)))
                fg3a = pr == "C" ? 1 : round(Int, 0.4 * fga)
                fg2a = max(0, fga - fg3a)
                fg2m = rand(rng, Binomial(fg2a, clamp(0.48 + 0.07 * lat + 0.15 * opp_penalty, 0.25, 0.75)))
                fg3m = rand(rng, Binomial(fg3a, clamp(0.32 + 0.04 * lat + 0.10 * opp_penalty, 0.15, 0.50)))
                fgm = fg2m + fg3m
                fta = rand(rng, 0:5)
                ftm = rand(rng, Binomial(fta, 0.74))
                pts = 2 * fg2m + 3 * fg3m + ftm
                reb = max(0, round(Int, mins * (pr == "C" ? 0.26 : 0.12) + randn(rng)))
                orb = round(Int, 0.3 * reb)
                drb = reb - orb
                ast = max(0, round(Int, mins * (pr == "PG" ? 0.16 : 0.06) + randn(rng)))
                stl = rand(rng, 0:2)
                blk = pr == "C" ? rand(rng, 0:2) : 0
                tov = max(0, round(Int, mins * 0.07 - 0.3 * opp_penalty + randn(rng)))
                eff = pts + reb + ast + stl + blk - (fga - fgm) - (fta - ftm) - tov

                push!(
                    fiba_box_rows,
                    (
                        game_id = gid_counter,
                        competition_slug = comp.slug,
                        competition_name = comp.name,
                        competition_tier = comp.tier,
                        game_date = comp.date,
                        opponent_code = ocode,
                        person_id = pid,
                        player_name = nm,
                        position_raw = pr,
                        starter = k <= 5,
                        has_played = true,
                        minutes = round(mins; digits = 2),
                        pts = pts,
                        fgm = fgm,
                        fga = fga,
                        fg2m = fg2m,
                        fg2a = fg2a,
                        fg3m = fg3m,
                        fg3a = fg3a,
                        ftm = ftm,
                        fta = fta,
                        orb = orb,
                        drb = drb,
                        trb = reb,
                        ast = ast,
                        stl = stl,
                        blk = blk,
                        tov = tov,
                        pf = rand(rng, 1:4),
                        fd = rand(rng, 0:4),
                        eff = eff,
                        plus_minus = round(Int, 0.5 * tier_shift + 4.0 * lat + 3.0 * randn(rng)),
                    ),
                )
            end
        end
    end

    return (
        cba_players = DataFrame(cba_player_rows),
        cba_teams = DataFrame(cba_team_rows),
        cba_bios = cba_bios,
        fiba_boxscores = DataFrame(fiba_box_rows),
        fiba_games = DataFrame(fiba_game_rows),
        fiba_rosters = DataFrame(fiba_roster_rows),
    )
end
