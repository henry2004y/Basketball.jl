# Canonical Chinese article builder for Topic 7:
# Jonathan Kuminga Career Fit ("淮北为枳、淮南为橘") & NBA Fair Market Salary Valuation

function _kum_zh_stint(lbl::AbstractString)
    lbl == "2021-22 GSW" && return "2021–22 勇士"
    lbl == "2022-23 GSW" && return "2022–23 勇士"
    lbl == "2023-24 GSW" && return "2023–24 勇士"
    lbl == "2024-25 GSW" && return "2024–25 勇士"
    lbl == "2025-26 GSW" && return "2025–26 勇士"
    lbl == "2025-26 ATL (Reg)" && return "2025–26 老鹰（常规赛）"
    lbl == "2025-26 ATL (PO)" && return "2025–26 老鹰（季后赛）"
    lbl == "2026-27 MIN" && return "2026–27 森林狼"
    return String(lbl)
end

function _kum_zh_model(m::AbstractString)
    m == "Vet_2026_Pricing" && return "2025–26 老将市场定价模型"
    m == "Vet_2027_Live" && return "2026–27 实时表现定价模型"
    m == "Full_2026_RookieCtrl" && return "全联盟含新秀红利对照模型"
    m == "Comp_Median_12" && return "12 位近似侧翼合同中位数"
    m == "Triangulated_Consensus" && return "三口径算术均值"
    m == "Model_Consensus" && return "双模型反事实均值"
    return String(m)
end

function _kum_zh_scenario(s::AbstractString)
    s == "1. 2023-24 GSW Breakout" && return "情景一：2023–24 勇士突破期"
    s == "2. 2024-25 GSW Over-Usage Dip" && return "情景二：2024–25 勇士高持球滑坡期"
    s == "2b. 2025-26 Combined (Pre-FA)" && return "情景二乙：2025–26 自由市场前合计"
    s == "3. 2026-27 MIN Current (Actual)" && return "情景三：2026–27 森林狼当前实产"
    s == "4. 2026-27 MIN Ceiling (SQ Reversion)" && return "情景四：2026–27 森林狼上限（两分终结回归预期）"
    return String(s)
end

function _kum_zh_playtype(pt::AbstractString)
    pt == "Spotup" && return "定点接球投射"
    pt == "Transition" && return "转换快攻"
    pt == "Cut" && return "空切终结"
    pt == "Postup" && return "低位背身单打"
    pt == "OffRebound" && return "进攻篮板二次进攻"
    pt == "Isolation" && return "单挑孤立单打"
    pt == "PRBallHandler" && return "挡拆持球人"
    pt == "Handoff" && return "手递手配合"
    pt == "OffScreen" && return "无球绕掩护"
    return String(pt)
end

function kuminga_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    car = res["career"]
    eco = res["ecosystem"]
    mods = res["models"]
    val = res["valuation"]
    figs = res["figures"]

    stints = car["stints"]
    s22 = _kum_find_by(stints, "stint_label", "2021-22 GSW")
    s24 = _kum_find_by(stints, "stint_label", "2023-24 GSW")
    s25 = _kum_find_by(stints, "stint_label", "2024-25 GSW")
    s26g = _kum_find_by(stints, "stint_label", "2025-26 GSW")
    s26a = _kum_find_by(stints, "stint_label", "2025-26 ATL (Reg)")
    s26p = _kum_find_by(stints, "stint_label", "2025-26 ATL (PO)")
    s27 = _kum_find_by(stints, "stint_label", "2026-27 MIN")

    pt_sum = car["playtype_summary"]
    pt25 = _kum_find_by(pt_sum, "season", 2025)
    pt26 = _kum_find_by(pt_sum, "season", 2026)
    pt27 = _kum_find_by(pt_sum, "season", 2027)

    sd = car["shot_diet"]
    sd25 = _kum_find_by(sd, "season", 2025)
    sd27 = _kum_find_by(sd, "season", 2027)
    sq27 = car["shot_quality_2027"]
    gr27 = car["gravity_2027"]

    # LMM & Oaxaca & Changers lookups
    lmm_coefs = mods["role_lmm_coefs"]
    lmm_sec_w = _kum_find_by2(lmm_coefs, "model", "LMM_TS_Wings", "term", "sec_c")
    lmm_usg_w = _kum_find_by2(lmm_coefs, "model", "LMM_TS_Wings", "term", "usg_10")
    lmm_rel_ts = _kum_find_by2(lmm_coefs, "model", "LMM_RelNetRtg", "term", "ts_pp")
    lmm_rel_tov = _kum_find_by2(lmm_coefs, "model", "LMM_RelNetRtg", "term", "tov_pp")

    oax = filter(r -> r["comparison"] == "2026_GSW_to_2027_MIN", mods["oaxaca_decomposition"])
    oax_base = _kum_find_by(oax, "component", "1. Reference Baseline (GSW)")
    oax_eco = _kum_find_by(oax, "component", "2. Team Ecosystem (Off-Court Strength)")
    oax_role = _kum_find_by(oax, "component", "3. Role & Shot-Diet Compression")
    oax_ts = _kum_find_by(oax, "component", "4. Scoring Efficiency (Game TS%)")
    oax_fit = _kum_find_by(oax, "component", "5. Pure MIN Tactical Fit Residual")
    oax_tgt = _kum_find_by(oax, "component", "6. Target Observed (2026-27 MIN)")

    gm_coefs = mods["game_decomp_coefs"]
    gm_ts_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "game_ts_pp")
    gm_tov_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "tov_per36")
    gm_min_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "is_min")

    chg = mods["kuminga_gsw_to_min_changer"]

    # Valuation lookups
    cv26 = _kum_find_by(val["cv_summary"], "model", "Vet_2026_Pricing")
    cv27 = _kum_find_by(val["cv_summary"], "model", "Vet_2027_Live")
    csum = val["comps_summary"]
    ladder = val["valuation_ladder"]
    val_24 = _kum_find_by2(ladder, "scenario", "1. 2023-24 GSW Breakout", "method", "Vet_2026_Pricing")
    val_25 = _kum_find_by2(ladder, "scenario", "2. 2024-25 GSW Over-Usage Dip", "method", "Vet_2026_Pricing")
    val_26pre = _kum_find_by2(ladder, "scenario", "2b. 2025-26 Combined (Pre-FA)", "method", "Vet_2026_Pricing")
    val_27_m26 = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Vet_2026_Pricing")
    val_27_m27 = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Vet_2027_Live")
    val_27_comp = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Comp_Median_12")
    val_27_cons = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Triangulated_Consensus")
    val_ceil_cons = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Model_Consensus")
    val_ceil_m26 = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Vet_2026_Pricing")
    val_ceil_m27 = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Vet_2027_Live")

    hero = DOM.section(
        DOM.span("专题研究 07 · 球员体系适配与市场估值"; class = "topic-badge"),
        DOM.h1("“淮北为枳、淮南为橘”？乔纳森·库明加的体系适配拆解与 NBA 公允身价评估（2021–2027）"; class = "article-title"),
        DOM.p(
            "命运往往带着奇异的闭环：2021 年金州勇士用来自明尼苏达森林狼的 7 号签选中乔纳森·库明加；五年后，经历勇士轮换起伏、老鹰短暂中转并被拒绝 2,430 万美元球队选项，他以 606 万美元加盟森林狼并坐稳主力首发、打出亮眼正负值。这究竟是“换个水土就能成橘”的生态红利，还是战术降权后的真实蜕变？按联盟统计，他如今究竟值多少钱？";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "追踪样本：2021–22 至 2026–27 共 6 个 NBA 赛季 · ",
                _kum_fmt_int(ds["n_kuminga_reg_games"]),
                " 场库明加常规赛逐场日志 · ",
                _kum_fmt_int(ds["n_lmm_obs"]),
                " 条联盟追踪观测 · ",
                _kum_fmt_int(ds["n_contracts"]),
                " 份 2026–27 赛季官方球员合约",
            );
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "2026–27 森林狼在场净效率",
                value = string(_kum_fmt_num(s27["net_rating"]; digits = 1, signed = true)),
                note = string(
                    "较上季勇士（",
                    _kum_fmt_num(s26g["net_rating"]; digits = 1, signed = true),
                    "）暴涨 ",
                    _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                    "；但扣除球队基准后相对净提升为 ",
                    _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                ),
            ),
            (
                label = "战术降权与角色压缩",
                value = string(_kum_fmt_pct(s26g["usg_pct"]; digits = 1), " → ", _kum_fmt_pct(s27["usg_pct"]; digits = 1)),
                note = string(
                    "单打/持球挡拆占比由 ",
                    _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                    " 砍至 ",
                    _kum_fmt_pct(pt27["self_creation_share"]; digits = 1),
                    "，接球三分命中率飙至 ",
                    _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                ),
            ),
            (
                label = "公允年薪估值",
                value = string(_kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2)),
                note = string(
                    "占工资帽 ",
                    _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                    "（对比实际年薪 \$6.06M，剩余价值 ",
                    _kum_fmt_usd_m(val_27_cons["surplus_m"]; digits = 2, signed = true),
                    "/年）",
                ),
            ),
            (
                label = "老将定价交叉验证",
                value = string("log-R² = ", _kum_fmt_num(cv26["r2_log_cv"]; digits = 3)),
                note = string(
                    "基于 ",
                    _kum_fmt_int(cv26["n_players"]),
                    " 名非新秀红利老将；12 名近似侧翼年薪中位数 ",
                    _kum_fmt_usd_m(csum["median_salary_m"]; digits = 2),
                ),
            ),
        ]
    )

    exec_summary = callout_box(
        "核心研究结论：一半是“森林狼水土红利”，一半是“自我降权适配”",
        [
            string(
                "1. 森林狼时期的起色有硬核实据，但并非全盘蜕变：库明加在 2026–27 赛季森林狼场均出战 ",
                _kum_fmt_num(s27["mpg"]; digits = 1),
                " 分钟，三分命中率创生涯新高（",
                _kum_fmt_pct(s27["fg3_pct"]; digits = 1),
                "），失误率压至 ",
                _kum_fmt_pct(s27["tov_pct"]; digits = 1),
                "，在场防守效率达到 ",
                _kum_fmt_num(s27["def_rating"]; digits = 1),
                "、净效率 ",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                "。然而拆解出手结构会发现，他的真实命中率仍只有 ",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                "（低于联盟均值），罚球仅 ",
                _kum_fmt_pct(s27["ft_pct"]; digits = 1),
                "，且 NBA 官方光学追踪显示他的两分命中率（",
                _kum_fmt_pct(sq27["fg2_pct"]; digits = 1),
                "）比预期出手质量（",
                _kum_fmt_pct(sq27["avg_shot_quality_2pt"]; digits = 1),
                "）低了整整 ",
                _kum_fmt_pp(100.0 * sq27["fg2_pct_above_expected"]; digits = 1),
                "。",
            ),
            string(
                "2. “淮北为枳、淮南为橘”的定量拆分：对比全联盟 ",
                _kum_fmt_int(ds["n_team_changers"]),
                " 人次跨队转换样本，库明加从勇士到森林狼的原始净效率暴涨（",
                _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                "，联盟前 ",
                _kum_fmt_num(100.0 * (1.0 - chg["pct_rank_delta_net"]); digits = 1),
                "%）中，有 ",
                _kum_fmt_num(chg["delta_team_net"]; digits = 1),
                " 分直接来自两支球队本身基础实力的落差；扣除球队基线后，他的相对净效率净提升为 ",
                _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                "（仍位列换队样本第 ",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_rel_net"]; digits = 1),
                " 百分位）。配合 NBA×AWS 引力与逐场 Oaxaca 拆解，森林狼之所以能“养活”他，关键在于把他的角色从勇士晚期低效的自主单打（",
                _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                " 占比、",
                _kum_fmt_num(pt26["self_creation_ppp"]; digits = 2),
                " PPP）强制压缩为终结与底角接球点（",
                _kum_fmt_pct(pt27["finishing_share"]; digits = 1),
                " 占比、接球三分 ",
                _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                "），并用戈贝尔、麦克丹尼尔斯与拉梅洛·鲍尔替他兜住防守和发牌下限。",
            ),
            string(
                "3. 他到底值多少钱？结合 2025–26 老将市场定价（",
                _kum_fmt_usd_m(val_27_m26["fair_salary_m"]; digits = 2),
                "）、2026–27 实时表现定价（",
                _kum_fmt_usd_m(val_27_m27["fair_salary_m"]; digits = 2),
                "）以及 12 名同年龄段近似侧翼合同中位数（",
                _kum_fmt_usd_m(val_27_comp["fair_salary_m"]; digits = 2),
                "），库明加当前产出的公允市场身价约为 ",
                _kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2),
                "（占工资帽 ",
                _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                "），主力区间落在 \$1,600 万至 \$2,200 万之间；若两分终结回归预期，上限约为 ",
                _kum_fmt_usd_m(val_ceil_cons["fair_salary_m"]; digits = 2),
                "。这解释了为何老鹰拒绝执行其 \$2,430 万球队选项、勇士当年拒绝 \$3,000 万要价，也说明森林狼仅用 \$606 万签约是一笔每年赚取约 ",
                _kum_fmt_usd_m(val_27_cons["surplus_m"]; digits = 2),
                " 剩余价值的高性价比签约，也意味着他明年夏天大概率会跳出 \$637 万的球员选项。",
            ),
        ];
        kind = :verdict,
    )

    # Section 1: 6-year 3-team trajectory
    stint_rows = [
        [
            _kum_zh_stint(r["stint_label"]),
            string(r["gp"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_pct(r["fg3_pct"]; digits = 1),
            _kum_fmt_pct(r["ft_pct"]; digits = 1),
            _kum_fmt_pct(r["tov_pct"]; digits = 1),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_num(r["rel_net_rating"]; digits = 1, signed = true),
        ] for r in stints
    ]

    sec1 = [
        DOM.h2("一、六年三队生涯轨迹：森林狼究竟好在哪里，短板又藏在哪里？"),
        DOM.p(
            "要评判库明加在森林狼是否真的“打出来了”，不能只看一两场集锦或单月胜负，而必须把他在勇士的五个赛季（含 2025–26 赛季中期离队前的 20 场）、老鹰的常规赛与季后赛过渡期，以及本赛季森林狼的前 24 场放在同一套标准化口径下对照。表 1 根据逐场日志拆分了 2025–26 赛季勇士与老鹰两个阶段，完整还原了他六年八个阶段的产出与效率曲线。",
        ),
        data_table(
            ["阶段", "场次", "时间", "得分", "球权率", "真实命中", "三分%", "罚球%", "失误%", "在场进攻", "在场防守", "净效率", "相对球队"],
            stint_rows;
            caption = "表 1：库明加职业生涯八个阶段全指标对比（2025–26 常规赛按逐场日志拆分勇士与老鹰两段；“相对球队”为球员在场净效率减去同期球队整体净效率）。",
        ),
        DOM.p(
            string(
                "从表 1 与图 1 可以清晰看出一个经常被球迷记忆美化的事实：库明加在勇士并非“一直没机会”，而是曾经历过一段极明显的“错位膨胀与效率塌方”。2023–24 赛季他场均出战 ",
                _kum_fmt_num(s24["mpg"]; digits = 1),
                " 分钟、以 ",
                _kum_fmt_pct(s24["usg_pct"]; digits = 1),
                " 球权率砍下 ",
                _kum_fmt_num(s24["ppg"]; digits = 1),
                " 分且真实命中率高达 ",
                _kum_fmt_pct(s24["ts_pct"]; digits = 1),
                "；但随后的 2024–25 赛季以及 2025–26 赛季前 20 场在勇士，当他试图迈向高持球核心（球权率升至 ",
                _kum_fmt_pct(s25["usg_pct"]; digits = 1),
                " 甚至 ",
                _kum_fmt_pct(s26g["usg_pct"]; digits = 1),
                "）时，真实命中率骤降至 ",
                _kum_fmt_pct(s25["ts_pct"]; digits = 1),
                " 与 ",
                _kum_fmt_pct(s26g["ts_pct"]; digits = 1),
                "，2025–26 在勇士的失误率高达 ",
                _kum_fmt_pct(s26g["tov_pct"]; digits = 1),
                "，在场净效率跌至 ",
                _kum_fmt_num(s26g["net_rating"]; digits = 1, signed = true),
                "。",
            ),
        ),
        DOM.p(
            string(
                "转投森林狼后，数据呈现出极为鲜明的“两极对照”：积极的一面是角色明显理顺：场均出场 ",
                _kum_fmt_num(s27["mpg"]; digits = 1),
                " 分钟创生涯新高，三分命中率提升至 ",
                _kum_fmt_pct(s27["fg3_pct"]; digits = 1),
                "，失误率回落到 ",
                _kum_fmt_pct(s27["tov_pct"]; digits = 1),
                "，防守端随队打出 ",
                _kum_fmt_num(s27["def_rating"]; digits = 1),
                " 的在场防守效率，净效率达到 ",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                "（累计正负值 ",
                _kum_fmt_num(s27["total_pm"]; digits = 0, signed = true),
                "）。但冷静的一面同样刺眼：他的球权率压缩到 ",
                _kum_fmt_pct(s27["usg_pct"]; digits = 1),
                "，场均得分 ",
                _kum_fmt_num(s27["ppg"]; digits = 1),
                " 分（每 36 分钟仅 ",
                _kum_fmt_num(s27["pts_per36"]; digits = 1),
                " 分为生涯最低），真实命中率仍只有 ",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                "，罚球命中率 ",
                _kum_fmt_pct(s27["ft_pct"]; digits = 1),
                " 依然是隐患，且个人综合影响力指标（PIE = ",
                _kum_fmt_pct(s27["pie"]; digits = 1),
                "）甚至低于此前在勇士 2023–25 赛季的 ",
                _kum_fmt_pct(s24["pie"]; digits = 1),
                "–",
                _kum_fmt_pct(s25["pie"]; digits = 1),
                "。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "图 1",
            title = "库明加生涯八阶段球权使用率、投篮效率与在场净效率轨迹",
            caption = "左图对比球权使用率（USG%）、真实命中率（TS%）与三分命中率（3P%）的走势；右图对比各阶段球员在场净效率与球队同期整体净效率基准。森林狼时期实现了三分回暖与净效率跃升，但真实命中率仍未回到 2021–24 水平。",
        ),
    ]

    # Section 2: Role compression, Synergy playtypes, Shot Quality & Gravity
    pt_rows = [
        [
            string(r["season"] - 1, "–", lpad(mod(r["season"], 100), 2, '0')),
            r["team_abbreviation"],
            _kum_fmt_int(r["total_poss"]),
            _kum_fmt_pct(r["self_creation_share"]; digits = 1),
            _kum_fmt_num(r["self_creation_ppp"]; digits = 2),
            _kum_fmt_pct(r["finishing_share"]; digits = 1),
            _kum_fmt_num(r["finishing_ppp"]; digits = 2),
            _kum_fmt_num(r["overall_ppp"]; digits = 2),
        ] for r in pt_sum
    ]

    # Add 2027 Synergy details table for key playtypes
    pt27_det = filter(r -> r["season"] == 2027, car["playtype_details"])
    pt27_rows = [
        [
            _kum_zh_playtype(r["play_type"]),
            _kum_fmt_int(r["poss"]),
            _kum_fmt_pct(r["poss_share"]; digits = 1),
            _kum_fmt_num(r["ppp"]; digits = 3),
            _kum_fmt_pct(r["percentile"]; digits = 1),
            _kum_fmt_pct(r["efg_pct"]; digits = 1),
            _kum_fmt_pct(r["tov_poss_pct"]; digits = 1),
        ] for r in pt27_det
    ]

    sec2 = [
        DOM.h2("二、角色重塑与空间引力解剖：从“强行持球核心”退回“高机动终结点”"),
        DOM.p(
            "库明加为什么在勇士末期看起来越来越挣扎，到森林狼却显得顺畅许多？NBA 光学追踪与 Synergy 进攻方式拆解给出了最直接的机械答案：两支球队交给他的是完全相反的战术脚本。",
        ),
        data_table(
            ["赛季", "球队", "追踪回合", "自主单打占比", "自主单打 PPP", "无球/终结占比", "无球/终结 PPP", "整体 PPP"],
            pt_rows;
            caption = "表 2：Synergy 进攻方式结构演进（自主单打 = 孤立单打 + 持球挡拆 + 低位背身；无球/终结 = 转换快攻 + 定点 + 空切 + 二次进攻）。",
        ),
        DOM.p(
            string(
                "在勇士最后两个赛季，库明加的自主持球开发比例从 2022–23 赛季的 ",
                _kum_fmt_pct(_kum_find_by(pt_sum, "season", 2023)["self_creation_share"]; digits = 1),
                " 一路膨胀到 2024–25 赛季的 ",
                _kum_fmt_pct(pt25["self_creation_share"]; digits = 1),
                " 和 2025–26 赛季的 ",
                _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                "。然而他在自主开发回合的每次回合得分（PPP）分别只有 ",
                _kum_fmt_num(pt25["self_creation_ppp"]; digits = 2),
                " 与 ",
                _kum_fmt_num(pt26["self_creation_ppp"]; digits = 2),
                " 分，远低于联盟平均进攻效率（约 1.00 PPP）。与此同时，他每次触球时长高达 ",
                _kum_fmt_num(s25["sec_per_touch"]; digits = 2),
                " 秒（2024–25），运球急停跳投占比飙升到 ",
                _kum_fmt_pct(sd25["pu_share_fga"]; digits = 1),
                "，而急停跳投有效命中率却只有 ",
                _kum_fmt_pct(sd25["pu_efg_pct"]; digits = 1),
                "。在勇士强调“0.5 秒快速决策与传切”的体系里，这种长持球停顿与低效中距离很容易与球队的进攻节奏产生摩擦。",
            ),
        ),
        DOM.p(
            string(
                "反观本赛季森林狼，教练组把他的触球时长一刀砍到 ",
                _kum_fmt_num(s27["sec_per_touch"]; digits = 2),
                " 秒（每次触球仅 ",
                _kum_fmt_num(s27["drib_per_touch"]; digits = 2),
                " 次运球），自主单打占比回落到 ",
                _kum_fmt_pct(pt27["self_creation_share"]; digits = 1),
                "，无球/终结回合比重回升至 ",
                _kum_fmt_pct(pt27["finishing_share"]; digits = 1),
                "。在投篮结构上，他的受助攻率从 ",
                _kum_fmt_pct(_kum_find_by(sd, "season", 2026)["pct_ast_fgm"]; digits = 1),
                "–",
                _kum_fmt_pct(sd25["pct_ast_fgm"]; digits = 1),
                " 跃升至 ",
                _kum_fmt_pct(sd27["pct_ast_fgm"]; digits = 1),
                "，接球三分占全部三分的 ",
                _kum_fmt_pct(sd27["cs_share_3pa"]; digits = 1),
                "，接球三分命中率飙升到 ",
                _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                "（接球有效命中率 ",
                _kum_fmt_pct(sd27["cs_efg_pct"]; digits = 1),
                "），同时几乎戒掉了低效急停跳投（占比降为 ",
                _kum_fmt_pct(sd27["pu_share_fga"]; digits = 1),
                "，有效命中率 ",
                _kum_fmt_pct(sd27["pu_efg_pct"]; digits = 1),
                "）。",
            ),
        ),
        data_table(
            ["2026–27 森林狼进攻方式", "回合数", "占比", "PPP", "联盟百分位", "有效命中%", "失误率"],
            pt27_rows;
            caption = "表 3：2026–27 赛季森林狼时期库明加 Synergy 各项进攻方式明细。定点接球与空切表现极佳，但孤立单打与背身效率依然垫底。",
        ),
        DOM.p(
            string(
                "更耐人寻味的是 2026–27 赛季 NBA×AWS 官方出手质量（Shot Quality）与空间引力（Gravity）数据（见图 2 右图）。一方面，森林狼为他创造了极高水准的出手机会：整体预期出手质量高达 ",
                _kum_fmt_pct(sq27["avg_shot_quality"]; digits = 1),
                "（联盟第 ",
                _kum_fmt_num(100.0 * sq27["sq_pct_rank"]; digits = 1),
                " 百分位），预期三分质量达 ",
                _kum_fmt_pct(sq27["avg_shot_quality_3pt"]; digits = 1),
                "，他实际命中 ",
                _kum_fmt_pct(sq27["fg3_pct"]; digits = 1),
                "，基本兑现了空间红利（",
                _kum_fmt_pp(100.0 * sq27["fg3_pct_above_expected"]; digits = 1, signed = true),
                "）。但另一方面，他的两分预期质量虽高达 ",
                _kum_fmt_pct(sq27["avg_shot_quality_2pt"]; digits = 1),
                "，实际两分却只投出 ",
                _kum_fmt_pct(sq27["fg2_pct"]; digits = 1),
                "（低于预期 ",
                _kum_fmt_pp(100.0 * sq27["fg2_pct_above_expected"]; digits = 1),
                "），说明他离开勇士后尚未充分转化为高效的篮下终结者；而在空间引力上，他的总引力分为 ",
                _kum_fmt_num(gr27["gravity_score"]; digits = 2, signed = true),
                "（279 名达标球员中第 ",
                _kum_fmt_num(100.0 * gr27["gravity_pct_rank"]; digits = 1),
                " 百分位），其中无球外线引力为 ",
                _kum_fmt_num(gr27["off_ball_perimeter"]; digits = 2, signed = true),
                "（第 ",
                _kum_fmt_num(100.0 * gr27["off_perim_pct_rank"]; digits = 1),
                " 百分位），但持球外线引力为 ",
                _kum_fmt_num(gr27["on_ball_perimeter"]; digits = 2, signed = true),
                "（仅第 ",
                _kum_fmt_num(100.0 * gr27["on_perim_pct_rank"]; digits = 1),
                " 百分位），持球内线引力更是 ",
                _kum_fmt_num(gr27["on_ball_interior"]; digits = 2, signed = true),
                "。换言之，防守方尊重他接球三分的站位，却依然放空他持球强攻的威胁，这也解释了为什么森林狼更倾向于让他担任无球终结点而非持球发牌手。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "图 2",
            title = "库明加战术占比演变（2021–27）与 2026–27 官方出手质量/空间引力画像",
            caption = "左图显示 2026–27 赛季森林狼将其自主单打占比从 43.6% 压缩回 20.8%，无球/终结占比回升至 70.6%；右图显示其三分命中率（38.5%）紧贴预期出手质量（38.3%），但两分严重低于预期（47.9% vs 59.4%），且引力呈现“无球正、持球负”结构。",
        ),
    ]

    # Section 3: "淮北为枳、淮南为橘" empirical decomposition
    peer_rows = [
        [
            r["player_name"],
            string(r["gp"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_pct(r["pie"]; digits = 1),
            _kum_fmt_num(r["plus_minus"]; digits = 0, signed = true),
        ] for r in first(eco["min_peers"], min(10, length(eco["min_peers"])))
    ]

    duo_picks = filter(r -> r["season"] >= 2026, eco["kuminga_duos"])
    sort!(duo_picks, by = r -> (r["team_abbreviation"], -r["poss"]))
    duo_rows = [
        [
            string(r["season"] - 1, "–", lpad(mod(r["season"], 100), 2, '0')),
            r["team_abbreviation"],
            r["partner_name"],
            _kum_fmt_int(r["poss"]),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_num(r["partner_net"]; digits = 1, signed = true),
            _kum_fmt_num(r["partner_adj_residual"]; digits = 1, signed = true),
        ] for r in first(duo_picks, min(14, length(duo_picks)))
    ]

    oax_rows = [
        [
            r["component"] == "1. Reference Baseline (GSW)" ? "1. 参照基准（2025–26 勇士场均正负值）" :
                r["component"] == "2. Team Ecosystem (Off-Court Strength)" ? "2. 球队生态贡献（同场替补/离场净胜分控制）" :
                r["component"] == "3. Role & Shot-Diet Compression" ? "3. 角色与出手结构压缩（球权、三分占比、失误）" :
                r["component"] == "4. Scoring Efficiency (Game TS%)" ? "4. 单场个人得分效率（TS%）变化" :
                r["component"] == "5. Pure MIN Tactical Fit Residual" ? "5. 森林狼纯体系适配残差（阵型与防守拓扑）" :
                "6. 目标实测（2026–27 森林狼场均正负值）",
            _kum_fmt_num(r["value"]; digits = 2, signed = true),
            isnothing(r["share_of_jump"]) ? "—" : _kum_fmt_pct(r["share_of_jump"]; digits = 1),
        ] for r in oax
    ]

    sec3 = [
        DOM.h2("三、“淮北为枳、淮南为橘”实证拆解：究竟是体系抬举，还是个人觉醒？"),
        DOM.p(
            "要科学回答这是否是一个“淮北为枳、淮南为橘”的故事，我们必须避免把球队的赢球直接当成个人的功劳。我们从四个递进的实证维度来做分层拆解：（1）森林狼与勇士的整体防守生态落差；（2）双人阵容“队友质量控制”残差审计；（3）294 场常规赛逐场回归的 Oaxaca–Blinder 均值分解；以及（4）六年 2,295 条联盟纵向混合效应模型与 506 人次跨队球员基准检验。",
        ),
        DOM.h3("3.1 球队生态对照：从进攻至上的五小传切，走进联盟顶尖防守矩阵"),
        DOM.p(
            string(
                "2025–26 赛季勇士是一支常规赛 37 胜 45 负、净效率 ",
                _kum_fmt_num(_kum_find_by2(eco["team_history"], "season", 2026, "team_abbreviation", "GSW")["net_rating"]; digits = 1),
                "（防守效率 ",
                _kum_fmt_num(_kum_find_by2(eco["team_history"], "season", 2026, "team_abbreviation", "GSW")["def_rating"]; digits = 1),
                "）的衰落型传切队，全队极度依赖 ",
                _kum_fmt_pct(_kum_find_by2(eco["team_history"], "season", 2026, "team_abbreviation", "GSW")["ast_pct"]; digits = 1),
                " 的超高助攻率维系进攻；而 2026–27 赛季森林狼前 ",
                string(_kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")["gp"]),
                " 场取得 ",
                string(_kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")["w"]),
                " 胜 ",
                string(_kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")["l"]),
                " 负，防守效率高达 ",
                _kum_fmt_num(_kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")["def_rating"]; digits = 1),
                "、净效率 ",
                _kum_fmt_num(_kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")["net_rating"]; digits = 1, signed = true),
                "。从表 4 森林狼队内轮换可见，库明加在球队中净效率（",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                "）名列前茅，但这一正负值是在戈贝尔、麦克丹尼尔斯、道苏姆和鲍尔全部打出高净效率的集体环境里取得的，且他的真实命中率（",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                "）与 PIE（",
                _kum_fmt_pct(s27["pie"]; digits = 1),
                "）在主力轮换中处于中后段。",
            ),
        ),
        data_table(
            ["森林狼轮换球员", "场次", "时间", "得分", "球权%", "真实命中%", "在场进攻", "在场防守", "净效率", "PIE", "累计正负值"],
            peer_rows;
            caption = "表 4：2026–27 赛季森林狼队内主要轮换横向对比（按总出场时间排序）。",
        ),
        DOM.h3("3.2 双人阵容审计：控制队友基线后，他在森林狼并未“碾压级额外加成”"),
        DOM.p(
            string(
                "我们在 2025–27 两个赛季全联盟 ",
                _kum_fmt_int(eco["n_league_duos"]),
                " 对双人组合（不少于 100 回合）上拟合了队友质量回归模型（",
                tex("R^2 = " * _kum_fmt_num(eco["duo_model_r2"]; digits = 3)),
                "），用两位球员的赛季平均净效率与球队基准净效率去预测组合净效率，从而提取库明加与不同搭档配合时的“队友质量控制残差”。结果如表 5 与图 3 左图所示：在 2025–26 勇士，库明加与库里（-2.2，残差 -8.6）、波杰姆斯基（-4.8，残差 -8.7）和希尔德（-11.2，残差 -10.9）同场时防守效率均在 107.7–115.8 之间；唯一正向兼容的是与巴特勒搭档（+9.6）。而在 2026–27 森林狼，虽然他与爱德华兹（+21.0）、鲍尔（+15.1）、麦克丹尼尔斯（+10.4）、道苏姆（+10.3）和戈贝尔（+10.2）的原始净效率全线飘红，但扣除搭档本身的高水准与球队基线后，他的双人组合残差集中落在 -1.7 到 +1.0 之间。",
            ),
        ),
        data_table(
            ["赛季", "球队", "搭档队友", "同场回合", "组合进攻", "组合防守", "组合净效率", "搭档个人净效率", "队友控制残差"],
            duo_rows;
            caption = "表 5：库明加近两季主要双人组合表现（同场 >= 100 回合）及控制队友基线后的残差。",
        ),
        DOM.h3("3.3 逐场 Oaxaca–Blinder 分解与联盟纵向混合效应检验"),
        DOM.p(
            string(
                "进一步地，我们将库明加职业生涯全部 ",
                _kum_fmt_int(ds["n_kuminga_reg_games"]),
                " 场常规赛与球队逐场日志合并，构建单场正负值回归模型（",
                tex("R^2 = " * _kum_fmt_num(mods["game_decomp_r2_pm"]; digits = 3)),
                "）：控制该场比赛库明加离场时球队替补/主力每 16 分钟净胜分、他的单场球权代理量、三分出手占比、每 36 分钟失误以及单场真实命中率后，逐场得分效率（每提高 1 个百分点真实命中率对应 ",
                _kum_fmt_num(gm_ts_b["estimate"]; digits = 2, signed = true),
                " 场均正负值，",
                tex("p = " * _kum_fmt_pval(gm_ts_b["p_value"])),
                "）和失误控制（每 36 分钟多 1 次失误对应 ",
                _kum_fmt_num(gm_tov_b["estimate"]; digits = 2),
                " 分，",
                tex("p = " * _kum_fmt_pval(gm_tov_b["p_value"])),
                "）高度显著；更重要的是，即使控制上述全部逐场变量，森林狼身份虚拟项仍带有 ",
                _kum_fmt_num(gm_min_b["estimate"]; digits = 2, signed = true),
                " 分/场的正向体系残差（",
                tex("p = " * _kum_fmt_pval(gm_min_b["p_value"])),
                "）。",
            ),
        ),
        data_table(
            ["Oaxaca–Blinder 分解项", "贡献值（分/场）", "占总跃升比例"],
            oax_rows;
            caption = "表 6：2025–26 勇士（-1.45 分/场）到 2026–27 森林狼（+7.65 分/场）共计 +9.10 分/场正负值跃升的 Oaxaca 分解。",
        ),
        DOM.p(
            string(
                "与此同时，基于 2022–2027 年全联盟 ",
                _kum_fmt_int(ds["n_lmm_players"]),
                " 名球员、",
                _kum_fmt_int(ds["n_lmm_obs"]),
                " 个赛季观测的混合效应模型（控制球员个体随机截距）给出了一条规律：侧翼球员每次触球时长每减少 1 秒，真实命中率平均提升 ",
                _kum_fmt_num(-lmm_sec_w["estimate"]; digits = 2),
                " 个百分点（",
                tex("p = " * _kum_fmt_pval(lmm_sec_w["p_value"])),
                "）；而全联盟层面上，相对球队净效率每提升 1 分的主要驱动来自真实命中率（每 +1% 贡献 ",
                _kum_fmt_num(lmm_rel_ts["estimate"]; digits = 2, signed = true),
                " 净效率）与低失误（每 +1% 失误率损失 ",
                _kum_fmt_num(lmm_rel_tov["estimate"]; digits = 2),
                " 净效率）。这解释了森林狼体系的真正奥秘：在勇士时，库明加同时充当着替补持球点与糟糕防守阵型中的大前锋，既踩中了“长持球降低效率”的陷阱，又缺乏护框中锋兜底；到森林狼后，即使他离场时球队未必总是大比分领先，但只要他上场站在戈贝尔与麦克丹尼尔斯的五人长臂防线里、把每次触球时间压回 ",
                _kum_fmt_num(s27["sec_per_touch"]; digits = 2),
                " 秒，阵型拓扑的化学反应就立刻兑现了 ",
                _kum_fmt_num(oax_fit["value"]; digits = 2, signed = true),
                " 分/场的适配红利。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "图 3",
            title = "双人阵容表现对比与 2026 勇士→2027 森林狼正负值 Oaxaca 拆解",
            caption = "左图展示 2025–27 年库明加在勇士、老鹰与森林狼的主要双人组合净效率；右图拆解单场正负值从 -1.45 到 +7.65 的跃升来源，角色压缩与低失误贡献 +0.61 分，核心拉动来自森林狼的五人防守与空间拓扑适配（+7.85 分）。",
        ),
        DOM.h3("3.4 放眼全联盟 506 人次“换队样本”：他的跃升处于什么水平？"),
        DOM.p(
            string(
                "我们在 2022–2027 年全部 ",
                _kum_fmt_int(ds["n_team_changers"]),
                " 例满足出场时间门槛的跨队转换球员中做横断面基准检验（图 4）：全联盟换队球员的原始净效率变化与新旧球队整体净效率差之间存在极强的正相关（",
                tex("r = " * _kum_fmt_num(mods["changers_corr_team_net"]; digits = 3)),
                "），说明 NBA 绝大多数“换队变强”表面看是球员重生，背后半数以上是去到了更好的球队。库明加从 2025–26 勇士到 2026–27 森林狼，原始净效率飙升 ",
                _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                " 分（位列全部换队样本第 ",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_net"]; digits = 1),
                " 百分位），位居近五年跨队样本前列；然而扣除两支球队 ",
                _kum_fmt_num(chg["delta_team_net"]; digits = 1),
                " 分的基线差后，他的相对球队净效率涨幅仍达 ",
                _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                " 分（第 ",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_rel_net"]; digits = 1),
                " 百分位）。",
                "这给“淮北为枳、淮南为橘”提供了一个直观的定量拆解：大约三分之二是“淮南沃土（森林狼防线+传控资源）”带来的水位抬升，另外三分之一则是他放弃低效持球后实打实的相对适配增量。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "图 4",
            title = "全联盟 506 人次跨队换队样本基准：球权下降、净效率跃升与球队效应剥离",
            caption = "左图显示库明加是近五年少有的“降权超过 10 个百分点且净效率暴涨 13.6”的极端换队样本；右图以虚线（无球队效应）为界，库明加落在虚线下方较远位置，直观揭示其原始暴涨中有约 9.2 分来自森林狼更高的球队基线。",
        ),
    ]

    # Section 4: Fair Market Salary Valuation
    cv_rows = [
        [
            _kum_zh_model(r["model"]),
            _kum_fmt_int(r["n_players"]),
            _kum_fmt_num(r["r2_log_cv"]; digits = 3),
            _kum_fmt_num(r["r2_dollar_cv"]; digits = 3),
            _kum_fmt_usd_m(r["mae_m_cv"]; digits = 2),
            _kum_fmt_usd_m(r["rmse_m_cv"]; digits = 2),
        ] for r in val["cv_summary"]
    ]

    ladder_rows = [
        [
            _kum_zh_scenario(r["scenario"]),
            _kum_zh_model(r["method"]),
            _kum_fmt_usd_m(r["fair_salary_m"]; digits = 2),
            _kum_fmt_pct(r["cap_pct"]; digits = 1),
            string(_kum_fmt_usd_m(r["ci80_low_m"]; digits = 1), " – ", _kum_fmt_usd_m(r["ci80_high_m"]; digits = 1)),
            _kum_fmt_usd_m(r["surplus_m"]; digits = 2, signed = true),
        ] for r in ladder
    ]

    comp_rows = [
        [
            r["player_name"],
            r["team_abbreviation"],
            string(r["age"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_pct(r["fg3_pct"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_usd_m(r["salary_m"]; digits = 2),
        ] for r in val["comparables"]
    ]

    min_sal_rows = [
        [
            r["player_name"],
            string(r["age"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_usd_m(r["actual_salary_m"]; digits = 2),
            _kum_fmt_usd_m(r["pred_salary_m"]; digits = 2),
            _kum_fmt_usd_m(r["surplus_m"]; digits = 2, signed = true),
        ] for r in val["min_salary_peers"]
    ]

    sec4 = [
        DOM.h2("四、联盟薪资定价模型：按 NBA 市场规律，库明加到底值多少钱？"),
        DOM.p(
            string(
                "评估 NBA 球员的公允身价，最常见的错误是把还在吃新秀红利合约（2023–2026 年首轮秀）的年轻主力混进回归池，导致模型严重低估同等产出在自由市场上的真实价格。为此，我们抓取了 Basketball-Reference 公布的 2026–27 赛季全部 ",
                _kum_fmt_int(ds["n_contracts"]),
                " 份现役球员官方合约（2026–27 赛季 NBA 官方工资帽为 \$164,961,000），剥离 2023–2026 届首轮新秀红利合约后，在非新秀红利老将池（2025–26 定价样本 ",
                _kum_fmt_int(cv26["n_players"]),
                " 人；2026–27 实时样本 ",
                _kum_fmt_int(cv27["n_players"]),
                " 人）上建立对数工资帽占比的标准化岭回归模型：",
            ),
        ),
        tex_block(
            "\\widehat{\\text{Salary}}_i = \\text{Cap}_{2027} \\cdot \\hat{\\phi}_{\\text{Duan}} \\cdot \\exp\\!\\left(\\hat{\\beta}_0 + \\sum_k \\hat{\\beta}_k Z_{ik}\\right), \\qquad \\hat{\\phi}_{\\text{Duan}} = \\frac{1}{n}\\sum_{i=1}^n \\exp(\\hat{\\varepsilon}_i)",
        ),
        DOM.p(
            string(
                "公式各项含义如下：",
                tex("\\widehat{\\text{Salary}}_i"),
                " 为模型预测的第 ",
                tex("i"),
                " 位球员的公允年薪（美元）；",
                tex("\\text{Cap}_{2027}"),
                " 为 2026–27 赛季 NBA 官方工资帽（\$164,961,000），由于模型实际拟合的是“年薪占工资帽比例”的对数，还原预测值时需乘回该工资帽；",
                tex("Z_{ik}"),
                " 表示第 ",
                tex("i"),
                " 位球员经过标准化（均值为 0、标准差为 1）后的第 ",
                tex("k"),
                " 项统计特征（包括场均出场时间、年龄及其二次项、球权使用率、真实命中率、在场净效率与身高等）；",
                tex("\\hat{\\beta}_0"),
                " 与 ",
                tex("\\hat{\\beta}_k"),
                " 分别为岭回归估计的截距项及各标准化特征权重；",
                tex("\\hat{\\varepsilon}_i"),
                " 为训练集中第 ",
                tex("i"),
                " 位老将的对数薪资拟合残差（即实际对数工资帽占比减去模型线性预测值），",
                tex("n"),
                " 为训练样本的老将人数；而 ",
                tex("\\hat{\\phi}_{\\text{Duan}}"),
                " 是 Duan Smearing 校正因子，用于修正对数尺度回归通过指数函数 ",
                tex("\\exp(\\cdot)"),
                " 还原回美元金额时的系统性下偏。",
            ),
        ),
        DOM.p(
            "表 7 展示了 5 折交叉验证结果：模型仅凭场上产出、年龄曲线与身高即可解释自由市场老将薪资约 61%–64% 的变异。正如预期，决定 NBA 老将年薪的前几大正向因子依次是出场时间（每场分钟数，标准化权重 +0.56）、巅峰年龄曲线（年龄线性 +0.31、二次项 -0.26，约 28–30 岁见顶）、球权使用率（+0.17）、在场净效率（+0.15）与体型身高（+0.15）。",
        ),
        data_table(
            ["定价模型", "老将样本量", "5 折 CV log-R²", "5 折 CV 美元 R²", "5 折 CV MAE", "5 折 CV RMSE"],
            cv_rows;
            caption = "表 7：2026–27 NBA 老将薪资定价模型 5 折交叉验证表现（均剔除 2023–26 首轮新秀红利合约）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "图 5",
            title = "2026–27 赛季 NBA 老将实际年薪 vs. 模型预测公允身价与定价权重",
            caption = "左图对比 223 名非新秀红利球员的实际年薪与 2026–27 实时定价模型预测值（斜虚线为公允平价线），库明加（实际 \$6.06M，实时预测 \$16.3M）显著位于平价线下方；右图展示驱动市场定价的标准化权重。",
        ),
        DOM.h3("4.1 库明加估值阶梯与“勇士 \$3,000 万 / 老鹰 \$2,430 万 / 森林狼 \$606 万”复盘"),
        DOM.p(
            "将库明加不同生涯阶段的统计档案输入上述老将市场定价公式，并与 2026–27 赛季特征空间距离最近的 12 位同年龄段（21–30 岁）非新秀红利侧翼/前锋（图 6）交叉印证，得到表 8 的完整身价阶梯：",
        ),
        data_table(
            ["评估情景", "评估方法", "公允年薪", "工资帽占比", "80% 预测区间 / IQR", "相对 \$6.06M 剩余价值"],
            ladder_rows;
            caption = "表 8：库明加不同阶段与情景下的 NBA 市场公允身价评估（基于 2026–27 赛季 \$1.6496 亿工资帽）。",
        ),
        DOM.p(
            string(
                "这组估值为过去两年围绕库明加的三次合同博弈提供了直观的统计参照：",
                "第一，为什么勇士拒绝 \$3,000 万+ 续约、老鹰拒绝执行 \$2,430 万球队选项？按他在勇士 2024–25（",
                _kum_fmt_usd_m(val_25["fair_salary_m"]; digits = 2),
                "）和 2025–26 赛季合计产出（",
                _kum_fmt_usd_m(val_26pre["fair_salary_m"]; digits = 2),
                "）对应的自由市场定价，他的产出仅仅处于全额中产（\$1,300 万左右）级别，2,430 万的球队选项明显溢价约 1,150 万美元；即便算上他在 2023–24 赛季的高效表现（因当时年仅 21 岁，老将年龄曲线下仅对应 ",
                _kum_fmt_usd_m(val_24["fair_salary_m"]; digits = 2),
                "），也远未触及三千万顶薪边缘门坎。",
            ),
        ),
        DOM.p(
            string(
                "第二，在森林狼打上 31.9 分钟首发后，他现在究竟值多少钱？用 2025–26 老将价格标准评估他本季产出为 ",
                _kum_fmt_usd_m(val_27_m26["fair_salary_m"]; digits = 2),
                "，用 2026–27 实时市场评估为 ",
                _kum_fmt_usd_m(val_27_m27["fair_salary_m"]; digits = 2),
                "，而 12 位年龄、出场时间、球权与效率最接近的非新秀红利侧翼中位数为 ",
                _kum_fmt_usd_m(val_27_comp["fair_salary_m"]; digits = 2),
                "（四分位距 ",
                _kum_fmt_usd_m(csum["q25_salary_m"]; digits = 2),
                " – ",
                _kum_fmt_usd_m(csum["q75_salary_m"]; digits = 2),
                "）。为了同时兼顾历史市场定价、本季实时行情与近似球员的实付薪资，我们将以上三项估值直接取等权算术平均（即三者相加除以 3），得到的综合公允年薪估值落在 ",
                _kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2),
                "（占工资帽 ",
                _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                "）。这恰好对标同队主力锋线队友奥约·道苏姆（\$1,931 万）与开拓者侧翼图马尼·卡马拉（\$1,808 万）所在的“优质首发功能型侧翼”价格带。如果他在赛季后半程把两分终结从 47.9% 回归到 59.4% 的预期投篮质量（对应真实命中率约 58.0%、每 36 分钟多拿 1.83 分），其模型上限估值可达 ",
                _kum_fmt_usd_m(val_ceil_cons["fair_salary_m"]; digits = 2),
                "（2025–26 定价口径 ",
                _kum_fmt_usd_m(val_ceil_m26["fair_salary_m"]; digits = 2),
                " / 实时口径 ",
                _kum_fmt_usd_m(val_ceil_m27["fair_salary_m"]; digits = 2),
                "）。",
            ),
        ),
        data_table(
            ["近似球员", "球队", "年龄", "时间", "得分", "球权%", "真实命中%", "三分%", "净效率", "2026–27 实际年薪"],
            comp_rows;
            caption = "表 9：2026–27 赛季与库明加特征距离最近的 12 位非新秀红利侧翼/前锋（按相似度排序；年薪中位数 \$18.70M）。",
        ),
        DOM.p(
            "表 10 展示了森林狼队内主要老将的性价比对照：如果把 \$606 万的库明加放回队内，他是森林狼轮换中绝对剩余价值最高的核心首发（+10.22M 实时剩余价值，与 \$245 万底薪特雷·莱尔斯同属球队能够组建豪华阵容的“工资帽作弊器”）。这也直接决定了他的未来合约走向：库明加手握 2027–28 赛季 \$637 万美元的球员选项；只要保持当前 30+ 分钟与接近 38% 三分的健康轮换地位，他在 2027 年夏天大概率会跳出合同，并有望在自由市场上争取一份年均 \$1,600 万至 \$2,200 万的中产以上长约。",
        ),
        data_table(
            ["森林狼球员", "年龄", "时间", "球权%", "真实命中%", "净效率", "实际年薪", "实时模型估值", "年剩余价值"],
            min_sal_rows;
            caption = "表 10：2026–27 赛季森林狼主要非新秀红利球员薪资性价比审计。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "图 6",
            title = "库明加四情景估值阶梯与 12 位近似老将侧翼实付薪资分布",
            caption = "左图对比四种情景下的公允估值与三条合同锚定线（森林狼 \$6.06M、老鹰 \$24.3M 选项、勇士 \$30.0M 要价）；右图列示 12 名最接近的同龄老将侧翼实付年薪，中位数 \$18.70M 与四分位距 \$13.9M–\$22.1M 清晰标定了库明加当前所处的市场档位。",
        ),
    ]

    sec5 = [
        DOM.h2("五、方法论、样本边界与季后赛压力测试警告"),
        DOM.p(
            "必须对本项研究的推断边界保持审慎，尤其是三项现实制约：",
        ),
        DOM.p(
            string(
                "1. 24 场常规赛的小样本方差：2026–27 赛季森林狼样本目前为 ",
                string(s27["gp"]),
                " 场常规赛（",
                _kum_fmt_num(s27["total_min"]; digits = 0),
                " 分钟）。三分命中率在 96 次出手下的标准误约为 ±5 个百分点，这意味着接球三分的持久性仍需 60 场以上样本验证；不过他 1.99 秒的触球降权与无球比重重构是战术执行层面的刚性变化，不依赖投篮运气。",
            ),
        ),
        DOM.p(
            string(
                "2. 2026 季后赛的“照妖镜”警示：回看 2025–26 赛季老鹰的 6 场季后赛（表 1 第 7 行），当季后赛防守针对性收紧、外线轮转速度提升时，库明加的三分命中率骤降至 ",
                _kum_fmt_pct(s26p["fg3_pct"]; digits = 1),
                "，在场防守效率恶化至 ",
                _kum_fmt_num(s26p["def_rating"]; digits = 1),
                "，净效率低至 ",
                _kum_fmt_num(s26p["net_rating"]; digits = 1),
                "。对于总决赛志向的森林狼而言，库明加能否在季后赛面对强队“放投缩内线”的针对性策略时依然维持 36%+ 的底角命中率，将决定他最终是 \$1,600 万轮换拼图还是 \$2,200 万核心首发。",
            ),
        ),
        DOM.p(
            "3. 数据与可复现说明：本研究全部数据来自 SportsDataverse 官方 NBA 追踪/Synergy/AWS 引力镜像及 Basketball-Reference 2026–27 官方球员合约表，全部统计与可视化均由项目仓库中的可复现 Julia 脚本自动生成。",
        ),
    ]

    return [hero, kpis, exec_summary, sec1..., sec2..., sec3..., sec4..., sec5...]
end
