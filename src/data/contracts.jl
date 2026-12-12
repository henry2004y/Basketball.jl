# Topic-agnostic NBA player contract & salary cap ingestion (Basketball-Reference)

const NBA_SALARY_CAP_2027 = 164_961_000.0

const BREF_CONTRACTS_URL = "https://www.basketball-reference.com/contracts/players.html"

const BREF_CONTRACTS_HEADERS = [
    "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept" => "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language" => "en-US,en;q=0.9",
]

const DIACRITIC_FOLD = Dict{Char, Char}(
    'á' => 'a', 'à' => 'a', 'â' => 'a', 'ä' => 'a', 'ã' => 'a', 'å' => 'a', 'ā' => 'a',
    'ć' => 'c', 'č' => 'c', 'ç' => 'c',
    'ď' => 'd', 'đ' => 'd',
    'é' => 'e', 'è' => 'e', 'ê' => 'e', 'ë' => 'e', 'ě' => 'e', 'ē' => 'e',
    'ğ' => 'g',
    'í' => 'i', 'ì' => 'i', 'î' => 'i', 'ï' => 'i', 'ī' => 'i', 'ı' => 'i',
    'ł' => 'l',
    'ñ' => 'n', 'ń' => 'n', 'ň' => 'n',
    'ó' => 'o', 'ò' => 'o', 'ô' => 'o', 'ö' => 'o', 'õ' => 'o', 'ø' => 'o', 'ō' => 'o',
    'ř' => 'r',
    'ś' => 's', 'š' => 's', 'ş' => 's',
    'ť' => 't',
    'ú' => 'u', 'ù' => 'u', 'û' => 'u', 'ü' => 'u', 'ū' => 'u',
    'ý' => 'y', 'ÿ' => 'y',
    'ź' => 'z', 'ž' => 'z', 'ż' => 'z',
)

"""
    normalize_player_name(name::AbstractString) -> String

Normalize a player's full name to a lowercase ASCII key (transliterating diacritics and
stripping generational suffixes such as `Jr.`, `Sr.`, `II`, `III`, `IV`) for reliable
cross-source joins between NBA Stats and Basketball-Reference contracts.
"""
function normalize_player_name(name::AbstractString)::String
    s = lowercase(strip(String(name)))
    isempty(s) && return ""
    buf = IOBuffer()
    for c in s
        write(buf, get(DIACRITIC_FOLD, c, c))
    end
    ascii_str = String(take!(buf))
    ascii_str = replace(ascii_str, r"\b(jr|sr|ii|iii|iv|v)\b\.?" => " ")
    return replace(ascii_str, r"[^a-z0-9]" => "")
end

function _parse_bref_contracts_html(html::AbstractString; season::Int = 2027, cap_usd::Float64 = NBA_SALARY_CAP_2027)::DataFrame
    m = match(r"<table[^>]*id=\"player-contracts\"[^>]*>(.*?)</table>"s, html)
    isnothing(m) && throw(ErrorException("Could not locate <table id=\"player-contracts\"> in Basketball-Reference HTML."))
    tbl = m.captures[1]

    bref_ids = String[]
    names = String[]
    teams = String[]
    y1s = Float64[]
    y2s = Float64[]
    gtds = Float64[]
    y2_opts = String[]

    for tr in eachmatch(r"<tr[^>]*>(.*?)</tr>"s, tbl)
        row = tr.captures[1]
        occursin("data-stat=\"ranker\"", row) || continue
        occursin("data-append-csv=\"", row) || continue

        mb = match(r"data-append-csv=\"([^\"]+)\"", row)
        mp = match(r"data-stat=\"player\"[^>]*>.*?<a[^>]*>([^<]+)</a>", row)
        mt = match(r"data-stat=\"team_id\"[^>]*>(?:<a[^>]*>)?([^<]*)", row)
        my1 = match(r"data-stat=\"y1\"[^>]*csk=\"(\d+)\"", row)
        my2_tag = match(r"<td([^>]*)data-stat=\"y2\"([^>]*)>", row)
        my2_csk = match(r"data-stat=\"y2\"[^>]*csk=\"(\d+)\"", row)
        mgtd = match(r"data-stat=\"remain_gtd\"[^>]*csk=\"(\d+)\"", row)

        (isnothing(mb) || isnothing(mp) || isnothing(my1)) && continue

        y1_val = parse(Float64, my1.captures[1])
        y2_val = isnothing(my2_csk) ? 0.0 : parse(Float64, my2_csk.captures[1])
        gtd_val = isnothing(mgtd) ? 0.0 : parse(Float64, mgtd.captures[1])

        opt_str = "none"
        if !isnothing(my2_tag)
            attr = lowercase(my2_tag.captures[1] * " " * my2_tag.captures[2])
            if occursin("salary-pl", attr)
                opt_str = "player"
            elseif occursin("salary-tm", attr)
                opt_str = "team"
            end
        end

        push!(bref_ids, strip(mb.captures[1]))
        push!(names, _strip_html(mp.captures[1]))
        push!(teams, isnothing(mt) ? "" : strip(mt.captures[1]))
        push!(y1s, y1_val)
        push!(y2s, y2_val)
        push!(gtds, gtd_val)
        push!(y2_opts, opt_str)
    end

    isempty(bref_ids) && throw(ErrorException("Parsed 0 contract rows from Basketball-Reference contracts table."))

    raw = DataFrame(
        bref_id = bref_ids,
        player_name = names,
        team_abbreviation = teams,
        salary_y1 = y1s,
        salary_y2 = y2s,
        guaranteed = gtds,
        y2_option = y2_opts,
    )

    # Deduplicate multi-team / waived dead-cap lines by bref_id:
    # sum cap hits across stints and keep the team with largest current-year salary.
    sort!(raw, [:bref_id, :salary_y1]; rev = [false, true])
    agg = combine(groupby(raw, :bref_id)) do sdf
        idx_max = argmax(sdf.salary_y1)
        tm = ""
        for t in sdf.team_abbreviation
            if !isempty(t)
                tm = t
                break
            end
        end
        (
            player_name = sdf.player_name[idx_max],
            team_abbreviation = isempty(sdf.team_abbreviation[idx_max]) ? tm : sdf.team_abbreviation[idx_max],
            salary_y1 = sum(sdf.salary_y1),
            salary_y2 = sum(sdf.salary_y2),
            guaranteed = sum(sdf.guaranteed),
            y2_option = sdf.y2_option[idx_max],
        )
    end

    agg.season = fill(season, nrow(agg))
    agg.name_key = String[normalize_player_name(n) for n in agg.player_name]
    agg.cap_pct = Float64[s / cap_usd for s in agg.salary_y1]
    sort!(agg, :salary_y1; rev = true)
    return select(
        agg,
        :season,
        :bref_id,
        :player_name,
        :name_key,
        :team_abbreviation,
        :salary_y1,
        :salary_y2,
        :guaranteed,
        :y2_option,
        :cap_pct,
    )
end

"""
    validate_nba_contracts(df::AbstractDataFrame) -> Bool

Validate schema and sanity of a parsed NBA contracts DataFrame.
"""
function validate_nba_contracts(df::AbstractDataFrame)::Bool
    req = (:season, :bref_id, :player_name, :name_key, :team_abbreviation, :salary_y1, :salary_y2, :guaranteed, :y2_option, :cap_pct)
    for col in req
        hasproperty(df, col) || throw(ArgumentError("Missing required contracts column :$col"))
    end
    nrow(df) > 0 || throw(ArgumentError("Contracts DataFrame cannot be empty"))
    any(s -> s < 0.0 || isnan(s), df.salary_y1) && throw(ArgumentError("Contracts DataFrame contains negative or NaN salary_y1"))
    return true
end

"""
    save_nba_contracts(path::AbstractString, df::AbstractDataFrame) -> String

Persist an NBA contracts DataFrame as Parquet.
"""
function save_nba_contracts(path::AbstractString, df::AbstractDataFrame)::String
    validate_nba_contracts(df)
    mkpath(dirname(path))
    Parquet2.writefile(path, _materialize_for_parquet(df))
    return String(path)
end

"""
    load_nba_contracts(path::AbstractString) -> DataFrame

Load an NBA contracts Parquet file into memory (avoiding Windows mmap locks) and tighten column types.
"""
function load_nba_contracts(path::AbstractString)::DataFrame
    isfile(path) || throw(ArgumentError("Contracts Parquet file not found: $path"))
    df = _read_parquet_mem(path)
    _tighten_tracking_types!(
        df,
        (:bref_id, :player_name, :name_key, :team_abbreviation, :y2_option),
        (:season,),
        (:salary_y1, :salary_y2, :guaranteed, :cap_pct),
    )
    validate_nba_contracts(df)
    return df
end

"""
    fetch_nba_contracts(; season=2027, cache_dir=default_cache_dir(), force=false, csv_path=nothing) -> DataFrame

Fetch active NBA player contracts (defaulting to Basketball-Reference's 2026–27 contracts
table under the `NBA_SALARY_CAP_2027` salary cap) and cache them locally as Parquet.
"""
function fetch_nba_contracts(;
    season::Int = 2027,
    cache_dir::AbstractString = default_cache_dir(),
    force::Bool = false,
    csv_path::Union{Nothing, AbstractString} = nothing,
    cap_usd::Float64 = NBA_SALARY_CAP_2027,
)::DataFrame
    if !isnothing(csv_path)
        isfile(csv_path) || throw(ArgumentError("Contracts CSV override not found: $csv_path"))
        raw = CSV.read(csv_path, DataFrame)
        df = copy(raw)
        if !hasproperty(df, :season)
            df.season = fill(season, nrow(df))
        end
        if !hasproperty(df, :bref_id)
            df.bref_id = String["csv_$(i)" for i in 1:nrow(df)]
        end
        if !hasproperty(df, :name_key)
            df.name_key = String[normalize_player_name(string(coalesce(n, ""))) for n in df.player_name]
        end
        if !hasproperty(df, :team_abbreviation)
            df.team_abbreviation = fill("", nrow(df))
        end
        if !hasproperty(df, :salary_y2)
            df.salary_y2 = zeros(Float64, nrow(df))
        end
        if !hasproperty(df, :guaranteed)
            df.guaranteed = Float64[_safe_float(v) for v in df.salary_y1]
        end
        if !hasproperty(df, :y2_option)
            df.y2_option = fill("none", nrow(df))
        end
        if !hasproperty(df, :cap_pct)
            df.cap_pct = Float64[_safe_float(v) / cap_usd for v in df.salary_y1]
        end
        _tighten_tracking_types!(
            df,
            (:bref_id, :player_name, :name_key, :team_abbreviation, :y2_option),
            (:season,),
            (:salary_y1, :salary_y2, :guaranteed, :cap_pct),
        )
        validate_nba_contracts(df)
        return df
    end

    mkpath(cache_dir)
    cache_path = joinpath(cache_dir, "nba_contracts_$(season).parquet")
    if isfile(cache_path) && !force
        return load_nba_contracts(cache_path)
    end

    @info "Fetching NBA contracts from Basketball-Reference..." url = BREF_CONTRACTS_URL
    html = _download_text(BREF_CONTRACTS_URL; headers = BREF_CONTRACTS_HEADERS, timeout = 30.0)
    df = _parse_bref_contracts_html(html; season = season, cap_usd = cap_usd)
    save_nba_contracts(cache_path, df)
    return df
end
