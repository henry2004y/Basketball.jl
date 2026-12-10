# Auditable player crosswalk, CBA-FIBA name matching, non-PRC exclusions,
# opponent strength tiers, competition-season mapping, and injury/unavailability registry.

"""
    normalize_pinyin_key(name::AbstractString) -> String

Normalize a Romanized basketball name by lowercasing, stripping punctuation/hyphens,
and sorting whitespace-separated tokens so `"Guo Ailun"` and `"Ailun Guo"` share one key.
"""
function normalize_pinyin_key(name::AbstractString)::String
    s = lowercase(strip(String(name)))
    s = replace(s, r"[-'`.,]+" => " ")
    s = replace(s, r"[^a-z0-9\s]" => " ")
    toks = sort!(filter(!isempty, split(s)))
    return join(toks, " ")
end

"""
    POWERHOUSE_CLUB_SLUGS

Traditional CBA powerhouse clubs frequently cited in fan debates around national-team
selection inertia (Guangdong, Liaoning, Zhejiang Guangsha, Zhejiang Golden Bulls, Xinjiang).
"""
const POWERHOUSE_CLUB_SLUGS = Set([
    "guangdong-southern-tigers",
    "liaoning-flying-leopards",
    "zhejiang-guangsha-lions",
    "zhejiang-lions",
    "zhejiang-golden-bulls",
    "xinjiang-flying-tigers",
])

"""
    NON_PRC_PLAYER_SLUGS

Known Chinese Taipei (TPE), Hong Kong (HKG), and Macao (MAC) players in the CBA whose
names appear Romanized like mainland Chinese names but who are ineligible for Team China.
"""
const NON_PRC_PLAYER_SLUGS = Set([
    "ying-chun-chen",
    "ting-chien-lin",
    "cheng-liu",
    "longmao-hu",
    "yi-hsiang-chou",
    "benson-lin",
    "ching-min-yang",
    "chih-chieh-lin",
    "lei-tien",
    "hsueh-lin-lee",
    "wen-ting-tseng",
    "wei-ju-chen",
    "chien-hao-chen",
    "shao-chieh-wu",
    "chun-hsiang-lu",
    "tsung-hsien-chang",
    "yi-ting-hsieh",
    "yu-wei-chen",
    "kai-lin-ma",
    "kobe-wu",
    "david-lin",
    "chi-wei-lin",
    "lin-ting-chien",
    "chen-ying-chun",
    "liu-cheng",
    "chou-yi-hsiang",
])

const NON_PRC_PINYIN_KEYS = Set([
    "chen ying chun",
    "chun ying chen",
    "chien lin ting",
    "cheng liu",
    "hu longmao",
    "chou hsiang yi",
    "benson lin",
    "ching min yang",
    "chih chieh lin",
    "lei tien",
    "hsueh lin lee",
    "tseng ting wen",
    "chen ju wei",
    "chen hao chien",
    "chieh shao wu",
    "chun hsiang lu",
    "hsien tsung chang",
    "hsieh ting yi",
    "chen wei yu",
    "chi lin wei",
])

"""
    TEAM_NAME_ALIASES

Canonicalize minor Basketball-Reference CBA club name changes across 2019–2026.
"""
const TEAM_NAME_ALIASES = Dict{String, String}(
    "zhejiang-lions" => "zhejiang-guangsha-lions",
    "jiangsu-tongxi" => "nanjing-monkey-kings",
    "nanjing-tongxi-monkey-kings" => "nanjing-monkey-kings",
    "beijing-royal-fighters" => "beijing-ducks",
    "beikong-fly-dragons" => "beijing-royal-fighters",
    "bayi-rockets" => "bayi-fubang-rockets",
    "qingdao-eagles" => "qingdao-double-star-eagles",
)

function canonical_team_slug(slug::AbstractString)::String
    s = lowercase(strip(String(slug)))
    return get(TEAM_NAME_ALIASES, s, s)
end

function is_powerhouse_club(team_slug::AbstractString, team_name::AbstractString = "")::Bool
    cs = canonical_team_slug(team_slug)
    cs in POWERHOUSE_CLUB_SLUGS && return true
    low = lowercase(team_name)
    return occursin("guangdong", low) ||
           occursin("liaoning", low) ||
           occursin("guangsha", low) ||
           occursin("zhejiang", low) ||
           occursin("xinjiang", low)
end

const CHN_FIBA_RANK_REF = 29

"""
    OPPONENT_META

FIBA opponent metadata mapping 3-letter FIBA country codes to
`(name_zh, name_en, region, fiba_rank, opponent_tier)`.
"""
const OPPONENT_META = Dict{String, NamedTuple{(:name_zh, :name_en, :region, :fiba_rank, :tier), Tuple{String, String, String, Int, String}}}(
    # Tier 1: World / Oceania / Olympic-level contenders
    "SRB" => (name_zh = "塞尔维亚", name_en = "Serbia", region = "Europe", fiba_rank = 4, tier = "Tier 1: World / Oceania"),
    "CAN" => (name_zh = "加拿大", name_en = "Canada", region = "Americas", fiba_rank = 6, tier = "Tier 1: World / Oceania"),
    "AUS" => (name_zh = "澳大利亚", name_en = "Australia", region = "Oceania", fiba_rank = 7, tier = "Tier 1: World / Oceania"),
    "GRE" => (name_zh = "希腊", name_en = "Greece", region = "Europe", fiba_rank = 13, tier = "Tier 1: World / Oceania"),
    "POL" => (name_zh = "波兰", name_en = "Poland", region = "Europe", fiba_rank = 15, tier = "Tier 1: World / Oceania"),
    "PUR" => (name_zh = "波多黎各", name_en = "Puerto Rico", region = "Americas", fiba_rank = 16, tier = "Tier 1: World / Oceania"),
    "NZL" => (name_zh = "新西兰", name_en = "New Zealand", region = "Oceania", fiba_rank = 22, tier = "Tier 1: World / Oceania"),
    "SSD" => (name_zh = "南苏丹", name_en = "South Sudan", region = "Africa", fiba_rank = 23, tier = "Tier 1: World / Oceania"),
    "VEN" => (name_zh = "委内瑞拉", name_en = "Venezuela", region = "Americas", fiba_rank = 25, tier = "Tier 1: World / Oceania"),
    "CIV" => (name_zh = "科特迪瓦", name_en = "Cote d'Ivoire", region = "Africa", fiba_rank = 31, tier = "Tier 1: World / Oceania"),
    "ANG" => (name_zh = "安哥拉", name_en = "Angola", region = "Africa", fiba_rank = 34, tier = "Tier 1: World / Oceania"),
    "NGR" => (name_zh = "尼日利亚", name_en = "Nigeria", region = "Africa", fiba_rank = 37, tier = "Tier 1: World / Oceania"),
    # Tier 2: Asia contenders
    "JPN" => (name_zh = "日本", name_en = "Japan", region = "Asia", fiba_rank = 21, tier = "Tier 2: Asia Contender"),
    "IRI" => (name_zh = "伊朗", name_en = "Iran", region = "Asia", fiba_rank = 28, tier = "Tier 2: Asia Contender"),
    "LBN" => (name_zh = "黎巴嫩", name_en = "Lebanon", region = "Asia", fiba_rank = 29, tier = "Tier 2: Asia Contender"),
    "PHI" => (name_zh = "菲律宾", name_en = "Philippines", region = "Asia", fiba_rank = 34, tier = "Tier 2: Asia Contender"),
    "JOR" => (name_zh = "约旦", name_en = "Jordan", region = "Asia", fiba_rank = 35, tier = "Tier 2: Asia Contender"),
    "KOR" => (name_zh = "韩国", name_en = "Korea", region = "Asia", fiba_rank = 53, tier = "Tier 2: Asia Contender"),
    "KAZ" => (name_zh = "哈萨克斯坦", name_en = "Kazakhstan", region = "Asia", fiba_rank = 69, tier = "Tier 2: Asia Contender"),
    # Tier 3: Qualifier / Lower-ranked Asian & Oceania teams
    "KSA" => (name_zh = "沙特阿拉伯", name_en = "Saudi Arabia", region = "Asia", fiba_rank = 65, tier = "Tier 3: Qualifier Lower"),
    "BRN" => (name_zh = "巴林", name_en = "Bahrain", region = "Asia", fiba_rank = 67, tier = "Tier 3: Qualifier Lower"),
    "SYR" => (name_zh = "叙利亚", name_en = "Syria", region = "Asia", fiba_rank = 72, tier = "Tier 3: Qualifier Lower"),
    "TPE" => (name_zh = "中国台北", name_en = "Chinese Taipei", region = "Asia", fiba_rank = 73, tier = "Tier 3: Qualifier Lower"),
    "INA" => (name_zh = "印度尼西亚", name_en = "Indonesia", region = "Asia", fiba_rank = 75, tier = "Tier 3: Qualifier Lower"),
    "IND" => (name_zh = "印度", name_en = "India", region = "Asia", fiba_rank = 76, tier = "Tier 3: Qualifier Lower"),
    "GUM" => (name_zh = "关岛", name_en = "Guam", region = "Oceania", fiba_rank = 88, tier = "Tier 3: Qualifier Lower"),
    "QAT" => (name_zh = "卡塔尔", name_en = "Qatar", region = "Asia", fiba_rank = 87, tier = "Tier 3: Qualifier Lower"),
    "MAS" => (name_zh = "马来西亚", name_en = "Malaysia", region = "Asia", fiba_rank = 107, tier = "Tier 3: Qualifier Lower"),
    "MGL" => (name_zh = "蒙古", name_en = "Mongolia", region = "Asia", fiba_rank = 108, tier = "Tier 3: Qualifier Lower"),
    "HKG" => (name_zh = "中国香港", name_en = "Hong Kong, China", region = "Asia", fiba_rank = 117, tier = "Tier 3: Qualifier Lower"),
)

function opponent_info(code::AbstractString)
    c = uppercase(strip(String(code)))
    return get(
        OPPONENT_META,
        c,
        (name_zh = c, name_en = c, region = "Other", fiba_rank = 60, tier = "Tier 3: Qualifier Lower"),
    )
end

"""
    COMPETITION_META

Maps FIBA `competition_slug` to default CBA reference season, head coach, event class,
bilingual labels, and chronological order.
"""
const COMPETITION_META = Dict{String, NamedTuple}(
    "fiba-basketball-world-cup-9472" => (
        cba_season = 2019,
        coach_en = "Li Nan",
        coach_zh = "李楠",
        event_class = "Major",
        short_zh = "2019 世界杯",
        short_en = "2019 World Cup",
        order = 1,
    ),
    "fiba-asia-cup-2021-qualifiers-208126" => (
        cba_season = 2021,
        coach_en = "Du Feng",
        coach_zh = "杜锋",
        event_class = "Qualifier",
        short_zh = "2021 亚预赛",
        short_en = "2021 ACQ",
        order = 2,
    ),
    "fiba-olympic-qualifying-tournament-victoria-canada-208180" => (
        cba_season = 2021,
        coach_en = "Du Feng",
        coach_zh = "杜锋",
        event_class = "Major",
        short_zh = "2021 奥运落选赛",
        short_en = "2021 OQT",
        order = 3,
    ),
    "fiba-basketball-world-cup-2023-asian-qualifiers-208423" => (
        cba_season = 2022,
        coach_en = "Du Feng / Djordjevic",
        coach_zh = "杜锋 / 乔尔杰维奇",
        event_class = "Qualifier",
        short_zh = "2023 世预赛",
        short_en = "2023 WCQ",
        order = 4,
    ),
    "fiba-asia-cup-9554" => (
        cba_season = 2022,
        coach_en = "Du Feng",
        coach_zh = "杜锋",
        event_class = "Major",
        short_zh = "2022 亚洲杯",
        short_en = "2022 Asia Cup",
        order = 5,
    ),
    "fiba-basketball-world-cup-208182" => (
        cba_season = 2023,
        coach_en = "Aleksandar Djordjevic",
        coach_zh = "乔尔杰维奇",
        event_class = "Major",
        short_zh = "2023 世界杯",
        short_en = "2023 World Cup",
        order = 6,
    ),
    "fiba-asiacup-2025-qualifiers" => (
        cba_season = 2024,
        coach_en = "Djordjevic / Guo Shiqiang",
        coach_zh = "乔尔杰维奇 / 郭士强",
        event_class = "Qualifier",
        short_zh = "2025 亚预赛",
        short_en = "2025 ACQ",
        order = 7,
    ),
    "fiba-asiacup-2025" => (
        cba_season = 2025,
        coach_en = "Guo Shiqiang",
        coach_zh = "郭士强",
        event_class = "Major",
        short_zh = "2025 亚洲杯",
        short_en = "2025 Asia Cup",
        order = 8,
    ),
    "fiba-basketball-world-cup-2027-asian-qualifiers" => (
        cba_season = 2026,
        coach_en = "Guo Shiqiang",
        coach_zh = "郭士强",
        event_class = "Qualifier",
        short_zh = "2027 世预赛",
        short_en = "2027 WCQ",
        order = 9,
    ),
)

"""
    map_game_to_cba_season(comp_slug, game_date) -> Int

Map a FIBA game date (`"YYYY-MM-DD"`) to the most recent completed/concurrent CBA season
ending year (`2019:2026`) to avoid future-season data leakage.
"""
function map_game_to_cba_season(comp_slug::AbstractString, game_date::AbstractString)::Int
    if length(game_date) >= 7
        yr = tryparse(Int, game_date[1:4])
        mo = tryparse(Int, game_date[6:7])
        if yr !== nothing && mo !== nothing
            # CBA regular season runs Oct–Apr; games in Nov–Feb align with that season's ending year
            # (or preceding season if Oct/Nov early window); clamp to 2019..2026
            s = mo >= 10 ? yr + 1 : yr
            return clamp(s, 2019, 2026)
        end
    end
    meta = get(COMPETITION_META, String(comp_slug), nothing)
    return meta === nothing ? 2023 : meta.cba_season
end

function competition_coach(comp_slug::AbstractString, game_date::AbstractString = "")
    if comp_slug == "fiba-basketball-world-cup-2023-asian-qualifiers-208423" && !isempty(game_date)
        return game_date >= "2023-01-01" ? ("Aleksandar Djordjevic", "乔尔杰维奇") : ("Du Feng", "杜锋")
    elseif comp_slug == "fiba-asiacup-2025-qualifiers" && !isempty(game_date)
        return game_date >= "2024-06-01" ? ("Guo Shiqiang", "郭士强") : ("Aleksandar Djordjevic", "乔尔杰维奇")
    end
    meta = get(COMPETITION_META, String(comp_slug), nothing)
    return meta === nothing ? ("Unknown", "未知") : (meta.coach_en, meta.coach_zh)
end

"""
    PLAYER_CROSSWALK

Audited crosswalk entries for China National Team players and top domestic CBA stars:
`(canonical_id, name_zh, name_en, pos_5, pos_group, pathway, bref_slugs, fiba_pids)`
where `pathway` is `"CBA"`, `"Naturalized"`, or `"Overseas"`.
"""
const PLAYER_CROSSWALK = [
    # Guards
    (id = "guo-ailun", zh = "郭艾伦", en = "Guo Ailun", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["ailun-guo-1"], pids = [181269]),
    (id = "zhao-jiwei", zh = "赵继伟", en = "Zhao Jiwei", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["zhao-jiwei-1", "jiwei-zhao-1"], pids = [195576]),
    (id = "zhao-rui", zh = "赵睿", en = "Zhao Rui", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["rui-zhao-1", "rui-zhao-2", "zhao-rui-1"], pids = [203290]),
    (id = "hu-mingxuan", zh = "胡明轩", en = "Hu Mingxuan", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["mingxuan-hu-1"], pids = [225587]),
    (id = "sun-minghui", zh = "孙铭徽", en = "Sun Minghui", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["sun-minghui-2", "minghui-sun-1"], pids = [212206]),
    (id = "wu-qian", zh = "吴前", en = "Wu Qian", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["qian-wu-1"], pids = [203283]),
    (id = "fang-shuo", zh = "方硕", en = "Fang Shuo", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["shuo-fang-1"], pids = [227793]),
    (id = "xu-jie", zh = "徐杰", en = "Xu Jie", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["xu-jie-1", "jie-xu-1"], pids = [221971]),
    (id = "cheng-shuaipeng", zh = "程帅澎", en = "Cheng Shuaipeng", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["shuaipeng-cheng-1"], pids = [224138]),
    (id = "liao-sanning", zh = "廖三宁", en = "Liao Sanning", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["sanning-liao-1"], pids = [362464]),
    (id = "gao-shiyan", zh = "高诗岩", en = "Gao Shiyan", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["shiyan-gao-1"], pids = [212213]),
    (id = "wang-yibo", zh = "王奕博", en = "Wang Yibo", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["yibo-wang-1"], pids = [221966]),
    (id = "pang-zhenglin", zh = "庞峥麟", en = "Pang Zhenglin", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["zhenglin-pang-1"], pids = [413196]),
    (id = "yuan-shuai", zh = "原帅", en = "Yuan Shuai", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["shuai-yuan-1"], pids = Int[]),
    (id = "lin-wei", zh = "林葳", en = "Lin Wei", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["wei-lin-1", "lin-wei-1"], pids = Int[]),
    (id = "he-xining", zh = "贺希宁", en = "He Xining", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["xining-he-1"], pids = [209854]),
    (id = "jiang-weize", zh = "姜伟泽", en = "Jiang Weize", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["weizhe-jiang-1", "weize-jiang-1"], pids = [253799]),
    (id = "lu-wenbo", zh = "陆文博", en = "Lu Wenbo", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["wenbo-lu-1"], pids = [257750]),
    (id = "wang-lanqin", zh = "王岚嵚", en = "Wang Lanqin", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["wang-lanchan-1", "lanqin-wang-1"], pids = [282153]),
    (id = "cui-yongxi", zh = "崔永熙", en = "Cui Yongxi", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["yongxi-cui-1"], pids = [282904]),
    (id = "zhang-ning", zh = "张宁", en = "Zhang Ning", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["zhang-ning-1", "ning-zhang-1"], pids = [382008]),
    (id = "li-tianrong", zh = "李添荣", en = "Li Tianrong", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["tianrong-li-1"], pids = Int[]),
    (id = "yu-dehao", zh = "于德豪", en = "Yu Dehao", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["dehao-yu-1"], pids = Int[]),
    (id = "zhao-yanhao", zh = "赵岩昊", en = "Zhao Yanhao", pos5 = "SG", grp = "Guard", path = "CBA", slugs = ["yanhao-zhao-1"], pids = [206312]),
    (id = "wang-junjie-cba", zh = "王俊杰（CBA）", en = "Wang Junjie (CBA)", pos5 = "PG", grp = "Guard", path = "CBA", slugs = ["junjie-wang-1"], pids = Int[]),

    # Forwards
    (id = "zhang-zhenlin", zh = "张镇麟", en = "Zhang Zhenlin", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["zhang-zhenlin-1", "zhenlin-zhang-1"], pids = [263114]),
    (id = "zhou-peng", zh = "周鹏", en = "Zhou Peng", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["zhou-peng-1", "peng-zhou-1"], pids = [160109]),
    (id = "abudushalamu", zh = "阿不都沙拉木", en = "Abudushalamu", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["abudurexiti-abudushalamu-1", "abudushalamu-abudurexiti-1", "abdusaimat-maiti-abra-1"], pids = [228340]),
    (id = "zhai-xiaochuan", zh = "翟晓川", en = "Zhai Xiaochuan", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["xiaochuan-di-1", "xiaochuan-zhai-1"], pids = [181268]),
    (id = "ren-junfei", zh = "任骏飞", en = "Ren Junfei", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["junfei-ren-1"], pids = [234602, 237254]),
    (id = "ren-junwei", zh = "任骏威", en = "Ren Junwei", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["junwei-ren-1"], pids = [237253]),
    (id = "zhu-junlong", zh = "朱俊龙", en = "Zhu Junlong", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["junlong-zhu-1"], pids = [319696]),
    (id = "zeng-fanbo", zh = "曾凡博", en = "Zeng Fanbo", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["fanbo-zeng-1"], pids = [283399]),
    (id = "du-runwang", zh = "杜润旺", en = "Du Runwang", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["du-runwang-1", "runwang-du-1"], pids = [225588]),
    (id = "fu-hao", zh = "付豪", en = "Fu Hao", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["hao-fu-1"], pids = [206320]),
    (id = "gu-quan", zh = "顾全", en = "Gu Quan", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["quan-gu-1"], pids = [188536]),
    (id = "qi-lin", zh = "齐麟", en = "Qi Lin", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["lin-qi-1"], pids = Int[]),
    (id = "jiang-yuxing", zh = "姜宇星", en = "Jiang Yuxing", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["jiang-yuxing-1", "yuxing-jiang-1"], pids = Int[]),
    (id = "zhu-xuheng", zh = "朱旭航", en = "Zhu Xuhang", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["xuhang-zhu-1"], pids = [181266]),
    (id = "zhao-jiayi", zh = "赵嘉义", en = "Zhao Jiayi", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["jiayi-zhao-1", "zhao-jiayi-1"], pids = [225595]),
    (id = "lei-meng", zh = "雷蒙", en = "Lei Meng", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["lei-meng-1", "meng-lei-1"], pids = [243450]),
    (id = "li-hongquan", zh = "李弘权", en = "Li Hongquan", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["li-hongquan-1", "hongquan-li-1"], pids = [365536]),
    (id = "wang-ruize", zh = "王睿泽", en = "Wang Ruize", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["ruifeng-wang-1", "ruize-wang-1"], pids = [362438]),
    (id = "wang-haoran", zh = "王浩然", en = "Wang Haoran", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["wang-haoran-1"], pids = [322225]),
    (id = "liu-zexuan", zh = "刘泽一", en = "Liu Zeyi", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["zeyi-liu-1"], pids = Int[]),
    (id = "li-kaier", zh = "李凯尔", en = "Kyle Anderson", pos5 = "SF", grp = "Forward", path = "Naturalized", slugs = String[], pids = [173710]),
    (id = "wang-junjie", zh = "王俊杰", en = "Wang Junjie", pos5 = "PF", grp = "Forward", path = "Overseas", slugs = String[], pids = [338983]),
    (id = "kelanbaike", zh = "可兰白克", en = "Kelanbaike Makan", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["kelanbaike-makan-1"], pids = [210424]),
    (id = "zhu-mingzhen", zh = "祝铭震", en = "Zhu Mingzhen", pos5 = "SF", grp = "Forward", path = "CBA", slugs = ["mingzhen-zhu-1"], pids = [282150]),
    (id = "li-xiangbo", zh = "李祥波", en = "Li Xiangbo", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["xiangbo-li-1"], pids = [221975]),

    # Centers
    (id = "yi-jianlian", zh = "易建联", en = "Yi Jianlian", pos5 = "C", grp = "Center", path = "CBA", slugs = ["jianlian-yi-1"], pids = [143295]),
    (id = "zhou-qi", zh = "周琦", en = "Zhou Qi", pos5 = "C", grp = "Center", path = "CBA", slugs = ["zhou-qi-1", "qi-zhou-1"], pids = [195577]),
    (id = "hu-jinqiu", zh = "胡金秋", en = "Hu Jinqiu", pos5 = "C", grp = "Center", path = "CBA", slugs = ["jinqiu-hu-1"], pids = [206309]),
    (id = "wang-zhelin", zh = "王哲林", en = "Wang Zhelin", pos5 = "C", grp = "Center", path = "CBA", slugs = ["zhelin-wang-1"], pids = [181272]),
    (id = "shen-zijie", zh = "沈梓捷", en = "Shen Zijie", pos5 = "C", grp = "Center", path = "CBA", slugs = ["zijie-shen-1"], pids = [206314]),
    (id = "yu-jiahao", zh = "余嘉豪", en = "Yu Jiahao", pos5 = "C", grp = "Center", path = "CBA", slugs = ["jiahao-yu-1"], pids = [283400]),
    (id = "yang-hansen", zh = "杨瀚森", en = "Yang Hansen", pos5 = "C", grp = "Center", path = "CBA", slugs = ["hansen-yang-1"], pids = [322220]),
    (id = "han-dejun", zh = "韩德君", en = "Han Dejun", pos5 = "C", grp = "Center", path = "CBA", slugs = ["dejun-han-1"], pids = [195981]),
    (id = "tao-hanlin", zh = "陶汉林", en = "Tao Hanlin", pos5 = "C", grp = "Center", path = "CBA", slugs = ["hanlin-tao-1"], pids = Int[]),
    (id = "fan-ziming", zh = "范子铭", en = "Fan Ziming", pos5 = "C", grp = "Center", path = "CBA", slugs = ["ziming-fan-1"], pids = [209609]),
    (id = "zou-yuchen", zh = "邹雨宸", en = "Zou Yuchen", pos5 = "C", grp = "Center", path = "CBA", slugs = ["yuchen-zou-1"], pids = Int[]),
    (id = "ge-zhaobao", zh = "葛昭宝", en = "Ge Zhaobao", pos5 = "C", grp = "Center", path = "CBA", slugs = ["zhaobao-ge-1"], pids = Int[]),
    (id = "xu-xin", zh = "徐昕", en = "Xu Xin", pos5 = "C", grp = "Center", path = "CBA", slugs = ["xin-xu-1"], pids = [395278]),
    (id = "jiao-boqiao", zh = "焦泊乔", en = "Jiao Boqiao", pos5 = "C", grp = "Center", path = "CBA", slugs = ["jiao-boqiao-1", "boqiao-jiao-1"], pids = [249136]),
    (id = "liu-chuanxing", zh = "刘传兴", en = "Liu Chuanxing", pos5 = "C", grp = "Center", path = "CBA", slugs = ["liu-chuanxing-1", "chuanxing-liu-1"], pids = [292673]),
    (id = "wang-shaojie", zh = "王少杰", en = "Wang Shaojie", pos5 = "C", grp = "Center", path = "CBA", slugs = ["wang-shaojie-1", "shaojie-wang-1"], pids = [297728]),
    (id = "jiao-hailong", zh = "焦海龙", en = "Jiao Hailong", pos5 = "PF", grp = "Forward", path = "CBA", slugs = ["hailong-jiao-1"], pids = Int[]),
    (id = "zhu-rongzhen", zh = "朱荣振", en = "Zhu Rongzhen", pos5 = "C", grp = "Center", path = "CBA", slugs = ["rongzhen-zhu-1"], pids = Int[]),
]

"""
    UNAVAILABILITY_NOTES

Documented injury, overseas commitment, retirement, or hiatus status for prominent domestic
players absent from specific FIBA competitions, separating true statistical snubs from
unavailable players.
"""
const UNAVAILABILITY_NOTES = Dict{Tuple{String, String}, String}(
    ("yi-jianlian", "fiba-asia-cup-2021-qualifiers-208126") => "Achilles rehab",
    ("yi-jianlian", "fiba-olympic-qualifying-tournament-victoria-canada-208180") => "Achilles rehab",
    ("yi-jianlian", "fiba-asia-cup-9554") => "Load/injury hiatus",
    ("yi-jianlian", "fiba-basketball-world-cup-208182") => "Retired / inactive",
    ("guo-ailun", "fiba-asia-cup-2021-qualifiers-208126") => "Foot / plantar injury",
    ("guo-ailun", "fiba-olympic-qualifying-tournament-victoria-canada-208180") => "Foot / plantar injury",
    ("guo-ailun", "fiba-asia-cup-9554") => "Injury / post-COVID illness",
    ("guo-ailun", "fiba-basketball-world-cup-208182") => "Hamstring injury",
    ("guo-ailun", "fiba-asiacup-2025-qualifiers") => "Leg injury",
    ("guo-ailun", "fiba-asiacup-2025") => "Eye / leg injury",
    ("hu-jinqiu", "fiba-asia-cup-2021-qualifiers-208126") => "3x3 Olympic team assignment",
    ("hu-jinqiu", "fiba-olympic-qualifying-tournament-victoria-canada-208180") => "3x3 Olympic team assignment",
    ("hu-jinqiu", "fiba-asia-cup-9554") => "Ruptured spleen injury",
    ("zhao-rui", "fiba-asiacup-2025-qualifiers") => "Foot / knee injury",
    ("sun-minghui", "fiba-asiacup-2025") => "Knee / ankle rehab",
    ("zhou-qi", "fiba-asiacup-2025") => "Back injury rehab",
    ("zeng-fanbo", "fiba-asiacup-2025") => "Lumbar fracture",
    ("zhang-zhenlin", "fiba-asiacup-2025") => "Shoulder / hip injury",
    ("cui-yongxi", "fiba-asiacup-2025") => "ACL rehab (NBA/G League)",
    ("yang-hansen", "fiba-asiacup-2025") => "NBA Trail Blazers prep",
    ("abudushalamu", "fiba-asia-cup-2021-qualifiers-208126") => "ACL rehab",
    ("abudushalamu", "fiba-olympic-qualifying-tournament-victoria-canada-208180") => "ACL rehab",
    ("han-dejun", "fiba-basketball-world-cup-9472") => "Elbow fracture",
)

struct CrosswalkIndex
    by_slug::Dict{String, NamedTuple}
    by_pid::Dict{Int, NamedTuple}
    by_pinyin::Dict{String, NamedTuple}
end

function build_crosswalk_index()::CrosswalkIndex
    by_slug = Dict{String, NamedTuple}()
    by_pid = Dict{Int, NamedTuple}()
    by_pinyin = Dict{String, NamedTuple}()
    for entry in PLAYER_CROSSWALK
        for sl in entry.slugs
            by_slug[sl] = entry
        end
        for pid in entry.pids
            by_pid[pid] = entry
        end
        by_pinyin[normalize_pinyin_key(entry.en)] = entry
    end
    return CrosswalkIndex(by_slug, by_pid, by_pinyin)
end

const _CW_INDEX = build_crosswalk_index()

function lookup_crosswalk(; player_slug::AbstractString = "", person_id::Int = 0, player_name::AbstractString = "")
    if person_id > 0 && haskey(_CW_INDEX.by_pid, person_id)
        return _CW_INDEX.by_pid[person_id]
    end
    if !isempty(player_slug) && haskey(_CW_INDEX.by_slug, player_slug)
        return _CW_INDEX.by_slug[player_slug]
    end
    if !isempty(player_name)
        pk = normalize_pinyin_key(player_name)
        if haskey(_CW_INDEX.by_pinyin, pk)
            hit = _CW_INDEX.by_pinyin[pk]
            # Never auto-link a CBA player_slug to an Overseas/Naturalized entry by Pinyin alone
            if !isempty(player_slug) && hit.path != "CBA"
                return nothing
            end
            return hit
        end
    end
    return nothing
end

function is_prc_domestic_player(
    player_slug::AbstractString,
    player_name::AbstractString,
    birth_country::AbstractString,
    has_us_pro_links::Bool,
)::Bool
    sl = lowercase(strip(String(player_slug)))
    sl in NON_PRC_PLAYER_SLUGS && return false
    pk = normalize_pinyin_key(player_name)
    pk in NON_PRC_PINYIN_KEYS && return false

    cw = lookup_crosswalk(; player_slug = sl, player_name = player_name)
    if cw !== nothing
        return cw.path == "CBA"
    end

    bc = uppercase(strip(String(birth_country)))
    if !isempty(bc)
        return bc == "CHN"
    end
    # If BRef bio lacks birth country, presence of NBA/G-League/NCAA page indicates foreign import
    return !has_us_pro_links
end

function check_unavailability_note(canonical_id::AbstractString, comp_slug::AbstractString)::String
    return get(UNAVAILABILITY_NOTES, (String(canonical_id), String(comp_slug)), "")
end
