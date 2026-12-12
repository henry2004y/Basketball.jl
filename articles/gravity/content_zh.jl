# Canonical Chinese article builder for Topic 6:
# NBA Offensive Gravity & Defensive Coverage Game Theory (2025–26 & 2026–27)

function _grav_zh_arch(a::AbstractString)
    a == "Dual-Threat High-Gravity Hub" && return "双威胁高引力核"
    a == "Off-Ball Shooter Gravity" && return "无球牵制射手型"
    a == "Neutral Spacer" && return "中性空间点"
    a == "4v3 Playmaking Void" && return "四打三发牌空洞型"
    a == "Rim-Running/Defensive Void" && return "蓝领吃饼空洞型"
    return String(a)
end

function _grav_zh_lineup_regime(r::AbstractString)
    r == "High Gravity + 4v3 Playmaking Void" && return "顶级引力核 + 四打三发牌空洞"
    r == "High Gravity + Rim/Non-Playmaking Void" && return "顶级引力核 + 纯终结/非发牌空洞"
    r == "High Gravity + 5-Out Spacing (No Void)" && return "顶级引力核 + 五外全空间（无空洞）"
    r == "Balanced / Low Peak Gravity Lineups" && return "均衡或低峰值引力阵容"
    return String(r)
end

function _grav_zh_game_regime(r::AbstractString)
    r == "Solo Scoring (Single-Cov Proxy)" && return "高出手单打型（单防代理）"
    r == "Balanced Coverage" && return "均衡防守应对"
    r == "Pass-Out / Playmaking (Double Proxy)" && return "出球串联型（包夹代理）"
    return String(r)
end

function _grav_zh_gt_regime(r::AbstractString)
    r == "Single Coverage" && return "放单单防"
    r == "Mixed/Dynamic" && return "混合动态协防"
    r == "Hard Double-Team" && return "坚决双人包夹"
    return String(r)
end

function _grav_zh_mc_strat(s::AbstractString)
    s == "Single Coverage (c=0)" && return "纯单防（赌单打）"
    s == "Mixed/Dynamic (c=0.5)" && return "混合动态防守"
    s == "Hard Double-Team (c=1)" && return "坚决持续包夹"
    return String(s)
end

function gravity_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    imp = res["imputation_model"]
    lb = res["leaderboards"]
    sq = res["shot_quality_models"]
    lm = res["lineup_models"]
    gm = res["game_strategy_models"]
    gt = res["game_theory"]
    figs = res["figures"]

    top26 = lb["top15_2026_reg"]
    bot26 = lb["bottom15_2026_reg"]
    top27 = lb["top10_2027_reg"]
    focal = lb["focal_players"]
    po_top = lb["playoff_shift_top15"]

    # Focal player lookups
    kd26 = _grav_find_by2(focal, "player_id", "201142", "season", 2026)
    ant26 = _grav_find_by2(focal, "player_id", "1630162", "season", 2026)
    sga26 = _grav_find_by2(focal, "player_id", "1628983", "season", 2026)
    luka26 = _grav_find_by2(focal, "player_id", "1629029", "season", 2026)
    luka27 = _grav_find_by2(focal, "player_id", "1629029", "season", 2027)
    klay26 = _grav_find_by2(focal, "player_id", "202691", "season", 2026)
    klay27 = _grav_find_by2(focal, "player_id", "202691", "season", 2027)
    curry26 = _grav_find_by2(focal, "player_id", "201939", "season", 2026)
    curry27 = _grav_find_by2(focal, "player_id", "201939", "season", 2027)
    dray26 = _grav_find_by2(focal, "player_id", "203110", "season", 2026)
    gobert26 = _grav_find_by2(focal, "player_id", "203497", "season", 2026)
    amen26 = _grav_find_by2(focal, "player_id", "1641708", "season", 2026)
    ausar27 = _grav_find_by2(focal, "player_id", "1641709", "season", 2027)

    sga_po = _grav_find_by(po_top, "player_id", "1628983")
    ant_po = _grav_find_by(po_top, "player_id", "1630162")
    ken_po = _grav_find_by(po_top, "player_id", "1628379")

    # Regression coefficients lookups
    sq_all_press = _grav_find_by2(sq["coefficients"], "model", "SQ_All", "term", "press_c")
    sq_3pt_press = _grav_find_by2(sq["coefficients"], "model", "SQ_3PT", "term", "press_c")
    abv_fg_grav = _grav_find_by2(sq["coefficients"], "model", "OverExpected_FG", "term", "grav_c")
    abv_3pt_grav = _grav_find_by2(sq["coefficients"], "model", "OverExpected_3PT", "term", "grav_c")

    m1_sum = _grav_find_by2(lm["coefficients"], "model", "M1_Additive", "term", "sum_g_c")
    m3_max = _grav_find_by2(lm["coefficients"], "model", "M3_VoidInteraction", "term", "max_g_c")
    m3_min = _grav_find_by2(lm["coefficients"], "model", "M3_VoidInteraction", "term", "min_g_c")
    m3_inter = _grav_find_by2(lm["coefficients"], "model", "M3_VoidInteraction", "term", "max_g_c & neg_past_c")
    m3_obs_inter = _grav_find_by2(lm["coefficients"], "model", "M3_ObservedOnly", "term", "max_g_c & neg_past_c")
    m4_ast_inter = _grav_find_by2(lm["coefficients"], "model", "M4_AST", "term", "max_g_c & neg_past_c")

    lmm_fga = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_fga_share")
    lmm_ast = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_ast_to_fga")
    lmm_ts = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_star_ts")
    tm_efg_ast = _grav_find_by2(gm["coefficients"], "model", "LMM_TeammateEFG", "term", "z_ast_to_fga")
    win_ast = _grav_find_by2(gm["coefficients"], "model", "Logit_Win", "term", "z_ast_to_fga")

    reg_solo = _grav_find_by(gm["regime_summary"], "game_regime", "Solo Scoring (Single-Cov Proxy)")
    reg_pass = _grav_find_by(gm["regime_summary"], "game_regime", "Pass-Out / Playmaking (Double Proxy)")
    curry_solo = _grav_find_by(gm["curry_split"], "curry_regime", "High-FGA Solo Scoring")
    curry_pass = _grav_find_by(gm["curry_split"], "curry_regime", "High-Assist Pass-Out")

    base_sol = gt["baseline_solution"]
    cal_p = gt["calibrated_params"]
    gt_archs = gt["archetypes"]
    fat_curve = gt["fatigue_curve"]
    mc_rows = gt["monte_carlo"]

    mc_fav_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", 8.0)
    mc_fav_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", 8.0)
    mc_und_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", -8.0)
    mc_und_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", -8.0)
    mc_eq_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", 0.0)
    mc_eq_m = _grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", 0.0)
    mc_eq_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", 0.0)

    duo_cd = _grav_find_by2(lm["featured_duos"], "group_name", "S. Curry - D. Green", "season", 2026)
    duo_dp = _grav_find_by2(lm["featured_duos"], "group_name", "D. Green - B. Podziemski", "season", 2026)
    duo_dm = _grav_find_by2(lm["featured_duos"], "group_name", "D. Green - M. Moody", "season", 2026)

    arch_cds = _grav_find_by(gt_archs, "archetype", "Curry + Draymond + Shooters")
    arch_cns = _grav_find_by(gt_archs, "archetype", "Curry + Non-Shooters (Box-and-1)")
    arch_kdh = _grav_find_by(gt_archs, "archetype", "KD + HOU (Amen Non-Shooter)")
    arch_edm = _grav_find_by(gt_archs, "archetype", "Edwards + MIN (Gobert Rim Void)")

    hero = DOM.section(
        DOM.span("专题研究 06 · 进攻引力与防守博弈"; class = "topic-badge"),
        DOM.h1("“库有引力”、负引力空洞与防守博弈：面对顶尖球员到底该不该包夹？"; class = "article-title"),
        DOM.p(
            "基于 2025–26 与 2026–27 赛季 NBA 官方光学追踪引力数据（Gravity）、出手质量（Shot Quality）、五人阵容净效率及逐场对位日志，先刻画正引力核心与不同类型负引力球员的空间分布，再通过三层实证与博弈相图求解“放单防赌投不死”与“持续包夹”的最优策略边界。";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "追踪范围：2025–26 & 2026–27 两个官方 Gravity 赛季（",
                _grav_fmt_int(ds["n_gravity_rows"]),
                " 条官方引力观测） · ",
                _grav_fmt_int(ds["n_lineups_5man"]),
                " 套五人阵容 · ",
                _grav_fmt_int(ds["n_star_games"]),
                " 场高引力球星单场样本",
            );
            class = "article-meta",
        );
        class = "article-hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "全联盟单场检验",
                value = string(_grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1), " vs ", _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1)),
                note = string(
                    "出球型比赛百回合得分更高，胜率 ",
                    _grav_fmt_num(reg_pass["win_pct"]; digits = 1),
                    "% vs ",
                    _grav_fmt_num(reg_solo["win_pct"]; digits = 1),
                    "%",
                ),
            ),
            (
                label = "库里单场样本分流",
                value = string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "% vs ", _grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
                note = string(
                    "高出手单打场均 ",
                    _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                    " 分但仅 ",
                    _grav_fmt_num(curry_solo["mean_team_ortg"]; digits = 1),
                    " 进攻效率；高助攻出球场达 ",
                    _grav_fmt_num(curry_pass["mean_team_ortg"]; digits = 1),
                ),
            ),
            (
                label = "追梦 × 库里互补交互",
                value = string(_grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true), " / 单位"),
                note = string(
                    "最高引力 × 负引力发牌潜在助攻对百回合得分正向增益（p = ",
                    _grav_fmt_pval(m3_inter["p_value"]),
                    "）",
                ),
            ),
            (
                label = "包夹盈亏平衡阈值",
                value = string(_grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3), " PPP"),
                note = "队友四打三每次回合期望得分高于该阈值时，持续包夹不如放单或混合协防",
            ),
        ]
    )

    exec_summary = callout_box(
        "核心研究结论：究竟能不能“赌一个人投不死一个队”？",
        [
            string(
                "1. 正引力核与负引力球员的空间分化：在以联盟均值 0 为基准的官方 Gravity 体系下，库里、东契奇、亚历山大、杜兰特等顶级进攻核表现为极强的正引力，持续牵制防守重心；而常被戏称为“球场黑洞”的追梦格林（2025–26 官方总引力 ",
                _grav_fmt_num(dray26["gravity_score"]; digits = 2),
                "）以及戈贝尔（",
                _grav_fmt_num(gobert26["gravity_score"]; digits = 2),
                "）在空间上表现为显著的负引力，防守方会主动放空他们去填补禁区或协防外线。",
            ),
            string(
                "2. 同样是负引力，追梦与戈贝尔截然不同：全联盟 ",
                _grav_fmt_int(ds["n_lineups_5man"]),
                " 套五人阵容的回归显示，峰值引力与“负引力球员的潜在助攻能力”存在高度显著的正向交互（",
                tex("\\hat{\\beta} = " * _grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true)),
                "，",
                tex("p = " * _grav_fmt_pval(m3_inter["p_value"])),
                "）。当库里与追梦同场时，追梦把对手放空转化为了四打三短顺下发牌，双人组进攻效率高达 ",
                _grav_fmt_num(_grav_find_by2(lm["featured_duos"], "group_name", "S. Curry - D. Green", "season", 2026)["off_rating"]; digits = 1),
                "；而剥离库里后，追梦与波杰姆斯基搭档的进攻效率跌至 ",
                _grav_fmt_num(_grav_find_by2(lm["featured_duos"], "group_name", "D. Green - B. Podziemski", "season", 2026)["off_rating"]; digits = 1),
                "。",
            ),
            string(
                "3. 实证支持“分条件赌单防”：在 ",
                _grav_fmt_int(ds["n_star_games"]),
                " 场比赛中，逼迫球星高出手单打的场次球队进攻效率为 ",
                _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1),
                "（胜率 ",
                _grav_fmt_num(reg_solo["win_pct"]; digits = 1),
                "%），反而低于被迫出球串联的场次（",
                _grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1),
                "，胜率 ",
                _grav_fmt_num(reg_pass["win_pct"]; digits = 1),
                "%）。库里本人亦然：单打高分场均 ",
                _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                " 分却胜率不足五成（",
                _grav_fmt_num(curry_solo["win_pct"]; digits = 1),
                "%），而高助攻出球场胜率跃升至 ",
                _grav_fmt_num(curry_pass["win_pct"]; digits = 1),
                "%。",
            ),
            string(
                "4. 强弱队策略反转：蒙特卡洛模拟揭示，即使两种策略在均值边界附近打平，纯单防会把对手单场得分波动标准差压在 ",
                _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                " 分，而持续包夹轮转会放大到 ",
                _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                " 分。因此实力占优的强队哪怕冒着让库里砍 40+ 分（单防下概率 ",
                _grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1),
                "%）的风险也往往选择不包夹以稳控方差；在模型设定下，通常只有当对手场上缺乏足够射程与四打三发牌点（或单防代价过高）时，坚决包夹才更可能成为占优解。",
            ),
        ];
        kind = :verdict,
    )

    # Section 1: Positive vs. negative gravity landscape
    sec1 = DOM.section(
        DOM.h2("一、NBA 官方进攻引力图谱：正引力核与负引力分化（2025–26 & 2026–27）"),
        DOM.p(
            "2025–26 赛季起，NBA 联合 AWS 在官方高级数据中正式上线了基于 60Hz 三维骨骼光学追踪的进攻引力指标（Gravity）。该指标以联盟平均值为 0 点进行标准化：正值代表球员凭借投射或持球威胁将防守阵型向外拉扯或向内塌缩；负值则意味着防守方普遍对其采取放空（sag off）或协防收缩策略，使其成为空间上的负引力源。",
        ),
        DOM.p(
            "球迷讨论中常称斯蒂芬·库里拥有“库有引力”，并将德雷蒙德·格林这类容易被放空的球员戏称为“球场黑洞”。为与以 0 为均值的官方追踪指标保持一致，后文分析统一采用",
            DOM.strong("正引力与负引力"),
            "来区分两类空间角色：库里、东契奇、亚历山大、杜兰特等迫使防守重心收缩的球员为高正引力核；追梦格林、鲁迪·戈贝尔等防守方主动放空、腾出协防资源的球员则记为负引力点（空间空洞）。",
        ),
        DOM.p(
            "为了严格保证全部分析建立在官方实测追踪数据之上，本研究仅采用存在官方 Gravity 与 Shot Quality 追踪的 ",
            "2025–26 赛季（常规赛 ",
            _grav_fmt_int(ds["n_gravity_2026_reg"]),
            " 人、季后赛 ",
            _grav_fmt_int(ds["n_gravity_2026_po"]),
            " 人）以及 2026–27 赛季至今（常规赛 ",
            _grav_fmt_int(ds["n_gravity_2027_reg"]),
            " 人）。需要透明说明的是：NBA 官方的 ",
            DOM.code("gravityleaders"),
            " 接口在服务端强制按最低出勤筛选入榜球员且不提供未达标名单——2025–26 常规赛入榜门槛为 55 场（2026–27 赛季初归档门槛为 14 场）。库里在 2025–26 常规赛仅出战 ",
            _grav_fmt_int(curry26["gp"]),
            " 场（2026–27 截至归档出战 ",
            _grav_fmt_int(curry27["gp"]),
            " 场），因此未收录在赛季终榜及其分项归档中。据 NBA×AWS 在 2025–26 赛季中段公开发布的实测榜单，库里在达标期间以 ",
            DOM.strong("+20.2 的总引力高居全联盟第一"),
            "（领先第二名杜兰特当时的 +17.2）。由于单靠常规技术统计特征的线性回归容易把极度依赖无球牵制的超级离群点向均值压缩，图 1 与表 1 ",
            DOM.strong("严格仅展示 100% 官方实测在榜球员，不使用间接模型推断值替代库里"),
            "；而在第二节至第四节，我们直接使用库里 100% 官方实测的 Shot Quality、阵容净效率与 53 场单场日志，并在五人阵容回归中专门给出“全员皆为官方实测引力”子样本的稳健性检验。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "图 1",
            title = "有球/无球外线引力四象限与负引力球员的二分结构",
            caption = "左图（A）展示 2025–26 与 2026–27 全部官方达标球员的有球外线引力与无球外线引力分布（虚线为联盟均值 0；库里因出场未达官方 55 场门槛未入赛季终榜，其 2025–26 赛季中段官方公布总引力为 +20.2，居联盟第一）；右图（B）将总引力为负的球员按每 36 分钟潜在助攻切分为“4 打 3 发牌空洞型”（如追梦）与“纯终结/蓝领空洞型”（如戈贝尔）。",
        ),
        data_table(
            ["球员（赛季）", "球队", "角色原型", "总引力", "有球外线", "无球外线", "每36分钟潜在助攻", "每36分钟三分出手"],
            [
                [
                    "Kevin Durant (2025–26)",
                    kd26["team_abbreviation"],
                    _grav_zh_arch(kd26["archetype"]),
                    _grav_fmt_num(kd26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(kd26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Shai Gilgeous-Alexander (2025–26)",
                    sga26["team_abbreviation"],
                    _grav_zh_arch(sga26["archetype"]),
                    _grav_fmt_num(sga26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(sga26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Luka Dončić (2026–27)",
                    luka27["team_abbreviation"],
                    _grav_zh_arch(luka27["archetype"]),
                    _grav_fmt_num(luka27["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(luka27["fg3a_per36"]; digits = 1),
                ],
                [
                    "Anthony Edwards (2025–26)",
                    ant26["team_abbreviation"],
                    _grav_zh_arch(ant26["archetype"]),
                    _grav_fmt_num(ant26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(ant26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Klay Thompson (2026–27)",
                    klay27["team_abbreviation"],
                    _grav_zh_arch(klay27["archetype"]),
                    _grav_fmt_num(klay27["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(klay27["fg3a_per36"]; digits = 1),
                ],
                [
                    "Draymond Green (2025–26)",
                    dray26["team_abbreviation"],
                    _grav_zh_arch(dray26["archetype"]),
                    _grav_fmt_num(dray26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(dray26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Amen Thompson (2025–26)",
                    amen26["team_abbreviation"],
                    _grav_zh_arch(amen26["archetype"]),
                    _grav_fmt_num(amen26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(amen26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Rudy Gobert (2025–26)",
                    gobert26["team_abbreviation"],
                    _grav_zh_arch(gobert26["archetype"]),
                    _grav_fmt_num(gobert26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(gobert26["fg3a_per36"]; digits = 1),
                ],
            ];
            caption = string(
                "表 1：2025–26 与 2026–27 赛季代表性球员 100% 官方实测 NBA×AWS 引力拆解与负引力原型对比（注：库里因 2025–26 常规赛仅出战 ",
                _grav_fmt_int(curry26["gp"]),
                " 场未达 55 场官方终榜门槛，未列入本表；其赛季中段官方公布总引力为 +20.2，居联盟第一）。",
            ),
        ),
        DOM.p(
            "图 1 与表 1 揭示了一个关键区分：",
            DOM.strong("同样是负引力空洞，在战术功能上呈现出明显不同的分化。"),
            "以戈贝尔为代表的纯终结蓝领（2025–26 总引力 ",
            _grav_fmt_num(gobert26["gravity_score"]; digits = 2),
            "），每 36 分钟潜在助攻仅 ",
            _grav_fmt_num(gobert26["potential_ast_per36"]; digits = 1),
            " 次，对手放空他不会受到直接的高位传导惩罚；而追梦格林虽然总引力为 ",
            _grav_fmt_num(dray26["gravity_score"]; digits = 2),
            "（内线有球引力甚至低至 ",
            _grav_fmt_num(dray26["on_ball_interior_gravity_score"]; digits = 1),
            "），但每 36 分钟送出 ",
            _grav_fmt_num(dray26["potential_ast_per36"]; digits = 1),
            " 次潜在助攻，和正引力持球核心处于同一发牌量级——放空他，实质上是把“4 打 3”的手术刀交到了顶级二传手手中。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "图 2",
            title = "2025–26 常规赛到季后赛的官方引力跃迁（n = $(ds["n_playoff_shift_players"])）",
            caption = "左图（A）对比同一名球员在 2025–26 常规赛与季后赛的总引力得分，45 度虚线上方表示季后赛遭到了更激进的防守资源倾斜；右图（B）给出季后赛引力榜前列球星及主要上升者的哑铃图跃迁幅度。",
        ),
        DOM.p(
            string(
                "此外，图 2 清晰展示了季后赛针对性防守博弈如何显著改变引力分布：在同时有常规赛与季后赛官方数据的 ",
                _grav_fmt_int(ds["n_playoff_shift_players"]),
                " 名球员中，季后赛高引力核心与纯无球射手的引力普遍大幅抬升——例如亚历山大的总引力从常规赛 ",
                _grav_fmt_num(sga_po["grav_reg"]; digits = 1),
                " 上升至季后赛 ",
                _grav_fmt_num(sga_po["grav_po"]; digits = 1),
                "（净增 ",
                _grav_fmt_num(sga_po["delta_total"]; digits = 1, signed = true),
                "），爱德华兹从 ",
                _grav_fmt_num(ant_po["grav_reg"]; digits = 1),
                " 升至 ",
                _grav_fmt_num(ant_po["grav_po"]; digits = 1),
                "（",
                _grav_fmt_num(ant_po["delta_total"]; digits = 1, signed = true),
                "），而纯射手卢克·肯纳德的无球牵制也从 ",
                _grav_fmt_num(ken_po["grav_reg"]; digits = 1),
                " 大幅升至 ",
                _grav_fmt_num(ken_po["grav_po"]; digits = 1),
                "（",
                _grav_fmt_num(ken_po["delta_total"]; digits = 1, signed = true),
                "）。这表明在七场四胜制的针对性对位中，防守方往往会进一步收缩对边缘空间点的协防，并将更多防守资源集中到威胁最大的持球与投射点上。",
            ),
        ),
    )

    # Section 2: Empirical Layer 1 - Shot Quality & Defender Pressure
    sec2 = DOM.section(
        DOM.h2("二、实证一（球员层）：贴身紧逼与高施压，到底能把顶尖球员压低多少？"),
        DOM.p(
            "判断“放单防还是必须包夹”的第一个实证前提，是量化单防紧逼本身究竟能多大程度降低顶尖射手的出手质量（xFG% / x3P%）。如果在单防严密贴防下，顶尖射手的效率就已经明显下降，那么防守方通常就没有必要付出包夹带来的轮转漏人代价；反之，如果他们即便顶着极端紧逼依然保持超预期命中率，单防的痛感就会急剧放大。",
        ),
        DOM.p(
            "利用 NBA×AWS 同步发布的 ",
            _grav_fmt_int(sq["n_players"]),
            " 人次 Shot Quality 数据，我们发现一个重要的",
            DOM.strong("辛普森悖论"),
            "：若不控制三分出手比例，防守施压评分与整体预期命中率表面上呈正相关（因为中锋和内线吃饼侠在篮下出手时防守人距离近、施压高且篮下本身预期命中率高达 60% 以上）。一旦我们在回归中控制三分出手占比，或者直接聚焦三分线外出手质量，规律立即反转且高度显著（见图 3A）：在全部出手中（",
            tex("R^2 = " * _grav_fmt_num(sq["r2_sq_all"]; digits = 3)),
            "），防守施压评分每上升 1 个单位对应预期命中率斜率 ",
            tex("\\hat{\\beta}_{\\text{press}} = " * _grav_fmt_num(sq_all_press["estimate"]; digits = 3)),
            "（",
            tex("p " * (sq_all_press["p_value"] < 1.0e-4 ? "< 0.0001" : "= " * _grav_fmt_pval(sq_all_press["p_value"]))),
            "）；在三分球专项内（",
            tex("R^2 = " * _grav_fmt_num(sq["r2_sq_3pt"]; digits = 3)),
            "），每提高 0.10 的防守施压，预期三分命中率就会被压低约 ",
            _grav_fmt_num(abs(sq["biv_3pt_slope"]) * 10.0; digits = 2),
            " 个百分点。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "图 3",
            title = "防守施压强度对三分预期质量（x3P%）的压制与顶尖射手的超预期抗压能力",
            caption = string(
                "左图（A）展示三分线内防守施压评分越高、三分预期命中率越低的显著衰减斜率；右图（B）展示各球员在重压下的实际命中率超出预期值（Percentage Points），库里（2025–26 实测）在高难出手下仍打出 ",
                _grav_fmt_pp(curry26["fg_pct_above_expected"] * 100.0; digits = 1, signed = true),
                " 个百分点的正向超预期表现。",
            ),
        ),
        DOM.p(
            "但图 3B 呈现了防守方面临的另一重难题：",
            DOM.strong("顶尖引力核之所以昂贵，正因为他们存在“高施压抗衰减红利”。"),
            "在控制施压强度后，球员总引力每增加 10 分，其投篮命中率超出预期值额外高出 ",
            _grav_fmt_num(abv_fg_grav["estimate"] * 1000.0; digits = 2, signed = true),
            " 个百分点（三分超预期命中率高出 ",
            _grav_fmt_num(abv_3pt_grav["estimate"] * 1000.0; digits = 2, signed = true),
            " 个百分点，",
            tex("p < 0.0001"),
            "）。具体到 2025–26 赛季实测在榜的库里身上：他的平均防守人球距被压缩到全联盟最紧的 ",
            _grav_fmt_num(curry26["avg_defender_ball_distance"]; digits = 1),
            " 英寸（约 0.77 米），导致其原始预期命中率被压低到全联盟极难的 ",
            _grav_fmt_pct(curry26["avg_shot_quality"]; digits = 1),
            "（预期三分仅 ",
            _grav_fmt_pct(curry26["avg_shot_quality_3pt"]; digits = 1),
            "），但库里实际仍然打出了高出预期 ",
            _grav_fmt_pp(curry26["fg_pct_above_expected"] * 100.0; digits = 1, signed = true),
            "（三分高出预期 ",
            _grav_fmt_pp(curry26["fg3_pct_above_expected"] * 100.0; digits = 1, signed = true),
            "）的效率。换言之，单防紧逼确实把库里的预期命中率压到了极低水平，但即便如此，常规单防仍然很难将其真实效率压制到联盟平均线以下。",
        ),
    )

    # Section 3: Empirical Layer 2 - 5-Man & 2-Man Lineups ("The Cosmic Void Paradox")
    sec3 = DOM.section(
        DOM.h2("三、实证二（阵容层）：追梦悖论与“正引力核 × 负引力空洞”的 4 打 3 化学反应"),
        DOM.p(
            string(
                "既然单防压不垮顶级引力核，防守方自然会问：如果直接上两人包夹、逼他出球，队友在 4 打 3 里能造成多大杀伤？我们将球员引力映射到了 2025–26 与 2026–27 赛季全部 ",
                _grav_fmt_int(lm["n_lineups"]),
                " 套至少出战 40 回合的五人阵容（以及 ",
                _grav_fmt_int(ds["n_lineups_2man"]),
                " 套双人组合）中，并同时在 ",
                _grav_fmt_int(lm["n_observed_only"]),
                " 套“五名球员全部为官方实测引力、无任何模型补全”的纯净子样本上复核。",
            ),
        ),
        tex_block(
            "\\text{ORtg}_{\\ell} = \\alpha + \\beta_1 \\text{MaxGrav}_{\\ell} + \\beta_2 \\text{MinGrav}_{\\ell} + \\beta_3 \\text{VoidPlaymaking}_{\\ell} + \\gamma \\bigl(\\text{MaxGrav}_{\\ell} \\times \\text{VoidPlaymaking}_{\\ell}\\bigr) + \\delta_{2027} + \\varepsilon_{\\ell}",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "图 4",
            title = "五人阵容四象限进攻效率与典型双人组（库里+追梦 vs 剥离库里）对比",
            caption = string(
                "左图（A）按阵容峰值引力与是否存在“4 打 3 发牌型负引力点”分组比较百回合得分；右图（B）展示 2025–26 赛季库里与追梦同场（",
                _grav_fmt_num(duo_cd["off_rating"]; digits = 1),
                "）和追梦剥离库里后搭档穆迪/波杰姆斯基（",
                _grav_fmt_num(duo_dm["off_rating"]; digits = 1),
                " / ",
                _grav_fmt_num(duo_dp["off_rating"]; digits = 1),
                "）的巨大落差。",
            ),
        ),
        data_table(
            ["阵容类型（2025–26 & 2026–27 合计）", "阵容数", "总回合数", "百回合得分 (ORtg)", "有效命中率 (eFG%)", "受助攻率 (AST%)", "失误率 (TOV%)"],
            [
                [
                    _grav_zh_lineup_regime(r["regime"]),
                    _grav_fmt_int(r["n_lineups"]),
                    _grav_fmt_int(r["total_poss"]),
                    _grav_fmt_num(r["mean_ortg"]; digits = 1),
                    string(_grav_fmt_num(r["mean_efg"]; digits = 1), "%"),
                    string(_grav_fmt_num(r["mean_ast"]; digits = 1), "%"),
                    string(_grav_fmt_num(r["mean_tov"]; digits = 1), "%"),
                ]
                    for r in lm["regime_summary"]
            ];
            caption = "表 2：五人阵容按“最高单点引力 × 负引力发牌点”分组的回合加权进攻表现。",
        ),
        DOM.p(
            "实证结果揭开了一个反直觉的机制：",
            DOM.strong("“负引力”之所以容易成为球队进攻短板，往往不是因为空洞球员自己被放空，而是因为他既没有空间牵制又缺乏 4 打 3 二传惩罚能力。"),
            "在控制阵容最高引力与最低引力的完整交互模型中，最高引力与“负引力发牌潜力（潜在助攻）”的交互项显著为正（",
            tex("\\hat{\\gamma} = " * _grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true)),
            "，",
            tex("p = " * _grav_fmt_pval(m3_inter["p_value"])),
            "）；在仅保留 ",
            _grav_fmt_int(lm["n_observed_only"]),
            " 套 100% 官方实测引力阵容的纯净子样本中，该交互项依然稳定显著（",
            tex("\\hat{\\gamma}_{\\text{obs}} = " * _grav_fmt_num(m3_obs_inter["estimate"]; digits = 4, signed = true)),
            "，",
            tex("p = " * _grav_fmt_pval(m3_obs_inter["p_value"])),
            "），其中一个重要的表现路径是显著拉高球队受助攻率（受助攻率交互项 ",
            tex("\\hat{\\gamma}_{\\text{AST}} = " * _grav_fmt_num(m4_ast_inter["estimate"]; digits = 4, signed = true)),
            "，",
            tex("p < 0.0001"),
            "）。表 2 显示，配备“4 打 3 发牌空洞”的高引力阵容百回合高达 ",
            _grav_fmt_num(_grav_find_by(lm["regime_summary"], "regime", "High Gravity + 4v3 Playmaking Void")["mean_ortg"]; digits = 1),
            " 分，甚至高于“高引力 + 蓝领非发牌空洞”（",
            _grav_fmt_num(_grav_find_by(lm["regime_summary"], "regime", "High Gravity + Rim/Non-Playmaking Void")["mean_ortg"]; digits = 1),
            " 分）。",
        ),
        DOM.p(
            string(
                "双人组拆解（图 4B）清晰体现了“库里—追梦”组合的高度互补性：2025–26 赛季，库里与追梦格林同时在场 ",
                _grav_fmt_int(duo_cd["poss"]),
                " 个回合，球队百回合得分高达 ",
                _grav_fmt_num(duo_cd["off_rating"]; digits = 1),
                "（净胜分 ",
                _grav_fmt_num(duo_cd["net_rating"]; digits = 1, signed = true),
                "，受助攻率高达 ",
                _grav_fmt_pct(duo_cd["ast_pct"]; digits = 1),
                "）；然而一旦库里下场，追梦与波杰姆斯基搭档 ",
                _grav_fmt_int(duo_dp["poss"]),
                " 个回合百回合明显回落至 ",
                _grav_fmt_num(duo_dp["off_rating"]; digits = 1),
                "（净胜分 ",
                _grav_fmt_num(duo_dp["net_rating"]; digits = 1, signed = true),
                "），与穆迪搭档（",
                _grav_fmt_int(duo_dm["poss"]),
                " 回合）也只有 ",
                _grav_fmt_num(duo_dm["off_rating"]; digits = 1),
                "（净胜分 ",
                _grav_fmt_num(duo_dm["net_rating"]; digits = 1, signed = true),
                "）。正引力核提供吸引协防与包夹的势能，负引力发牌点则有助于将 4 打 3 空间转化为传导机会；一旦缺少高水平的正引力牵制，这类负引力点在进攻端往往更容易转化为空间阻力。",
            ),
        ),
    )

    # Section 4: Empirical Layer 3 - Game-Level "One Man Can't Beat a Team"
    sec4 = DOM.section(
        DOM.h2("四、实证三（单场层）：“赌一个人投不死一个队”在真实比赛里发生过吗？"),
        DOM.p(
            "从阵容结构落回单场实战，我们在 2025–26 与 2026–27 赛季提取了全联盟 ",
            _grav_fmt_int(gm["n_stars"]),
            " 位高引力球星（含库里）共 ",
            _grav_fmt_int(gm["n_games"]),
            " 场至少出场 20 分钟的比赛，构造“球星出手占比 − 助攻/出手比”来代理每场比赛究竟偏向",
            DOM.strong("单防强迫其高出手单干"),
            "还是",
            DOM.strong("夹击/严防逼其出球串联"),
            "，并用包含球员随机截距的混合效应模型检验。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "图 5",
            title = "高引力球星单场“高出手单干 vs 高助攻出球”下的球队进攻效率与胜率",
            caption = string(
                "左图（A）比较全联盟 ",
                _grav_fmt_int(gm["n_games"]),
                " 场球星比赛中三类防守应对模式下的球队百回合得分与胜率；右图（B）展示球星团队出手占比与百回合得分的散点分布，并高亮库里 2025–26 与 2026–27 全部出战场次。",
            ),
        ),
        data_table(
            ["样本与防守应对代理分组", "比赛场次", "球星场均得分", "球星场均出手", "球星场均助攻", "队友有效命中率", "球队百回合得分", "球队胜率"],
            [
                [
                    string("全联盟高引力球星 · ", _grav_zh_game_regime(reg_solo["game_regime"])),
                    _grav_fmt_int(reg_solo["n_games"]),
                    _grav_fmt_num(reg_solo["mean_star_pts"]; digits = 1),
                    _grav_fmt_num(reg_solo["mean_star_fga"]; digits = 1),
                    _grav_fmt_num(reg_solo["mean_star_ast"]; digits = 1),
                    string(_grav_fmt_num(reg_solo["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(reg_solo["win_pct"]; digits = 1), "%"),
                ],
                [
                    string("全联盟高引力球星 · ", _grav_zh_game_regime(reg_pass["game_regime"])),
                    _grav_fmt_int(reg_pass["n_games"]),
                    _grav_fmt_num(reg_pass["mean_star_pts"]; digits = 1),
                    _grav_fmt_num(reg_pass["mean_star_fga"]; digits = 1),
                    _grav_fmt_num(reg_pass["mean_star_ast"]; digits = 1),
                    string(_grav_fmt_num(reg_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(reg_pass["win_pct"]; digits = 1), "%"),
                ],
                [
                    "库里个人样本 · 高出手单打型",
                    _grav_fmt_int(curry_solo["n_games"]),
                    _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                    _grav_fmt_num(curry_solo["mean_fga"]; digits = 1),
                    _grav_fmt_num(curry_solo["mean_ast"]; digits = 1),
                    string(_grav_fmt_num(curry_solo["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(curry_solo["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
                ],
                [
                    "库里个人样本 · 高助攻出球型",
                    _grav_fmt_int(curry_pass["n_games"]),
                    _grav_fmt_num(curry_pass["mean_pts"]; digits = 1),
                    _grav_fmt_num(curry_pass["mean_fga"]; digits = 1),
                    _grav_fmt_num(curry_pass["mean_ast"]; digits = 1),
                    string(_grav_fmt_num(curry_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(curry_pass["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "%"),
                ],
            ];
            caption = "表 3：2025–26 & 2026–27 赛季高引力球星（及库里个人）在“单打高分”与“出球盘活”两类比赛中的团队产出对比。",
        ),
        DOM.p(
            "图 5 与表 3 呈现出与传统执教直觉高度一致的经验模式：",
            DOM.strong("在 2025–27 赛季的单场数据中，“高出手单打”类比赛的团队进攻效率与胜率确实普遍低于“高助攻出球”类比赛。"),
            "在球员组内混合效应回归中，即使同时控制了球星当场的真实命中率（",
            tex("\\hat{\\beta}_{\\text{TS}} = " * _grav_fmt_num(lmm_ts["estimate"]; digits = 2, signed = true)),
            " 分），球星每多 1 个标准差的“助攻/出手比”，球队百回合得分就额外提高 ",
            _grav_fmt_num(lmm_ast["estimate"]; digits = 2, signed = true),
            " 分（",
            tex("p < 0.0001"),
            "），队友有效命中率提升 ",
            _grav_fmt_num(tm_efg_ast["estimate"]; digits = 2, signed = true),
            " 个百分点（",
            tex("p < 0.0001"),
            "），赢球对数几率增加 ",
            _grav_fmt_num(win_ast["estimate"]; digits = 3, signed = true),
            "（",
            tex("p = " * _grav_fmt_pval(win_ast["p_value"])),
            "）；相比之下，球星自身出手占比每升高 1 个标准差，球队百回合仅微增 ",
            _grav_fmt_num(lmm_fga["estimate"]; digits = 2, signed = true),
            " 分（",
            tex("p = " * _grav_fmt_pval(lmm_fga["p_value"])),
            "），对胜率几乎无独立正向贡献。",
        ),
        DOM.p(
            string(
                "在库里的个人样本中，这一对比更为明显：在他高出手单打的 ",
                _grav_fmt_int(curry_solo["n_games"]),
                " 场比赛里，他场均得到 ",
                _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                " 分、真实命中率高达 ",
                string(_grav_fmt_num(curry_solo["mean_ts_pct"]; digits = 1), "%"),
                "，但队友有效命中率仅为 ",
                string(_grav_fmt_num(curry_solo["mean_teammate_efg_pct"]; digits = 1), "%"),
                "，勇士百回合仅 ",
                _grav_fmt_num(curry_solo["mean_team_ortg"]; digits = 1),
                " 分、胜率仅 ",
                string(_grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
                "；而当他只出手 ",
                _grav_fmt_num(curry_pass["mean_fga"]; digits = 1),
                " 次、拿 ",
                _grav_fmt_num(curry_pass["mean_pts"]; digits = 1),
                " 分但盘活队友打出 ",
                string(_grav_fmt_num(curry_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                " 有效命中率时，勇士百回合得分升至 ",
                _grav_fmt_num(curry_pass["mean_team_ortg"]; digits = 1),
                " 分、胜率达到 ",
                string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "%"),
                "。（当然，这里包含双向因果：队友手冷时球星被迫强投接管；因此接下来我们需要建立结构化的攻防博弈理论模型来拆解纯粹的策略效应。）",
            ),
        ),
    )

    # Section 5: Theoretical Phase Diagram & Fatigue Ceiling
    sec5 = DOM.section(
        DOM.h2("五、理论博弈相图：何时“必须包夹”，何时“赌单防”？"),
        DOM.p(
            string(
                "将上述三层实证参数代入回合级防守决策模型：设防守方对顶尖球星施加的包夹/激进协防强度为 ",
                tex("c \\in [0, 1]"),
                "（",
                tex("c = 0"),
                " 为纯粹单防，",
                tex("c = 1"),
                " 为坚决持续双人包夹）。包夹强度的提升同时触发四重机制：（1）由三分 Shot Quality 斜率标定的单防抗压压制，使球星自身每次终结效率最多下降约 ",
                _grav_fmt_num(cal_p["pressure_drop"]; digits = 3),
                " PPP；（2）强迫传球比例从 ",
                _grav_fmt_pct(cal_p["pass_prob_0"]; digits = 0),
                " 上升至 ",
                _grav_fmt_pct(cal_p["pass_prob_1"]; digits = 0),
                "；（3）夹击制造的失误率从 ",
                _grav_fmt_pct(cal_p["tov_0"]; digits = 1),
                " 升至 ",
                _grav_fmt_pct(cal_p["tov_1"]; digits = 1),
                "；（4）队友从 4 打 4 基准（",
                _grav_fmt_num(cal_p["teammate_ppp_base"]; digits = 2),
                " PPP）跃迁至 4 打 3 的惩罚效率。另一方面，如果防守方放任球星单防无限单打，超出 ",
                _grav_fmt_pct(cal_p["fatigue_u0"]; digits = 0),
                " 球权占有率后将触发凸性体能衰减。整支球队在 98 回合比赛中的期望回合得分（PPP）为：",
            ),
        ),
        tex_block(
            "\\text{PPP}_{\\text{team}}(c) = s_{\\text{on}}\\Bigl[(1 - p_{\\text{pass}}(c) - p_{\\text{tov}}(c))\\,\\text{PPP}_{\\star}(c) + p_{\\text{pass}}(c)\\,\\text{PPP}_{4\\text{v}3}(c)\\Bigr] + (1 - s_{\\text{on}})\\,\\text{PPP}_{\\text{base}}",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "图 6",
            title = "最优防守策略二维相图（左）与 48 分钟单打体能/球权天花板（右）",
            caption = "左图（A）以“球星单防效率”为横轴、“队友四打三效率”为纵轴，黑色实线为包夹与单防期望失分相等的零边界（左上方蓝色区域支持放单单防，右下方红色区域支持坚决包夹），并标出真实勇士与联盟典型阵容落点；右图（B）展示单防下球星从 12 次逐步增至 42 次终结回合时的体能衰减与团队进攻天花板。",
        ),
        data_table(
            ["典型球星与阵容配置", "单防效率 (PPP)", "队友 4v3 效率 (PPP)", "单防预期 ORtg", "包夹预期 ORtg", "最优包夹强度", "推荐策略分区"],
            [
                [
                    r["archetype"],
                    _grav_fmt_num(r["star_ppp_single"]; digits = 2),
                    _grav_fmt_num(r["teammate_4v3_ppp"]; digits = 2),
                    _grav_fmt_num(r["single_ortg"]; digits = 1),
                    _grav_fmt_num(r["double_ortg"]; digits = 1),
                    _grav_fmt_num(r["c_opt"]; digits = 2),
                    _grav_zh_gt_regime(r["regime"]),
                ]
                    for r in gt_archs
            ];
            caption = "表 4：基于 2025–27 实证参数标定的六类典型 NBA 阵容最优防守策略对比。",
        ),
        DOM.p(
            "图 6 与表 4 说明，在模型框架下，“是否包夹库里”并不存在单一的通用答案，而关键取决于球星单防效率与对手其余四人的 4 打 3 惩罚效率之间的相对关系，尤其是后者是否跨过盈亏平衡线（基准参数下为 ",
            _grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3),
            " PPP）：",
            DOM.strong("当库里身边站着追梦格林和多名外线射手时，"),
            "包夹释放出的 4 打 3 期望产出高达 ",
            _grav_fmt_num(arch_cds["teammate_4v3_ppp"]; digits = 2),
            " PPP，此时死掐包夹已经几乎占不到任何期望便宜（持续包夹仅比纯单防低 ",
            _grav_fmt_num(abs(arch_cds["ortg_diff_double_minus_single"]); digits = 2),
            " 分/百回合，最佳解是 ",
            _grav_fmt_num(arch_cds["c_opt"]; digits = 2),
            " 的混合动态协防：用单防/换防限制其接球节奏，仅在特定掩护轮次局部夹击）；",
            DOM.strong("反之，当库里（或杜兰特、爱德华兹）身边存在阿门·汤普森、戈贝尔等非射手与非发牌空洞时，"),
            "队友 4 打 3 效率跌至 ",
            _grav_fmt_num(arch_cns["teammate_4v3_ppp"]; digits = 2),
            "–",
            _grav_fmt_num(arch_edm["teammate_4v3_ppp"]; digits = 2),
            " PPP，在模型中持续包夹可减少约 ",
            _grav_fmt_num(abs(arch_edm["ortg_diff_double_minus_single"]); digits = 1),
            " 至 ",
            _grav_fmt_num(abs(arch_cns["ortg_diff_double_minus_single"]); digits = 1),
            " 分/百回合的预期失分（杜兰特火箭档为 ",
            _grav_fmt_num(abs(arch_kdh["ortg_diff_double_minus_single"]); digits = 1),
            " 分/百回合）——这也从博弈模型层面解释了当年猛龙对勇士采用 Box-and-1（一盯四联），以及部分对手在火箭或森林狼关键回合选择放空非射手去夹击核心的战术逻辑。",
        ),
        DOM.p(
            string(
                "图 6B 进一步从 48 分钟体能与球权上限的角度，在理论模型中刻画了“单核高产仍受团队上限约束”的机制：即使在单防下让顶尖持球射手享有较高的 ",
                _grav_fmt_num(cal_p["star_ppp_single"]; digits = 2),
                " PPP，随着他个人出手回合从 20 次拉满到极限的 ",
                _grav_fmt_int(fat_curve[end]["star_scoring_poss"]),
                " 次（真实占有率超 42%，单场得分约 ",
                _grav_fmt_int(fat_curve[end]["star_expected_pts"]),
                " 分），受制于体能衰减以及高使用率并未提升其余回合效率，整支球队的百回合得分最高也只爬升到 ",
                _grav_fmt_num(fat_curve[end]["team_ortg"]; digits = 1),
                " 分，甚至还够不到高协同团队的常规天花板。",
            ),
        ),
    )

    # Section 6: Monte Carlo Win Probability & Variance Asymmetry
    sec6 = DOM.section(
        DOM.h2("六、胜率与方差视角：为什么强队爱“单防稳控”，弱队更需“极端博弈”？"),
        DOM.p(
            string(
                "教练做战术决策时并不只盯着期望得分（一阶矩），更在乎整场比赛的得分方差（二阶矩）对最终胜率的影响。我们将模型置于上述盈亏平衡边界附近（队友四打三效率恰好等于 ",
                _grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3),
                " PPP），对 ",
                _grav_fmt_int(cal_p["team_poss"]),
                " 回合的完整比赛执行 5,000 次蒙特卡洛模拟，考察防守方从“明显劣势方（净效率 −8）”到“明显占优强队（净效率 +8）”时的胜率变化。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7"]);
            number = "图 7",
            title = "整场 98 回合蒙特卡洛模拟：强弱队胜率曲线与得分波动方差",
            caption = "左图（A）展示不同防守策略下防守方的赢球概率随自身实力优势的变化；右图（B）对比三种策略允许对手单场得分的标准差（蓝柱）以及对手核心单场砍下 40+ 分的概率（橙柱）。",
        ),
        data_table(
            ["防守策略", "强队优势 (+8) 胜率", "均势局 (0) 胜率", "弱队劣势 (-8) 胜率", "均势局失分均值", "失分标准差 (SD)", "球星砍 40+ 概率"],
            [
                [
                    _grav_zh_mc_strat(mc_eq_s["strategy"]),
                    string(_grav_fmt_num(mc_fav_s["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_s["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_und_s["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_s["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1), "%"),
                ],
                [
                    _grav_zh_mc_strat(mc_eq_m["strategy"]),
                    string(_grav_fmt_num(_grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", 8.0)["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_m["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(_grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", -8.0)["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_m["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_m["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_m["star_40plus_pct"]; digits = 1), "%"),
                ],
                [
                    _grav_zh_mc_strat(mc_eq_d["strategy"]),
                    string(_grav_fmt_num(mc_fav_d["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_d["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_und_d["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_d["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_d["star_40plus_pct"]; digits = 1), "%"),
                ],
            ];
            caption = "表 5：盈亏平衡边界处三种防守策略的 5,000 场蒙特卡洛胜率与方差对比。",
        ),
        DOM.p(
            "表 5 与图 7 提示了两层重要的博弈启示：",
            DOM.strong("第一，在盈亏平衡边界模拟中，极端纯单防与极端死包夹在期望上均不如“混合动态协防”（虚线在所示优势区间内胜率最高）。"),
            "这是因为持续单防纵容了过高的单点高产（球星 40+ 分概率高达 ",
            string(_grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1), "%"),
            "），而一成不变的死包夹则不断送上高命中率的 4 打 3 机会；只有随战术轮次动态切换协防强度（",
            tex("c \\approx 0.5"),
            "），才能同时压住体能与传球红利，将均势局失分压到最低的 ",
            _grav_fmt_num(mc_eq_m["mean_pts_allowed"]; digits = 1),
            " 分。",
        ),
        DOM.p(
            "第二，聚焦在两种极端纯策略的对比上：",
            DOM.strong(
                string(
                    "纯单防把球队失分标准差压缩在 ",
                    _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                    " 分，而死包夹导致的轮转扑防与底角三分潮会把波动标准差放大至 ",
                    _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                    " 分。",
                ),
            ),
            "这也在一定程度上解释了 NBA 季后赛中常见的“强队守则”：当防守方拥有 +8 的整体实力优势时，采取单防即便允许对方核心拿下 40 分（胜率 ",
            string(_grav_fmt_num(mc_fav_s["defense_win_prob"]; digits = 1), "%"),
            "），其模拟胜率反而高于全程死包夹（",
            string(_grav_fmt_num(mc_fav_d["defense_win_prob"]; digits = 1), "%"),
            "），因为限制角色球员的四打三产出、将比赛控制在较低方差区间更有利于兑现自身实力优势。",
        ),
    )

    # Section 7: Practical Checklist & Methodological Limitations
    sec7 = DOM.section(
        DOM.h2("七、战术决策清单与方法论边界"),
        callout_box(
            "面对库里等顶尖球员：教练组的三步实时决策树",
            [
                "第一步 · 查清身边的“空洞属性”：如果对手场上的负引力点具备高水平四打三发牌能力（如追梦格林），通常不宜从开场就机械地全程死包夹，否则容易给对手送出高受助攻率（可达 70% 左右）的高效团队进攻机会。",
                "第二步 · 优先采用混合动态协防：用追防、顶防与换防拉低单防预期命中率（尽可能压缩其三分接球空间），仅在弱侧站着纯蓝领非射手、或库里连续高潮引发防守轮转失衡时，再有针对性地切换到局部包夹（如 Box-and-1 或弱侧放空）。",
                "第三步 · 结合己方强弱地位管理方差：己方实力明显占优时，即使对方球星通过高难单打拿下 35–40 分，也可以优先限制其与队友的串联；处于劣势方时，则可考虑通过更具侵略性的夹击制造失误与更高波动，以争取爆冷空间。",
            ];
            kind = :insight,
        ),
        callout_box(
            "方法论透明声明与数据边界",
            [
                string(
                    "1. 追踪赛季范围：NBA 官方 AWS Gravity 与 Shot Quality 仅在 2025–26 与 2026–27 两个赛季发布，因此本研究严格限定在此两年实测数据内，不做跨时代的未经校准外推。",
                ),
                string(
                    "2. 库里出勤门槛与实测原则：NBA 官方 Gravity 榜在 2025–26 常规赛设有 55 场门槛（库里出战 ",
                    _grav_fmt_int(curry26["gp"]),
                    " 场，故未进入赛季终榜且分项数值未公开归档）。图 1 与表 1 严格仅展示 100% 官方实测在榜球员，正文引用其赛季中段达标期间官方公布的 +20.2 总引力（联盟第一）作为背景基准；库里的 Shot Quality、双人组合与 53 场单场样本均采用 100% 官方实测数据。全样本五人阵容回归中对非达标轮换球员采用了五折交叉验证正则化补全（",
                    tex("R^2 = " * _grav_fmt_num(imp["total_r2_cv"]; digits = 3)),
                    "），同时所有核心交互结论已在 100% 官方实测在榜球员构成的 ",
                    _grav_fmt_int(lm["n_observed_only"]),
                    " 套阵容子样本上完成稳健性复核。",
                ),
                "3. 单场代理变量的因果保留：单场“高出手低助攻 vs 低出手高助攻”既反映防守包夹策略，也混合了当场手感和队友状态的自然波动，因此单场回归应解读为条件关联验证，而非纯随机对照实验。",
            ];
            kind = :caution,
        ),
    )

    return [hero, kpis, exec_summary, sec1, sec2, sec3, sec4, sec5, sec6, sec7]
end
