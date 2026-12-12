# Chinese (中文) prose, tables, and captions for Topic 2: 单一持球人控球时间与球队进攻火力及胜负

function _poss_quad_zh(name::AbstractString)
    name == "Balanced Motion" && return "均衡传切（低控球 / 高传球）"
    name == "Hybrid Motion-Star" && return "混合核传切（高控球 / 高传球）"
    name == "Low-Pass Dispersed" && return "低传分散（低控球 / 低传球）"
    name == "Heliocentric Iso" && return "大核持球单打（高控球 / 低传球）"
    return name
end

function _poss_arch_zh(name::AbstractString)
    name == "Quick-Touch Hub" && return "快传轴心（< 3.5 秒/触球）"
    name == "Balanced Creator" && return "均衡持球核心（3.5–5.0 秒/触球）"
    name == "Heliocentric" && return "大核长持球（≥ 5.0 秒/触球）"
    return name
end

function _poss_tier_zh(name::AbstractString)
    startswith(name, "Low") && return "低集中度（分散多点）"
    startswith(name, "Moderate") && return "中等集中度"
    startswith(name, "High") && return "高集中度（大核主导）"
    return name
end

function _poss_off_model_zh(name::AbstractString)
    startswith(name, "M0:") && return "M0：空模型（仅球队随机截距）"
    startswith(name, "M1:") && return "M1：朴素线性控球时间"
    startswith(name, "M2:") && return "M2：朴素二次控球时间"
    startswith(name, "M3:") && return "M3：多维进攻风格（无天赋控制）"
    startswith(name, "M4:") && return "M4：仅球星天赋控制"
    startswith(name, "M5:") && return "M5：全风格 + 球星天赋（线性）"
    startswith(name, "M6:") && return "M6：全风格 + 球星天赋（二次）"
    return name
end

function _poss_bin_zh(name::AbstractString)
    startswith(name, "Q1") && return "第 1 组（最低 25%）"
    startswith(name, "Q2") && return "第 2 组（25%–50%）"
    startswith(name, "Q3") && return "第 3 组（50%–75%）"
    startswith(name, "Q4") && return "第 4 组（最高 25%）"
    return name
end

function possession_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    diag = res["diagnostics"]
    mods = res["models"]
    cases = res["case_studies"]
    figs = res["figures"]

    trends = diag["era_trends"]
    t_first = trends[1]
    t_last = trends[end]

    q_top = diag["quartiles_top1_top"]
    q1 = q_top[1]
    q2 = q_top[2]
    q4 = q_top[end]

    quads = diag["quadrants"]
    q_motion = _poss_find_by(quads, "quadrant", "Balanced Motion")
    q_helio = _poss_find_by(quads, "quadrant", "Heliocentric Iso")

    hv_sum = diag["hub_vs_heliocentric_summary"]
    arch_hub = _poss_find_by(hv_sum, "archetype", "Quick-Touch Hub")
    arch_bal = _poss_find_by(hv_sum, "archetype", "Balanced Creator")
    arch_hel = _poss_find_by(hv_sum, "archetype", "Heliocentric")

    po_tiers = diag["playoff_tiers"]
    tier_low = po_tiers[1]
    tier_high = po_tiers[end]
    cvf = diag["champion_vs_field"]

    off_cmp = mods["offense_comparison"]
    m_m3 = _poss_find_by(off_cmp, "spec", "style_multi")
    m_m4 = _poss_find_by(off_cmp, "spec", "talent_only")
    m_m5 = _poss_find_by(off_cmp, "spec", "full_linear")

    fe_naive = _poss_find_fe(mods["naive_linear_fe"], "z_top1_top_pg")
    fe_full_top = _poss_find_fe(mods["full_linear_fe"], "z_top1_top_pg")
    fe_full_quad_sq = _poss_find_fe(mods["full_quad_fe"], "z_top1_top_pg_sq")
    fe_full_sec = _poss_find_fe(mods["full_linear_fe"], "z_top1_sec_per_touch")
    fe_full_pass = _poss_find_fe(mods["full_linear_fe"], "z_team_passes_pg")
    fe_full_dist = _poss_find_fe(mods["full_linear_fe"], "z_team_dist_off_pg")
    fe_full_pie = _poss_find_fe(mods["full_linear_fe"], "z_star_pie")
    fe_full_ts = _poss_find_fe(mods["full_linear_fe"], "z_core_ts_pct")
    fe_hhi = _poss_find_fe(mods["hhi_full_fe"], "z_top_hhi")
    fe_share = _poss_find_fe(mods["share_full_fe"], "z_top1_top_share")
    fe_notrade = _poss_find_fe(mods["notrade_linear_fe"], "z_top1_top_pg")

    ff = mods["four_factors_suite"]
    ff_win_top = _poss_find_ff(ff, "w_pct_100", "z_top1_top_pg")
    ff_net_top = _poss_find_ff(ff, "net_rating", "z_top1_top_pg")
    ff_fta_top = _poss_find_ff(ff, "r_fta_rate", "z_top1_top_pg")
    ff_efg_top = _poss_find_ff(ff, "r_efg", "z_top1_top_pg")
    ff_efg_pass = _poss_find_ff(ff, "r_efg", "z_team_passes_pg")
    ff_tov_pass = _poss_find_ff(ff, "r_tov", "z_team_passes_pg")
    ff_ast_pass = _poss_find_ff(ff, "r_ast_pct", "z_team_passes_pg")
    ff_fta_pass = _poss_find_ff(ff, "r_fta_rate", "z_team_passes_pg")

    po_d_top = _poss_find_fe(mods["playoff_delta_full_fe"], "z_rs_top1_top_pg")
    po_d_pass = _poss_find_fe(mods["playoff_delta_full_fe"], "z_rs_team_passes_pg")
    po_w_top = _poss_find_fe(mods["playoff_wins_fe"], "z_rs_top1_top_pg")
    po_w_pass = _poss_find_fe(mods["playoff_wins_fe"], "z_rs_team_passes_pg")

    w_fe = mods["within_player_fe"]
    w_in = _poss_find_fe(w_fe, "top_within")
    w_btw = _poss_find_fe(w_fe, "top_between")
    w_ts = _poss_find_fe(w_fe, "z_player_ts")
    w_pie = _poss_find_fe(w_fe, "z_player_pie")

    hero = DOM.section(
        DOM.span("专题二 · 控球分配与进攻火力"; class = "topic-badge"),
        DOM.h1(
            "单核大包大揽 vs. 多人协同：哪种模式能赢球？";
            class = "article-title",
        ),
        DOM.p(
            "球场上一个经久不衰的战术争论是：究竟应该像传统团队篮球那样“多传球、多跑位、五人协同创造机会”，还是把球长时间交给队内最顶尖的控球大核去驱动一切？基于 $(ds["season_min"] - 1)–$(ds["season_max"]) 共 $(ds["n_seasons"]) 个赛季的 NBA 官方光学追踪（Player Tracking）与球队高阶数据，我们结合多维控球指标、混合效应模型与个体内纵向分解，对这一问题进行了系统的实证检验。";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("时间跨度：$(ds["season_min"] - 1)–$(ds["season_max"])（$(ds["n_seasons"]) 个完整赛季）"),
            DOM.span("样本规模：$(ds["n_rs_team_seasons"]) 支常规赛 · $(ds["n_po_team_seasons"]) 支季后赛"),
            DOM.span("追踪球员：$(_poss_fmt_int(ds["n_qualified_player_seasons"])) 个合格球员赛季");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "联盟控球时长演进",
                value = "$(_poss_fmt_num(t_first["top1_top_pg_mean"])) → $(_poss_fmt_num(t_last["top1_top_pg_mean"])) 分",
                note = "头号持球手场均控球时间（2014 vs. 2026），占比 $(_poss_fmt_pct(t_first["top1_top_share_mean"])) → $(_poss_fmt_pct(t_last["top1_top_share_mean"]))",
            ),
            (
                label = "控制天赋后常规赛效应",
                value = "$(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) rORtg/SD",
                note = "相对进攻效率 p = $(_poss_fmt_pval(fe_full_top["p_value"]))；但胜率 p = $(_poss_fmt_pval(ff_win_top["p_value"])) 不显著",
            ),
            (
                label = "同球星纵向关联斜率",
                value = "$(_poss_fmt_num(w_in["estimate"]; signed = true)) rORtg/分",
                note = "同一球星单季控球较自身均值 +1 分钟/场时，球队进攻效率同步偏低（p = $(_poss_fmt_pval(w_in["p_value"]))）",
            ),
            (
                label = "季后赛进攻留存关键",
                value = "$(_poss_fmt_num(po_d_pass["estimate"]; signed = true)) 分 / +$(_poss_fmt_num(po_w_pass["estimate"])) 胜",
                note = "每 +1 SD 常规赛传球数显著提升季后赛 rORtg 留存与胜场（p = $(_poss_fmt_pval(po_w_pass["p_value"]))）",
            ),
        ]
    )

    verdict = callout_box(
        "核心结论：单核长时间控球在常规赛更有助于造罚球、稳下限，而传球协同与快速决策与季后赛进攻留存及上限高度更为相关",
        [
            "如果只看常规赛表面数据，高控球时间球队确实进攻更强（头号持球手控球最高 25% 的球队平均 rORtg 为 $(_poss_fmt_num(q4["r_ortg_mean"]; signed = true))，最低 25% 组为 $(_poss_fmt_num(q1["r_ortg_mean"]; signed = true))）。但这背后有两个关键的统计发现：第一，最核心的混杂因素是“球星天赋本身”：球星水准（NBA 官方球员影响力估值 PIE 与核心真实命中率，定义见第二节）单独就解释了 $(_poss_fmt_pct(m_m4["marginal_r2"])) 的球队进攻差异，控制天赋后单核控球时长的斜率从 $(_poss_fmt_num(fe_naive["estimate"]; signed = true)) 回落至 $(_poss_fmt_num(fe_full_top["estimate"]; signed = true))（$(tex("p $(_poss_fmt_pval_eq(fe_full_top["p_value"]))"))），主要通过拉高罚球率（$(_poss_fmt_pp(ff_fta_top["estimate"]))）得分，对常规赛胜率则无显著提升（$(tex("p $(_poss_fmt_pval_eq(ff_win_top["p_value"]))"))）。",
            "第二，一旦使用 Mundlak 模型追踪同一位球星在不同赛季间的变化，个体内斜率呈显著负值（$(tex("\\hat{\\beta}_{\\text{within}} = $(_poss_fmt_num(w_in["estimate"]; signed = true))")) 分/百回合，$(tex("p $(_poss_fmt_pval_eq(w_in["p_value"]))"))）：也就是说，在同一位顶尖球星的跨赛季对比中，其控球时间每高于自身均值 1 分钟，所在球队的进攻效率平均更低（往往伴随次级持球点缺失或阵容协同不足）。到了季后赛，极端高控球球队的分区决赛率（$(_poss_fmt_pct(tier_high["conf_finals_rate"]))）与夺冠率（$(_poss_fmt_pct(tier_high["champion_rate"]))）大约只有低集中度球队（$(_poss_fmt_pct(tier_low["conf_finals_rate"])) / $(_poss_fmt_pct(tier_low["champion_rate"]))）的一半；而在本文检验的常规赛球风指标中，团队传球数是唯一与季后赛进攻留存及胜场数均呈显著正相关的指标。",
        ];
        kind = :verdict,
    )

    sec1 = [
        DOM.h2("一、问题缘起：五人传切，还是单核大包大揽？"),
        DOM.p(
            "无论是日常野球场还是职业赛场，关于“最佳进攻组织方式”的争论从未停歇。喜欢团队配合的球友往往推崇多传球、多无球跑位、五个人共同分享球权，让每个人都在流动的进攻中获得空位；而另一派观点则很现实：当球队拥有一位突破、投射和阅读防守都处于顶尖水准的持球大核时，把大量控球时间集中在他手中发起挡拆与单打，利用他的个人威胁逼迫对手协防，难道不是更直接、失误更少、更能稳定产出进攻火力的方式吗？",
        ),
        DOM.p(
            "事实上，NBA 恰好为我们提供了一座天然的光学追踪实验室。自 2013–14 赛季引入全场光学追踪系统以来，联盟系统记录了每一名球员每场比赛的",
            DOM.strong("真实控球时长（Time of Possession，单位：分钟）"),
            "、触球次数、单次触球时长、传球次数以及无球进攻跑动距离。这让我们不再只能用“使用率（USG%）”或“助攻数”去猜球风：一个只用 2 秒就完成接球干拔或高位策应的球员可能同样拥有极高的使用率，而真正的“持球大核”必须用持球秒数来衡量。",
        ),
        callout_box(
            "概念辨析：什么是使用率（Usage Rate, USG%），为什么它不等于控球时间？",
            [
                "传统高阶数据中的使用率（USG%）衡量的是一名球员在场时，由他自己终结球队进攻回合的比例——具体只统计运动战出手（FGA）、搏得罚球（按 0.44 × FTA 折算回合）以及个人失误（TOV）这三种“回合终点”：",
                "这意味着 USG% 只看谁完成了最后一击或失误，并不记录谁在场外运球、组织或送出助攻。一名无球射手若频繁在 1 秒内接球终结，依然可以拥有很高的使用率；反之，一名每回合控球 7 秒、撕开防线后分球助攻队友的组织核心，在队友接球投进的那一回合中记入的使用率为零——这正是本研究必须采用光学追踪“真实控球时长（Time of Possession）”的原因。",
            ];
            kind = :insight,
        ),
        tex_block(
            "\\mathrm{USG\\%} = 100 \\times \\frac{(\\mathrm{FGA} + 0.44\\,\\mathrm{FTA} + \\mathrm{TOV}) \\times (\\mathrm{Team\\;MIN} / 5)}{\\mathrm{MIN} \\times (\\mathrm{Team\\;FGA} + 0.44\\,\\mathrm{Team\\;FTA} + \\mathrm{Team\\;TOV})}",
        ),
        DOM.p(
            "更重要的是，回答这个问题必须避开一个统计陷阱：",
            DOM.strong("球星天赋混杂（Talent Confounding）"),
            "。一支球队之所以把球权高度集中在某个人手里，往往是因为那个人本来就是卢卡·东契奇、詹姆斯·哈登或勒布朗·詹姆斯这样的历史级引擎。如果不剥离球星本身的个人天赋、如果不区分“跨球队比较”和“同一支球队/同一位球星在不同配置下的纵向变化”、如果不拿季后赛的高强度针对性防守来检验，我们就很容易把“超级巨星很强”误判成“一人持球久很强”。",
        ),
    ]

    sec2 = [
        DOM.h2("二、数据样本、多维指标与混合效应模型框架"),
        DOM.p(
            "我们从 SportsDataverse 的 NBA 官方数据镜像整理了 $(ds["season_min"] - 1)–$(ds["season_min"]) 至 $(ds["season_max"] - 1)–$(ds["season_max"]) 共 $(ds["n_seasons"]) 个赛季的光学追踪表（持球、传球、速度与跑动距离）、球员高阶效率表以及球队高阶与四要素数据，覆盖全部 $(ds["n_rs_team_seasons"]) 支常规赛球队与 $(ds["n_po_team_seasons"]) 支季后赛球队（含 $(length(diag["champions"])) 支总冠军）。为了同时刻画“单核持球”和“团队传切”，我们构建了五组互补的指标：",
        ),
        DOM.p(
            "• ",
            DOM.strong("单一核心控球负荷"),
            "：队内合格轮换中头号持球手的场均控球分钟数（",
            tex("\\mathrm{TOP}_1"),
            "）及其占全队总控球时间的比例（",
            tex("s_{\\mathrm{TOP},1}"),
            "）。",
        ),
        DOM.p(
            "• ",
            DOM.strong("全队控球集中度"),
            "：基于全队所有球员控球份额计算的赫芬达尔-赫希曼指数（",
            tex("\\mathrm{HHI} = \\sum_i s_i^2"),
            "），其中 ",
            tex("s_i = \\mathrm{TOP}_i / \\sum_j \\mathrm{TOP}_j"),
            " 表示队内第 ",
            tex("i"),
            " 名球员占据全队总控球时间的份额（满足 ",
            tex("\\sum_i s_i = 1"),
            "；",
            tex("\\mathrm{HHI}"),
            " 越高说明球权越集中在极少数人手里），其倒数则代表全队的“有效持球人数”（",
            tex("N_{\\mathrm{eff}} = 1 / \\mathrm{HHI}"),
            "）。",
        ),
        DOM.p(
            "• ",
            DOM.strong("触球决策节奏"),
            "：头号核心平均每次触球停留秒数（",
            tex("\\mathrm{Sec/Touch}"),
            "），用以清晰区分哈登/东契奇式的长持球单挑，与约基奇/萨博尼斯式的高位快速出球轴心。",
        ),
        DOM.p(
            "• ",
            DOM.strong("团队传球与跑动"),
            "：经由赛季中交易球员分钟数标准化后的全队场均传球数（",
            tex("\\mathrm{Pass}"),
            "）与进攻端跑动英里数（",
            tex("\\mathrm{Dist}_{\\mathrm{off}}"),
            "）。",
        ),
        DOM.p(
            "• ",
            DOM.strong("扣除时代通胀与天赋混杂"),
            "：所有进攻结果均以同赛季同赛事（常规赛或季后赛）联盟均值做中心化（如相对进攻效率 ",
            tex("\\mathrm{rORtg}"),
            "、相对有效命中率 ",
            tex("\\Delta\\mathrm{eFG\\%}"),
            "、相对失误率 ",
            tex("\\Delta\\mathrm{TOV\\%}"),
            "、相对罚球率 ",
            tex("\\Delta\\mathrm{FTr}"),
            "），并在模型中显式控制全队最高球员影响力指标（",
            tex("\\mathrm{PIE}_{\\max}"),
            "）与前二核心出手加权真实命中率（",
            tex("\\mathrm{TS\\%}_{\\mathrm{core}}"),
            "）。",
        ),
        callout_box(
            "概念说明：什么是球员影响力估值（PIE）？",
            [
                "PIE（Player Impact Estimate，球员影响力估值）是 NBA 官方推出的综合单值效率指标，用来衡量一名球员在场期间贡献了整场比赛（双方球队合计）多少比例的净统计产出。它把得分、投篮与罚球命中及打铁、前/后场篮板、助攻、抢断、盖帽、犯规和失误汇总为一个综合分值，再除以同场全部球员的总产出。",
                "在一场比赛中，双方所有出场球员的 PIE 之和恒等于 1（即 100%）。由于场上任意时刻共有 10 名球员，普通轮换球员的 PIE 通常在 0.10（10%）左右；达到 0.15 以上一般属于全明星水准，MVP 候选人往往处于 0.18–0.22 区间。本研究取队内合格轮换的最高 PIE（" * tex("\\mathrm{PIE}_{\\max}") * "）作为单点球星天赋控制变量，用以把“巨星个人能力强”和“持球时间长”区分开，其官方定义公式如下：",
            ];
            kind = :insight,
        ),
        tex_block(
            "\\mathrm{PIE} = \\frac{\\mathrm{PTS} + \\mathrm{FGM} + \\mathrm{FTM} - \\mathrm{FGA} - \\mathrm{FTA} + \\mathrm{DREB} + \\tfrac{1}{2}\\mathrm{OREB} + \\mathrm{AST} + \\mathrm{STL} + \\tfrac{1}{2}\\mathrm{BLK} - \\mathrm{PF} - \\mathrm{TOV}}{\\mathrm{GmPTS} + \\mathrm{GmFGM} + \\mathrm{GmFTM} - \\mathrm{GmFGA} - \\mathrm{GmFTA} + \\mathrm{GmDREB} + \\tfrac{1}{2}\\mathrm{GmOREB} + \\mathrm{GmAST} + \\mathrm{GmSTL} + \\tfrac{1}{2}\\mathrm{GmBLK} - \\mathrm{GmPF} - \\mathrm{GmTOV}}",
        ),
        tex_block(
            "\\begin{aligned}\n" *
                "\\text{团队模型：}\\quad \\mathrm{rORtg}_{kt} &= \\beta_0 + \\beta_1 z_{\\text{TOP},kt} + \\beta_2 z_{\\text{TOP},kt}^2 + \\beta_3 z_{\\text{Sec/Touch},kt} + \\beta_4 z_{\\text{Pass},kt} + \\beta_5 z_{\\text{Dist},kt} + \\boldsymbol{\\theta}^\\top \\mathbf{z}_{\\text{Talent},kt} + u_k + \\varepsilon_{kt} \\\\[6pt]\n" *
                "\\text{Mundlak 个体内模型：}\\quad \\mathrm{rORtg}^{\\text{team}}_{it} &= \\alpha_0 + \\gamma_{\\text{within}}(\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i) + \\gamma_{\\text{between}}\\overline{\\mathrm{TOP}}_i + \\delta_1 z_{\\text{TS},it} + \\delta_2 z_{\\text{PIE},it} + v_i + \\epsilon_{it}\n" *
                "\\end{aligned}",
        ),
        callout_box(
            "方法简介：为什么要同时做团队混合效应模型与 Mundlak 个体内分解？",
            [
                "仅仅做普通的横截面回归只能回答“控球更集中的球队是不是往往进攻更好”，但无法回答“如果让同一套班底的球星更多地拿球，进攻会不会变好”。球队随机截距模型（LMM）先通过控制球队长期特质和当季球星天赋代理指标（PIE 与 TS%），尽可能缓解“强队恰好都有强星”的静态混杂偏误；",
                "而 Mundlak 个体内-个体间分解更进一步：它把一位球星（至少出场 3 个赛季且场均控球不少于 3.5 分钟）每个赛季的控球时间拆成两项：他整个生涯的平均控球习惯（个体间效应 " * tex("\\gamma_{\\text{between}}") * "），以及他在某一年相对自己习惯的多控或少控波动（个体内效应 " * tex("\\gamma_{\\text{within}}") * "）。这样就能在锁定同一名球员的前提下，观察他接手更多球权还是分球给队友时，球队进攻究竟是上升还是下降。",
            ];
            kind = :insight,
        ),
    ]

    sec3 = [
        DOM.h2("三、时代脉络：过去 13 年 NBA 其实在“去单核控球化”"),
        DOM.p(
            "很多球迷直观上觉得当今 NBA 越来越“一星四射、大核包办”，但真实追踪数据揭示了一个相当反直觉的宏观趋势（图 1）：自 2013–14 赛季以来，全联盟各队头号持球手的平均场均控球时间其实从 $(_poss_fmt_num(t_first["top1_top_pg_mean"])) 分钟稳步下降至 2025–26 赛季的 $(_poss_fmt_num(t_last["top1_top_pg_mean"])) 分钟，占全队控球时长比重从 $(_poss_fmt_pct(t_first["top1_top_share_mean"])) 降至 $(_poss_fmt_pct(t_last["top1_top_share_mean"]))，全队控球集中度 HHI 从 $(_poss_fmt_num(t_first["top_hhi_mean"]; digits = 3)) 降至 $(_poss_fmt_num(t_last["top_hhi_mean"]; digits = 3))。",
        ),
        DOM.p(
            "与此同时，头号持球手平均每次触球时间从 $(_poss_fmt_num(t_first["top1_sec_per_touch_mean"])) 秒缩短为 $(_poss_fmt_num(t_last["top1_sec_per_touch_mean"])) 秒，全队场均进攻跑动距离与进攻端移动速度（$(_poss_fmt_num(t_first["team_avg_speed_off_mean"])) → $(_poss_fmt_num(t_last["team_avg_speed_off_mean"])) mph）则呈上升势头。虽然 2017–2023 年间联盟极值（如约翰·沃尔、詹姆斯·哈登与卢卡·东契奇的单季表现）一度站上场均 9 分钟以上，但整个联盟十余年来的总体趋势仍指向",
            DOM.strong("更快的决策、更分散的多持球点，以及更高的无球移动速度"),
            "。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_era_possession_trends"]);
            number = "图 1",
            title = "2014–2026 年 NBA 控球集中度与团队球风的时代演进",
            caption = "左图（Panel A）显示全联盟头号持球手场均控球时间均值（蓝线及 ±1 SD 阴影）与单季最高值（橙虚线）的走势；右图（Panel B）展示全队场均传球数与进攻端平均跑动速度（mph）的同步演变。",
        ),
    ]

    q_rows = [
        [
            _poss_bin_zh(r["bin_label"]),
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["metric_mean"])) 分",
            _poss_fmt_num(r["r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["w_pct_mean"]),
            _poss_fmt_pp(r["r_efg_mean"]),
            _poss_fmt_pp(r["r_tov_mean"]),
            _poss_fmt_pp(r["r_ast_pct_mean"]),
            _poss_fmt_num(r["star_pie_mean"]; digits = 3),
        ] for r in q_top
    ]

    cmp_rows = [
        [
            _poss_off_model_zh(r["model"]),
            string(r["dof"]),
            _poss_fmt_num(r["aic"]; digits = 1),
            _poss_fmt_num(r["delta_aic"]; digits = 1),
            _poss_fmt_pct(r["marginal_r2"]),
            _poss_fmt_pct(r["conditional_r2"]),
            _poss_fmt_pval(r["lrt_p_vs_base"]),
        ] for r in off_cmp
    ]

    sec4 = [
        DOM.h2("四、常规赛的“大核幻觉”：天赋混杂与四要素拆解"),
        DOM.p(
            "如果不控制任何背景变量，按头号持球手场均控球时间将 $(ds["n_rs_team_seasons"]) 支常规赛球队从低到高均分为四组（表 1），表面结果似乎非常支持“大核控球”：控球时间最高 25% 的第 4 组（均值 $(_poss_fmt_num(q4["metric_mean"])) 分钟）拥有最高的常规赛相对进攻效率（$(_poss_fmt_num(q4["r_ortg_mean"]; signed = true))）与最高胜率（$(_poss_fmt_pct(q4["w_pct_mean"]))），而处在中下段的第 2 组（25%–50%，均值 $(_poss_fmt_num(q2["metric_mean"])) 分钟）反而陷入“既缺少超级单打发动机、又不靠团队传切”的低谷（$(_poss_fmt_num(q2["r_ortg_mean"]; signed = true))）。",
        ),
        data_table(
            ["控球时间分组", "样本数", "头号持球时长", "rORtg", "胜率", "相对 eFG%", "相对失误率", "相对助攻率", "头号球星 PIE"],
            q_rows;
            caption = "表 1：按常规赛头号持球手场均控球时间（$(tex("\\mathrm{TOP}_1"))）从低到高四等分的分组统计表现（2014–2026，$(tex("n = $(ds["n_rs_team_seasons"])"))）。",
        ),
        DOM.p(
            "然而，注意表 1 最右一列：",
            DOM.strong("头号球星天赋（$(tex("\\mathrm{PIE}_{\\max}"))）随着控球时长单调上升"),
            "（从第 1 组的 $(_poss_fmt_num(q1["star_pie_mean"]; digits = 3)) 升至第 4 组的 $(_poss_fmt_num(q4["star_pie_mean"]; digits = 3))）。表 2 的嵌套混合效应模型对比揭开了这层混杂：单靠所有控球与传切风格变量（M3）只能解释 $(_poss_fmt_pct(m_m3["marginal_r2"])) 的进攻效率方差；而仅凭头号球星 PIE 与核心真实命中率两个天赋代理指标（M4），就解释了高达 ",
            DOM.strong(_poss_fmt_pct(m_m4["marginal_r2"])),
            " 的方差。加入风格指标形成全模型（M5）后，解释力提高至 $(_poss_fmt_pct(m_m5["marginal_r2"]))，头号持球手控球时间的标准差效应从朴素模型的 $(_poss_fmt_num(fe_naive["estimate"]; signed = true)) 明显回落到 $(_poss_fmt_num(fe_full_top["estimate"]; signed = true))（$(tex("p $(_poss_fmt_pval_eq(fe_full_top["p_value"]))"))；剔除含赛季中交易核心的 $(ds["n_rs_traded_top1"]) 支球队后依然稳健为 $(_poss_fmt_num(fe_notrade["estimate"]; signed = true))，$(tex("p $(_poss_fmt_pval_eq(fe_notrade["p_value"]))"))；改用全队控球集中度 HHI 或占比衡量也同样显著，分别为 $(_poss_fmt_num(fe_hhi["estimate"]; signed = true)) 与 $(_poss_fmt_num(fe_share["estimate"]; signed = true))）。",
        ),
        data_table(
            ["模型规格", "自由度", "AIC", "ΔAIC", "边际 R²", "条件 R²", "似然比检验 p 值（vs. M0）"],
            cmp_rows;
            caption = "表 2：常规赛团队相对进攻效率（rORtg）线性混合效应模型序列比较（随机效应为球队特质 $(tex("u_k"))）。",
        ),
        callout_box(
            "指标说明：表 2 中的模型评估统计量该如何解读？",
            [
                "• 自由度（DoF）：模型一共估计了多少个参数，自由度越大说明模型越复杂。",
                "• AIC 与 " * tex("\\Delta\\mathrm{AIC}") * "：赤池信息准则（Akaike Information Criterion），用来在“拟合优度”和“防止过拟合”之间做权衡——数值越小越好。" * tex("\\Delta\\mathrm{AIC} = \\mathrm{AIC} - \\mathrm{AIC}_{\\min}") * " 表示当前模型与表中最佳模型的差距：小于 2 说明两者几乎打平，大于 10 则说明拟合明显落后（如 M5 与 M6 仅差 1.96，说明加上二次项并无必要）。",
                "• 边际 " * tex("R^2") * " 与条件 " * tex("R^2") * "：混合效应模型的方差解释比例。边际 " * tex("R^2") * " 只看固定效应（控球风格、球星天赋等变量）能解释多少球队进攻效率差异；条件 " * tex("R^2") * " 则在此基础上再计入球队自身长期随机效应（" * tex("u_k") * "）的贡献。",
                "• 似然比检验 " * tex("p") * " 值（vs. M0）：检验当前模型相比什么都不加的空模型（M0），对数似然值的提升是否具有统计显著性。" * tex("p < 0.05") * " 通常视为显著，" * tex("p < 0.0001") * " 说明解释力提升高度显著。",
            ];
            kind = :insight,
        ),
        DOM.p(
            "同时，二次项检验（M6 vs. M5）表明常规赛 ",
            tex("\\mathrm{rORtg}"),
            " 并未出现显著的倒 U 型拐点（二次项系数 $(_poss_fmt_num(fe_full_quad_sq["estimate"]; signed = true))，$(tex("p $(_poss_fmt_pval_eq(fe_full_quad_sq["p_value"]))"))）。如图 2 右栏所示，一旦把球星 PIE 与真实命中率固定在联盟均值，控球时间斜率变得平缓得多；表面陡峭的上升曲线，有相当大一部分其实是“强星本身天赋更高”的投射。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_dominance_vs_offense"]);
            number = "图 2",
            title = "常规赛头号持球手控球时间与团队进攻效率：朴素关联 vs. 控制球星天赋后边际效应",
            caption = "左图（Panel A）为原始散点、四分位均值及未控制天赋时的二次拟合曲线；右图（Panel B）将球星 PIE、核心真实命中率与传球数固定在联盟均值，展示控球时间自身的边际效应（青线及 95% 置信区间）与朴素曲线（橙虚线）的差距。",
        ),
        DOM.p(
            "为什么控制了核心真实命中率之后，单核控球在常规赛依然能带来一点净进攻增益（$(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) rORtg/SD），却又无法转化成显著的常规赛胜率提升（$(_poss_fmt_pp(ff_win_top["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_win_top["p_value"]))"))；净效率 $(_poss_fmt_num(ff_net_top["estimate"]; signed = true))，$(tex("p $(_poss_fmt_pval_eq(ff_net_top["p_value"]))"))）？图 3 的四要素与胜负拆解给出了基于篮球直觉的回答：",
        ),
        DOM.p(
            "• ",
            DOM.strong("单核持球赢在造罚球与稳失误"),
            "：头号持球手控球每高出 1 个标准差，对应全队相对罚球率显著偏高 $(_poss_fmt_pp(ff_fta_top["estimate"]))（$(tex("p $(_poss_fmt_pval_eq(ff_fta_top["p_value"]))"))），而与相对有效命中率 eFG% 的直接关联则不显著（$(_poss_fmt_pp(ff_efg_top["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_efg_top["p_value"]))"))）。强持球手不断调用挡拆与单打，本质上是一种低失误、靠制造犯规稳定下限的进攻方式。",
        ),
        DOM.p(
            "• ",
            DOM.strong("多传球赢在投篮质量与助攻协同，但伴随失误与罚球权衡"),
            "：控制天赋代理指标后，团队场均传球数每高出 1 个标准差，对应相对有效命中率 eFG%（$(_poss_fmt_pp(ff_efg_pass["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_efg_pass["p_value"]))"))）和助攻率（$(_poss_fmt_pp(ff_ast_pass["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_ast_pass["p_value"]))"))）均显著偏高，但同时伴随略高的失误率（$(_poss_fmt_pp(ff_tov_pass["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_tov_pass["p_value"]))"))）与偏低的罚球率（$(_poss_fmt_pp(ff_fta_pass["estimate"]))，$(tex("p $(_poss_fmt_pval_eq(ff_fta_pass["p_value"]))"))），因此在常规赛纯进攻效率上正负效应大致相互抵消。",
        ),
        DOM.p(
            "• ",
            DOM.strong("一个有趣的跑动指标现象"),
            "：在控制传球与天赋后，团队总进攻跑动距离（",
            tex("z_{\\mathrm{Dist}}"),
            "）与 ",
            tex("\\mathrm{rORtg}"),
            " 呈负相关（$(_poss_fmt_num(fe_full_dist["estimate"]; signed = true))，$(tex("p $(_poss_fmt_pval_eq(fe_full_dist["p_value"]))"))）。这符合现代追踪研究的常见规律：单纯跑得多往往包含大量无功折返、回合末段被迫兜圈找机会，或者阵地战打不开局面后的无效跑动；真正有效的跑位是",
            DOM.strong("用更精简、更高质量的传导与切入直接终结回合"),
            "，而不是纯粹堆砌跑动里程。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_four_factors_forest"]);
            number = "图 3",
            title = "控制球星天赋后，控球与传切维度对进攻四要素及胜率的标准化影响",
            caption = "各子图横轴为自变量变化 1 个标准差（SD）对应的结果变量变化及 95% 置信区间（已控制球星 PIE 与核心真实命中率）。",
        ),
    ]

    quad_rows = [
        [
            _poss_quad_zh(r["quadrant"]),
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["top1_top_pg_mean"])) 分",
            "$(_poss_fmt_num(r["team_passes_pg_mean"]; digits = 1)) 次",
            _poss_fmt_num(r["r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["w_pct_mean"]),
            _poss_fmt_num(r["po_r_ortg_delta_mean"]; signed = true),
            "$(r["n_conf_finals"]) / $(r["n_champions"])",
        ] for r in quads
    ]

    hv_rows = [
        [
            _poss_arch_zh(r["archetype"]),
            string(r["n_player_seasons"]),
            "$(_poss_fmt_num(r["avg_sec_per_touch_mean"])) 秒",
            "$(_poss_fmt_num(r["time_of_poss_pg_mean"])) 分",
            "$(_poss_fmt_num(r["passes_made_pg_mean"]; digits = 1)) 次",
            _poss_fmt_num(r["team_r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["team_w_pct_mean"]),
        ] for r in hv_sum
    ]

    sec5 = [
        DOM.h2("五、风格象限与“快传轴心”的启示"),
        DOM.p(
            "把常规赛球队按头号持球手控球时间中位数与全队场均传球数中位数切成 2×2 四个象限（表 3 与图 4），常规赛与季后赛之间的统计分化便清晰显现：",
        ),
        data_table(
            ["进攻流派象限", "样本数", "头号控球时长", "全队传球数", "常规赛 rORtg", "常规赛胜率", "季后赛 rORtg 变化", "分决 / 冠军数"],
            quad_rows;
            caption = "表 3：2×2 进攻风格象限（以样本中位数切分）的常规赛火力与季后赛战绩对比（2014–2026）。",
        ),
        DOM.p(
            "“大核持球单打（高控球/低传球）”象限拥有最高的常规赛平均火力（$(_poss_fmt_num(q_helio["r_ortg_mean"]; signed = true))），但在季后赛遭遇了高达 ",
            DOM.strong("$(_poss_fmt_num(q_helio["po_r_ortg_delta_mean"]; signed = true)) 分/百回合"),
            " 的效率滑坡，$(q_helio["n_teams"]) 支球队仅产出 $(q_helio["n_conf_finals"]) 次分区决赛与 $(q_helio["n_champions"]) 座总冠军；反观“均衡传切（低控球/高传球）”象限，虽然常规赛均值包含了不少处于重建期的传切青年军，但季后赛仅下滑 $(_poss_fmt_num(q_motion["po_r_ortg_delta_mean"]; signed = true)) 分，却贡献了全联盟最多的 ",
            DOM.strong("$(q_motion["n_conf_finals"]) 次分区决赛与 $(q_motion["n_champions"]) 座总冠军"),
            "（占全部 13 冠的近一半）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_style_quadrant"]);
            number = "图 4",
            title = "NBA 球队进攻风格四象限地图：单核控球时长 vs. 全队传球次数",
            caption = "虚线为全样本中位数；圆点颜色代表常规赛相对进攻效率（rORtg），金色五角星标注历届 NBA 总冠军，同时标出 2014 马刺、2016 勇士、2019 火箭、2023 掘金、2024 凯尔特人/独行侠与 2026 尼克斯等代表球队。",
        ),
        DOM.p(
            "更有意思的是，如果我们只筛选场均触球至少 65 次的“球队进攻发动机”，按照他们",
            DOM.strong("平均每次触球停留秒数"),
            "分成三类（表 4 与图 5），就可以回应一个常见的战术误解——“团队配合是否意味着没有核心？”数据并不支持这种非此即彼的看法。以尼古拉·约基奇、多曼塔斯·萨博尼斯为代表的",
            DOM.strong("快传轴心（Quick-Touch Hub）"),
            "虽然同样承担着全队核心发起职责，但平均每次触球仅 $(_poss_fmt_num(arch_hub["avg_sec_per_touch_mean"])) 秒、场均累计持球只有 $(_poss_fmt_num(arch_hub["time_of_poss_pg_mean"])) 分钟（不到大核持球流派 $(_poss_fmt_num(arch_hel["time_of_poss_pg_mean"])) 分钟的一半），却同样带动球队打出了 $(_poss_fmt_num(arch_hub["team_r_ortg_mean"]; signed = true)) 的相对进攻效率与 ",
            DOM.strong(_poss_fmt_pct(arch_hub["team_w_pct_mean"])),
            " 的团队胜率。从图 5B 可以看出，在未控制球员与阵容天赋的常规赛原始均值对比中，三类核心所在球队的胜率（$(_poss_fmt_pct(arch_hub["team_w_pct_mean"]))、$(_poss_fmt_pct(arch_bal["team_w_pct_mean"])) 与 $(_poss_fmt_pct(arch_hel["team_w_pct_mean"]))）和相对进攻效率（95% 置信区间彼此重叠）并无显著的单调分化；这恰恰说明，快传轴心的核心意义在于用不到一半的持球时长即可支撑起与大核流派相当的常规赛团队产出，而要剥离球星天赋混杂、看清风格本身的净效应，仍需依赖前述混合效应模型与下文同球星纵向对比及季后赛检验。",
        ),
        data_table(
            ["高频发动引擎类型", "球员赛季数", "每次触球时长", "场均控球时间", "场均传球数", "所在球队 rORtg", "所在球队胜率"],
            hv_rows;
            caption = "表 4：场均触球 ≥ 65 次的高频进攻核心按决策速度（$(tex("\\mathrm{Sec/Touch}"))）分层对比。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_hub_vs_heliocentric"]);
            number = "图 5",
            title = "高频进攻核心流派对比：快传轴心 vs. 持球大核",
            caption = "左图（Panel A）展示场均 ≥ 65 次触球球员的单次触球时长与球队 rORtg 分布；右图（Panel B）比较三类核心所在球队的平均 rORtg（±95% CI）与胜率。",
        ),
    ]

    within_rows = [
        [
            r["term"] == "(Intercept)" ? "截距项" :
                r["term"] == "top_within" ? "个体内控球变化 ($(tex("\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i")), 分/场)" :
                r["term"] == "top_between" ? "个体间平均控球 ($(tex("\\overline{\\mathrm{TOP}}_i")), 分/场)" :
                r["term"] == "z_player_ts" ? "球员真实命中率 ($(tex("z_{\\mathrm{TS}}")))" :
                "球员影响力 ($(tex("z_{\\mathrm{PIE}}")))",
            _poss_fmt_num(r["estimate"]; digits = 3, signed = true),
            _poss_fmt_num(r["std_error"]; digits = 3),
            _poss_fmt_num(r["z_value"]; digits = 2, signed = true),
            _poss_fmt_pval(r["p_value"]),
            "[$(_poss_fmt_num(r["ci_low"]; digits = 2, signed = true)), $(_poss_fmt_num(r["ci_high"]; digits = 2, signed = true))]",
        ] for r in w_fe
    ]

    iconic_rows = [
        [
            r["tag"],
            r["top1_player_name"],
            "$(_poss_fmt_num(r["top1_top_pg"])) 分",
            "$(_poss_fmt_num(r["top1_sec_per_touch"])) 秒",
            "$(_poss_fmt_num(r["team_passes_pg"]; digits = 1)) 次",
            _poss_fmt_num(r["r_ortg"]; signed = true),
            _poss_fmt_pct(r["w_pct"]),
            r["po_round"],
        ] for r in cases["iconic_teams"]
    ]

    sec6 = [
        DOM.h2("六、同一球星的纵向对比：Mundlak 个体内分解与经典转型"),
        DOM.p(
            "如果前面的团队模型仍有“不同球星不可比”的疑虑，那么 Mundlak 个体内模型（表 5，覆盖 $(mods["within_player_n_players"]) 名至少打满 3 季的稳定主控手、共 $(mods["within_player_n_obs"]) 个球员赛季）则提供了更进一步的个体内检验视角。估计结果呈现出明显的方向反转：当我们锁定",
            DOM.strong("同一名球星"),
            "的个人得分效率（",
            tex("z_{\\mathrm{TS}}"),
            "）和整体贡献（",
            tex("z_{\\mathrm{PIE}}"),
            "）之后，他相对于自己生涯均值的年度控球时长变化 ",
            tex("\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i"),
            " 的系数为 ",
            DOM.strong("$(_poss_fmt_num(w_in["estimate"]; signed = true)) rORtg/分钟"),
            "（$(tex("z = $(_poss_fmt_num(w_in["z_value"]; signed = true)),\\; p $(_poss_fmt_pval_eq(w_in["p_value"]))"))）。",
        ),
        data_table(
            ["Mundlak 混合效应项", "估计系数", "标准误", "z 值", "p 值", "95% 置信区间"],
            within_rows;
            caption = "表 5：高使用率主控手 Mundlak 个体内-个体间混合效应模型（因变量：所在球队 rORtg；边际 R² = $(_poss_fmt_pct(mods["within_player_r2m"]))）。",
        ),
        DOM.p(
            "这意味着什么？",
            DOM.strong("并非“球星多持球就能带飞球队”，而是“当一名球星被迫独自扛起更多持球时间时，往往说明球队缺少第二持球点与团队协同，进攻效率反而明显下滑”"),
            "。图 6 左栏展示的三支代表性球队的跨赛季轨迹，为这一统计关联提供了具体案例参照：",
        ),
        DOM.p(
            "• ",
            DOM.strong("金州勇士（2014 → 2019）"),
            "：2013–14 赛季马克·杰克逊执教下，史蒂芬·库里场均持球高达 7.39 分钟，球队传球仅 262.7 次，团队 rORtg 只有 +0.62；2014–15 赛季史蒂夫·科尔推行传切体系后，库里场均持球降到 5.62 分钟（此后进一步降至 5.09–5.79 分钟），全队传球跃升至 306.6–323.3 次，团队 rORtg 同步跃升至 +5.66 至 +7.94，并建立五年三冠王朝。",
        ),
        DOM.p(
            "• ",
            DOM.strong("达拉斯独行侠（2020 → 2024）"),
            "：东契奇生涯早中期（2021–2023）场均持球一度达到 8.92–9.34 分钟，球队进攻端虽能维持正数（+1.12 至 +2.89）却始终伴随疲惫与轮换割裂；2023–24 赛季随着凯里·欧文完整融入并分担持球，东契奇场均控球回落至 8.35 分钟，球队稳居正效率（+2.45）并一路杀入总决赛。",
        ),
        DOM.p(
            "• ",
            DOM.strong("休斯顿火箭与詹姆斯·哈登（2017–2026）"),
            "：哈登在德安东尼体系下的 2017–2019 年把大核控球推向艺术化巅峰（场均持球 8.81–9.26 分钟、每次触球 5.78–6.37 秒，打出了 +5.18 至 +6.26 的顶尖常规赛 rORtg），而当年保罗在场的 2018 年（持球略降至 8.81 分）恰是他常规赛净效率与季后赛高度最好的一年（79.3% 胜率、西决抢七）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_within_star_trajectories"]);
            number = "图 6",
            title = "纵向视角：经典球队转型路径与 Mundlak 同一球星控球时间个体内斜率",
            caption = "左图（Panel A）追踪勇士（2014–2019）、独行侠（2020–2026）与掘金（2018–2026）的控球时间与团队 rORtg 迁移路径；右图（Panel B）展示控制个人 TS% 与 PIE 后，同一球星年度控球时间变化对球队 rORtg 的负向斜率。",
        ),
        data_table(
            ["代表球队与赛季", "头号持球手", "控球时间", "每次触球", "全队传球数", "rORtg", "胜率", "季后赛终点"],
            iconic_rows;
            caption = "表 6：NBA 追踪时代不同进攻流派的标志性球队档案（2014–2026）。",
        ),
    ]

    tier_rows = [
        [
            _poss_tier_zh(r["tier_label"]),
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["rs_top1_top_pg_mean"])) 分",
            _poss_fmt_num(r["rs_r_ortg_mean"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_mean"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_delta_mean"]; signed = true),
            _poss_fmt_pct(r["conf_finals_rate"]),
            _poss_fmt_pct(r["champion_rate"]),
        ] for r in po_tiers
    ]

    po_lmm_rows = [
        [
            "常规赛头号控球时长 (1 SD)",
            _poss_fmt_num(po_d_top["estimate"]; signed = true),
            _poss_fmt_pval(po_d_top["p_value"]),
            _poss_fmt_num(po_w_top["estimate"]; signed = true),
            _poss_fmt_pval(po_w_top["p_value"]),
        ],
        [
            "常规赛全队传球数 (1 SD)",
            _poss_fmt_num(po_d_pass["estimate"]; signed = true),
            _poss_fmt_pval(po_d_pass["p_value"]),
            _poss_fmt_num(po_w_pass["estimate"]; signed = true),
            _poss_fmt_pval(po_w_pass["p_value"]),
        ],
    ]

    champ_rows = [
        [
            string(r["season"]),
            r["team_abbreviation"],
            r["top1_player_name"],
            "$(_poss_fmt_num(r["rs_top1_top_pg"])) 分 ($(round(Int, 100 * r["top1_top_pctile"]))%)",
            _poss_fmt_num(r["rs_top_hhi"]; digits = 3),
            "$(_poss_fmt_num(r["rs_team_passes_pg"]; digits = 1)) 次 ($(round(Int, 100 * r["passes_pctile"]))%)",
            _poss_fmt_num(r["rs_r_ortg"]; signed = true),
            _poss_fmt_num(r["po_r_ortg"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_delta"]; signed = true),
        ] for r in diag["champions"]
    ]

    sec7 = [
        DOM.h2("七、季后赛表现检验与 13 支总冠军档案"),
        DOM.p(
            "常规赛中，单一持球核心可以在 82 场赛程中稳定应对多样化的对手；而季后赛七场四胜制下的针对性夹击、换防调整与体能消耗，则是观察进攻体系抗压能力的重要场景。将全部 $(ds["n_paired_playoff_teams"]) 支季后赛球队按常规赛控球集中度三等分后（表 7 与图 7），分化非常鲜明：",
        ),
        data_table(
            ["常规赛控球集中度三分位", "样本数", "RS 头号控球", "RS rORtg", "PO rORtg", "季后赛 rORtg 变化", "进分区决赛率", "夺冠率"],
            tier_rows;
            caption = "表 7：全部 $(ds["n_paired_playoff_teams"]) 支季后赛球队按常规赛头号持球手控球时长三分位的表现与晋级率。",
        ),
        DOM.p(
            "高控球集中度组虽然带着最高的常规赛进攻火力（$(_poss_fmt_num(tier_high["rs_r_ortg_mean"]; signed = true))）踏入季后赛，但晋级分区决赛的比例只有 ",
            DOM.strong(_poss_fmt_pct(tier_high["conf_finals_rate"])),
            "，夺冠率更低至 ",
            DOM.strong(_poss_fmt_pct(tier_high["champion_rate"])),
            "；而低集中度组进分决率高达 $(_poss_fmt_pct(tier_low["conf_finals_rate"]))、夺冠率高达 $(_poss_fmt_pct(tier_low["champion_rate"]))。进一步在混合效应模型中同时控制常规赛 ",
            tex("\\mathrm{rORtg}"),
            " 与球星天赋 ",
            tex("\\mathrm{PIE}_{\\max}"),
            " 后（表 8），",
            DOM.strong("在纳入模型的球风因子中，常规赛全队传球数是唯一同时显著正向预测季后赛进攻留存与胜场数的指标"),
            "：常规赛传球数每高出 1 个标准差，对应季后赛相对进攻效率多留存 $(_poss_fmt_num(po_d_pass["estimate"]; signed = true)) 分（$(tex("p $(_poss_fmt_pval_eq(po_d_pass["p_value"]))"))），对应季后赛胜场高出 $(_poss_fmt_num(po_w_pass["estimate"]; signed = true)) 场（$(tex("p $(_poss_fmt_pval_eq(po_w_pass["p_value"]))"))）。",
        ),
        data_table(
            ["常规赛球风预测因子（已控制 RS $(tex("\\mathrm{rORtg}")) 与 $(tex("\\mathrm{PIE}_{\\max}"))）", "对季后赛 rORtg 变化效应", "p 值", "对季后赛胜场效应", "p 值"],
            po_lmm_rows;
            caption = "表 8：季后赛进攻效率留存（$(tex("\\Delta\\mathrm{rORtg}_{\\mathrm{PO}}"))）与季后赛胜场（$(tex("W_{\\mathrm{PO}}"))）LMM 关键球风系数（$(tex("n = $(ds["n_paired_playoff_teams"])"))）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_playoff_translation"]);
            number = "图 7",
            title = "季后赛进攻转化率：常规赛控球集中度 vs. 季后赛进攻留存与晋级深度",
            caption = "左图（Panel A）展示常规赛头号控球时间与季后赛 rORtg 变化的散点分布（金色星标为总冠军）；右图（Panel B）对比低、中、高集中度三分位组的常规赛/季后赛 rORtg 哑铃迁移及分决/夺冠率。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_concentration_vs_winning"]);
            number = "图 8",
            title = "全队控球分散度（有效持球人数与 HHI）与常规赛胜率、季后赛轮次的关系",
            caption = "左图（Panel A）显示有效持球人数（1/HHI）与常规赛胜率的关系（中低分散度区间即 6–7 名有效持球点胜率最高，过度无核分散则常对应平民重建队）；右图（Panel B）展示总冠军在所有季后赛轮次中拥有最低的平均 HHI 集中度。",
        ),
        DOM.p(
            "最后，把 2014–2026 年全部 $(cvf["n_champions"]) 支 NBA 总冠军与其余 $(cvf["n_non_champion_playoff"]) 支季后赛陪跑球队放在一起（表 9）展示：",
        ),
        DOM.p(
            "整体而言，总冠军球队常规赛头号持球手的平均控球时长更低（",
            DOM.strong("$(_poss_fmt_num(cvf["champ_mean_top1_top_pg"])) vs. $(_poss_fmt_num(cvf["field_mean_top1_top_pg"])) 分钟"),
            "），全队控球集中度 HHI 更低（$(_poss_fmt_num(cvf["champ_mean_top_hhi"]; digits = 3)) vs. $(_poss_fmt_num(cvf["field_mean_top_hhi"]; digits = 3))），传球更多（$(_poss_fmt_num(cvf["champ_mean_team_passes_pg"]; digits = 1)) vs. $(_poss_fmt_num(cvf["field_mean_team_passes_pg"]; digits = 1)) 次/场），且在季后赛中相对进攻效率平均",
            DOM.strong("逆势提升 $(_poss_fmt_num(cvf["champ_mean_po_r_ortg_delta"]; signed = true)) 分"),
            "（其余季后赛球队平均下跌 $(_poss_fmt_num(cvf["field_mean_po_r_ortg_delta"]; signed = true)) 分）。",
        ),
        DOM.p(
            "但我们也必须指出近两年出现的新变化：在 2014–2024 年的 11 个总冠军里，多达 10 支球队的头号持球手控球时长都处于当季联盟第 40 百分位甚至更低（仅 2020 湖人勒布朗·詹姆斯例外，处于第 83 百分位）；然而 ",
            DOM.strong("2025 雷霆（亚历山大 6.64 分钟，第 73 百分位）"),
            " 与 ",
            DOM.strong("2026 尼克斯（布伦森 8.00 分钟，第 100 百分位，季后赛 rORtg 大涨 +6.45）"),
            " 表明，当持球核心具备低失误率、高效中距离惩罚能力并搭配五外空间配置时，现代高持球后卫同样能够在季后赛取得成功。不过从 2014–2026 年的整体分布来看，此类路径的占比仍然偏低，对核心能力与阵容配置的要求更为苛刻。",
        ),
        data_table(
            ["夺冠年份", "球队", "头号持球手", "RS 控球时长 (分位)", "RS HHI", "RS 传球数 (分位)", "RS rORtg", "PO rORtg", "季后赛变化"],
            champ_rows;
            caption = "表 9：2014–2026 年全部 13 支 NBA 总冠军球队的控球结构与季后赛进攻表现。",
        ),
    ]

    sec8 = [
        DOM.h2("八、研究局限与启示"),
        DOM.p(
            "本研究基于赛季汇总的光学追踪数据，有两点统计边界需要说明：第一，常规赛中少数球队在赛季中期发生交易（本样本共 $(ds["n_rs_traded_top1"]) 支），虽然我们已按球队总出场时间对追踪加总做了比例缩放，并验证剔除这批样本后结论不变，但仍无法替代回合级（Play-by-Play）的精确在场阵容追踪；第二，场均控球时间（",
            tex("\\mathrm{TOP}"),
            "）记录的是持球总时长，无法直接把“高水平有球威胁吸引包夹后分球”与“盲目粘球单打”在单回合层面上完全切开。这也是为什么我们需要结合单次触球时长（",
            tex("\\mathrm{Sec/Touch}"),
            "）与传球指标共同解读。",
        ),
        callout_box(
            "回到球场：“五人传切”打法为什么大多时候是更有效的，又该如何吸收“持球核心”的优势？",
            [
                "数据给出的答案并不是非黑即白的“绝对不能持球”。图 8 左栏也清楚地告诉我们：如果一支球队没有任何能撕裂防线的稳定持球点，单纯把球均分给七八个角色球员（最右侧的极端高分散球队），胜率反而跌破 45%。从历史样本的统计规律来看，更具竞争力的进攻配置通常在保留核心牵制力的同时，尽量减少低效的停球消耗：",
                "1）如果你打的是“约基奇/勇士式”的多传球多跑位体系，在过去十余年的季后赛样本中，这类体系往往对应更高的进攻留存率与晋级概率——前提是传球必须伴随真实的掩护、切入和投射威胁，而不是外线无效倒球；",
                "2）即便队内有顶尖单打手，更能放大球队进攻上限的往往也不是让他每回合长时间运球，而是他持球吸引夹击后能否像快传轴心那样迅速做出“0.5 秒决策”，让剩下的四名队友参与进终结里。",
            ];
            kind = :verdict,
        ),
        DOM.div(
            "# 运行完整测试、重算 2014–2026 真实追踪模型并导出双语网站：\n" *
                "julia --project=. -e 'using Pkg; Pkg.test()'\n" *
                "julia --project=articles articles/possession/run.jl\n" *
                "julia --project=site site/build.jl",
            ;
            class = "formula-box",
        ),
    ]

    return [
        hero,
        kpis,
        verdict,
        DOM.article(sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8...),
    ]
end
