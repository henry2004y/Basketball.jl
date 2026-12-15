# Central bilingual article registry & Bonito.Routes builder

using Bonito
using JSON

const REPO_ROOT = normpath(joinpath(@__DIR__, ".."))

include("theme.jl")
include("index.jl")
include(joinpath(REPO_ROOT, "articles", "shooting", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "possession", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "hothand", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "accuracy", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "nationalteam", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "gravity", "page.jl"))
include(joinpath(REPO_ROOT, "articles", "kuminga", "page.jl"))

struct ArticleMeta
    slug::String
    topic_en::String
    topic_zh::String
    title_en::String
    title_zh::String
    summary_en::String
    summary_zh::String
    builder::Function
end

function registered_articles()
    return [
        ArticleMeta(
            "shooting",
            "Topic 1 · Shooting Development",
            "专题一 · 投篮技术演进",
            "Can NBA Shooting Really Be Improved? A Longitudinal Mixed-Effects Study (1996–2025)",
            "NBA 投篮真的能练出来吗？基于 1996–2025 纵向混合效应模型的科学复盘",
            "Revisiting a decade-old HoopChina question with 29 seasons of NBA data, Binomial GLMMs, survivorship-bias decomposition, Age vs. Experience modeling, and Empirical Bayes career improver rankings.",
            "用近 30 年 NBA 完整赛季数据与二项广义线性混合效应模型（Binomial GLMM），重新检验十年前在虎扑提出的问题：控制幸存者偏差与时代漂移后，职业球员的罚球与三分究竟能否练出来？",
            shooting_page,
        ),
        ArticleMeta(
            "possession",
            "Topic 2 · Possession & Ball Movement",
            "专题二 · 控球分配与进攻火力",
            "Ball-Dominant Stars vs. Multi-Player Synergy: Which Style Wins Games? (2013–2026)",
            "单核大包大揽 vs. 多人协同：哪种模式能赢球？（2013–2026）",
            "Testing heliocentric possession dominance against five-man ball movement across 13 NBA optical tracking seasons using Four Factors decomposition, talent-controlled LMMs, Mundlak within-star regressions, and 13 championship profiles.",
            "基于 2013–2026 年共 13 个赛季的 NBA 光学追踪与球队高阶数据，通过四要素拆解、控制球星天赋的混合效应模型、Mundlak 同球星纵向检验与 13 支总冠军档案，检验“一人长持球”与“多传球协同”和进攻火力及胜负之间的关系。",
            possession_page,
        ),
        ArticleMeta(
            "hothand",
            "Topic 3 · The Hot Hand & Shooting Streaks",
            "专题三 · 投篮手感与热手效应",
            "Is the Shooting \"Hot Hand\" Real, or Just Randomness? A 2024–25 NBA Play-by-Play Study",
            "投篮“手感”真的存在，还是统计随机幻觉？基于 2024–25 NBA 逐球数据的实证检验",
            "Testing the Hot Hand across 273,047 shots from the 2024–25 NBA season using Miller–Sanjurjo debiasing, pre-shot xFG models, free-throw CMH pairing, 21-point Gauss–Hermite overdispersion, 2-state HMMs, and Curry vs. Giannis case studies.",
            "基于 2024–25 赛季 NBA 全部 273,047 次逐球出手数据，结合 Miller–Sanjurjo 有限样本去偏、出手前 xFG 预期命中率、罚球组内配对检验、21 点 Gauss–Hermite 场间波动与两状态 HMM 模型，并深度剖析库里与字母哥个案。",
            hothand_page,
        ),
        ArticleMeta(
            "accuracy",
            "Topic 4 · Accuracy Inference & Prediction",
            "专题四 · 命中率推断与预测",
            "10 Free Throws in a Row & 5 Straight Threes: Inferring True Shooting Accuracy From Small Samples",
            "“罚球十连中不难”与“三分五连中常见”：如何从小样本与连中观察反推真实命中率？",
            "Combining Beta-Binomial Empirical Bayes shrinkage, exact Markov-chain streak inversion, overdispersion sensitivity, and 2024–25 NBA out-of-sample benchmarks to quantify stabilization thresholds, hidden-denominator streak bias, shot-difficulty gradients, and 100-shot observation protocol efficiency.",
            "结合 Beta-Binomial 经验贝叶斯收缩、精确马尔可夫连中逆问题求解、场间波动敏感性分析与 2024–25 NBA 逐球实证，量化投篮稳定阈值、隐藏分母对连中反推的偏移、出手情境命中率梯度以及不同观测方案的信息效率。",
            accuracy_page,
        ),
        ArticleMeta(
            "nationalteam",
            "Topic 5 · National Team Selection & Translation",
            "专题五 · 国家队选材与跨联赛迁移",
            "Did Team China Pick the Best Domestic CBA Players? Selection Audit & FIBA Translation (2019–2026)",
            "中国男篮选出了 CBA 最出色的国内球员吗？分位置选材审计与 CBA-to-FIBA 表现迁移（2019–2026）",
            "Auditing Chinese Men's National Team positional selection across eight CBA seasons (2018–19 to 2025–26) and all nine FIBA competitions (2019–2026) using Empirical Bayes VORP, logistic incumbency models, LMM translation slopes, and optimal-roster simulations.",
            "基于 2018–19 至 2025–26 共八个 CBA 赛季本土球员数据与 2019–2026 年全部 9 项 FIBA 官方赛事单场统计，利用位置经验贝叶斯 VORP、选材偏误对数几率模型、混合效应迁移斜率与最佳阵容模拟，系统检验国家队选人争议与高强度国际赛事的表现衰减。",
            nationalteam_page,
        ),
        ArticleMeta(
            "gravity",
            "Topic 6 · Offensive Gravity & Defensive Game Theory",
            "专题六 · 进攻引力与防守博弈",
            "Curry's Gravity, Negative-Gravity Voids & Coverage Game Theory: Should Defenses Double-Team Elite Players? (2025–2027)",
            "“库有引力”、负引力空洞与防守博弈：面对顶尖球员到底该不该包夹？（2025–2027）",
            "Combining 2025–27 NBA×AWS Gravity and Shot Quality data, 1,407 five-man lineups, 2,257 star games, coverage game-theory phase diagrams, and 98-possession Monte Carlo simulations to characterize when single coverage outperforms constant double-teaming under model assumptions.",
            "基于 2025–26 与 2026–27 赛季 NBA 官方光学追踪 Gravity 与 Shot Quality 数据、1,407 套五人阵容与 2,257 场球星单场样本，先拆解正引力核与不同类型负引力球员的空间机制，再通过博弈相图与蒙特卡洛模拟估算“赌单防”与“持续包夹”的策略边界。",
            gravity_page,
        ),
        ArticleMeta(
            "kuminga",
            "Topic 7 · Player Fit & Market Valuation",
            "专题七 · 球员体系适配与市场估值",
            "Changed Soil or Changed Role? Auditing Jonathan Kuminga's Timberwolves Surge & Fair NBA Salary (2021–2027)",
            "“淮北为枳、淮南为橘”？乔纳森·库明加的体系适配拆解与 NBA 公允身价评估（2021–2027）",
            "Tracing Jonathan Kuminga across 6 seasons (Warriors → Hawks → Timberwolves) using Synergy playtypes, NBA×AWS Gravity/Shot Quality, partner-adjusted 2-man lineups, Oaxaca–Blinder game decompositions, 506 league team-changers, and cross-validated 2026–27 NBA veteran salary pricing.",
            "追踪乔纳森·库明加 2021–2027 年在勇士、老鹰与森林狼的六年轨迹，结合 Synergy 战术占比、NBA×AWS 引力与出手质量、队友质量控制双人阵容、Oaxaca 逐场拆解、全联盟 506 例换队样本及 2026–27 赛季老将薪资定价模型，解析体系红利、角色压缩与公允身价。",
            kuminga_page,
        ),
    ]
end

function build_routes(; articles = registered_articles(), base_path::AbstractString = "")
    routes = Bonito.Routes()
    routes["/"] = index_page(articles; lang = :zh, base_path = base_path)
    routes["/en"] = index_page(articles; lang = :en, base_path = base_path)

    for art in articles
        routes["/articles/$(art.slug)"] = art.builder(; lang = :zh, base_path = base_path)
        routes["/en/articles/$(art.slug)"] = art.builder(; lang = :en, base_path = base_path)
    end
    return routes
end
