# Chinese (中文) canonical prose, tables, and captions for Topic 4: 命中率推断、连中反推与预测研究

function _acc_shot_zh(name::AbstractString)
    name == "Free Throw" && return "罚球"
    name == "3-Pointers (All)" && return "三分球（全部）"
    name == "Corner 3" && return "底角三分"
    name == "Above-the-Break 3" && return "弧顶与侧翼三分"
    name == "Mid-Range" && return "中距离跳投"
    name == "Restricted Area" && return "合理冲撞区（篮下）"
    name == "Corner 3 (Catch / Jump Shot)" && return "底角接球/普通跳投三分"
    name == "Above-the-Break 3 (Catch / Jump Shot)" && return "弧顶与侧翼普通跳投三分"
    name == "3PT Pullup / Stepback" && return "三分急停 / 后撤步跳投"
    name == "Deep 3 (>= 28 ft)" && return "超远三分（大于等于 28 英尺）"
    return name
end

function _acc_scenario_3pt_zh(lbl::AbstractString)
    lbl == "Pickup 4/6 (66.7%)" && return "野球单场 6 中 4（66.7%）"
    lbl == "Pickup 3/10 (30.0%)" && return "野球单场 10 中 3（30.0%）"
    lbl == "Practice 15/30 (50.0%)" && return "半小时训练 30 中 15（50.0%）"
    lbl == "1h Gym 55/100 (55.0%)" && return "一小时训练 100 中 55（55.0%）"
    lbl == "1h Gym 110/200 (55.0%)" && return "高强度训练 200 中 110（55.0%）"
    lbl == "Cold Gym 25/100 (25.0%)" && return "手感低迷训练 100 中 25（25.0%）"
    return lbl
end

function _acc_scenario_ft_zh(lbl::AbstractString)
    lbl == "Warmup 8/10 (80.0%)" && return "热身 10 中 8（80.0%）"
    lbl == "Session 22/30 (73.3%)" && return "一轮罚球 30 中 22（73.3%）"
    lbl == "Drill 40/50 (80.0%)" && return "专注练习 50 中 40（80.0%）"
    lbl == "100-FT 82/100 (82.0%)" && return "百球测试 100 中 82（82.0%）"
    lbl == "Sharp 92/100 (92.0%)" && return "火热测试 100 中 92（92.0%）"
    return lbl
end

function _acc_streak_lbl_zh(lbl::AbstractString)
    lbl == "Isolated 10/10" && return "孤立 10 投全中（无搜寻窗口）"
    lbl == "Isolated 5/5" && return "孤立 5 投全中（无搜寻窗口）"
    lbl == "N = 20" && return "总窗口 20 球内达成"
    lbl == "N = 30" && return "总窗口 30 球内达成"
    lbl == "N = 50" && return "总窗口 50 球内达成"
    lbl == "N = 100" && return "总窗口 100 球内达成"
    lbl == "N = 200" && return "总窗口 200 球内达成"
    lbl == "First hit T10 = 50" && return "停时规则：第 50 球首次完成 10 连中"
    lbl == "First hit T5 = 50" && return "停时规则：第 50 球首次完成 5 连中"
    return lbl
end

function _acc_est_zh(name::AbstractString)
    name == "Raw MLE" && return "原始样本命中率"
    name == "Raw Year-t" && return "原始第 " * tex("t") * " 赛季命中率"
    name == "Empirical Bayes" && return "经验贝叶斯收缩"
    name == "Multi-Signal EB" && return "多信号联合收缩（含罚球与出手结构）"
    return name
end

function _acc_proto_zh(name::AbstractString)
    name == "Full Counts (makes / N)" && return "完整记录命中数与总出手（" * tex("k / N") * "）"
    name == "Waiting Time (T_k <= N)" && return "只记录第几球首次达成 5 连中（" * tex("T_5") * "）"
    name == "Binary Streak (L_N >= k)" && return "只记得“是否出现过 5 连中”（" * tex("L_N \\ge 5") * "）"
    return name
end

function _acc_regime_zh(reg::AbstractString, pnm::AbstractString)
    reg == "i.i.d. Baseline" && return "独立同分布基准（无波动、无热手）"
    if reg == "Session Overdispersion"
        val = strip(split(pnm, "=")[end])
        return "场间状态波动（" * tex("\\sigma_{\\text{logit}} = $(val)") * "）"
    end
    if reg == "Markov Hot Hand"
        val = strip(split(pnm, "=")[end])
        return "一阶马尔可夫热手（" * tex("\\Delta_{\\text{logit}} = +$(val)") * "）"
    end
    return reg
end

function accuracy_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    ps = res["precision_and_stabilization"]
    bs = res["bayesian_shrinkage"]
    si = res["streak_inverse"]
    nba = res["nba_empirical"]
    ctx = res["context_and_scouting"]
    figs = res["figures"]

    prec_rows = ps["precision_table"]
    p35_n20 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 20)
    p35_n100 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 100)
    p35_n400 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 400)
    p75_n100 = _acc_find_by2(prec_rows, "target_p", 0.75, "n_shots", 100)

    priors = ps["population_priors"]
    pr_nba_3p = _acc_find_by(priors, "name", "NBA 3PT")
    pr_var_3p = _acc_find_by(priors, "name", "Varsity / Gym 3PT")
    pr_am_3p = _acc_find_by(priors, "name", "Pickup / Amateur 3PT")
    pr_am_ft = _acc_find_by(priors, "name", "Pickup / Amateur FT")

    ft_wait = si["ft_waiting_table"]
    ft_w75 = _acc_find_by(ft_wait, "true_p", 0.75)
    ft_w80 = _acc_find_by(ft_wait, "true_p", 0.8)
    ft_w85 = _acc_find_by(ft_wait, "true_p", 0.85)
    ft_w90 = _acc_find_by(ft_wait, "true_p", 0.9)

    tp_wait = si["tp_waiting_table"]
    tp_w35 = _acc_find_by(tp_wait, "true_p", 0.35)
    tp_w40 = _acc_find_by(tp_wait, "true_p", 0.4)
    tp_w50 = _acc_find_by(tp_wait, "true_p", 0.5)
    tp_w60 = _acc_find_by(tp_wait, "true_p", 0.6)

    ft_posts = si["ft_10_posteriors"]
    ft_p_iso = _acc_find_by(ft_posts, "label", "Isolated 10/10")
    ft_p_50 = _acc_find_by(ft_posts, "label", "N = 50")
    ft_p_100 = _acc_find_by(ft_posts, "label", "N = 100")

    tp_posts = si["tp_5_posteriors"]
    tp_p_iso = _acc_find_by(tp_posts, "label", "Isolated 5/5")
    tp_p_100 = _acc_find_by(tp_posts, "label", "N = 100")
    tp_p_200 = _acc_find_by(tp_posts, "label", "N = 200")

    stop_posts = si["stopping_rule_posteriors"]
    stop_ft50 = _acc_find_by(stop_posts, "label", "First hit T10 = 50")
    stop_tp50 = _acc_find_by(stop_posts, "label", "First hit T5 = 50")

    nba_stab = nba["stabilization"]
    stab_ft = _acc_find_by(nba_stab, "shot_type", "Free Throw")
    stab_3p = _acc_find_by(nba_stab, "shot_type", "3-Pointers (All)")
    stab_c3 = _acc_find_by(nba_stab, "shot_type", "Corner 3")
    stab_atb = _acc_find_by(nba_stab, "shot_type", "Above-the-Break 3")

    e3 = nba["early_3pt_metrics"]
    e3_25_mle = _acc_find_by2(e3, "n_obs", 25, "estimator", "Raw MLE")
    e3_25_eb = _acc_find_by2(e3, "n_obs", 25, "estimator", "Empirical Bayes")
    e3_100_mle = _acc_find_by2(e3, "n_obs", 100, "estimator", "Raw MLE")
    e3_100_eb = _acc_find_by2(e3, "n_obs", 100, "estimator", "Empirical Bayes")
    e3_100_mul = _acc_find_by2(e3, "n_obs", 100, "estimator", "Multi-Signal EB")

    c3_rows = nba["cross_3pt_metrics"]
    c3_mle = _acc_find_by(c3_rows, "estimator", "Raw Year-t")
    c3_eb = _acc_find_by(c3_rows, "estimator", "Empirical Bayes")
    c3_mul = _acc_find_by(c3_rows, "estimator", "Multi-Signal EB")

    sv3_rows = nba["streak_validation_3pt"]
    sv3_36_40 = _acc_find_by(sv3_rows, "accuracy_bin", "36% – 40%")
    sv3_ge40 = _acc_find_by(sv3_rows, "accuracy_bin", ">= 40%")

    ex_rows = nba["notable_100_3pa_examples"]
    jokic_ex = _acc_find_by(ex_rows, "player_name", "Nikola Jokic")

    sens3 = si["sensitivity_3pt"]
    sens3_od35 = _acc_find_by2(sens3, "regime", "Session Overdispersion", "param_val", 0.35)
    sens3_mk30 = _acc_find_by2(sens3, "regime", "Markov Hot Hand", "param_val", 0.3)

    pr_rows = ctx["scouting_protocols"]
    pr_40_full = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Full Counts (makes / N)")
    pr_40_wait = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Waiting Time (T_k <= N)")
    pr_40_bin = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Binary Streak (L_N >= k)")

    hero = DOM.section(
        DOM.span("专题四 · 命中率推断、连中反推与预测"; class = "topic-badge"),
        DOM.h1("“罚球十连中不难”与“三分五连中常见”：如何从小样本反推真实命中率？"; class = "article-title"),
        DOM.p(
            "一场野球三分 6 中 4、一小时训练轻松打出三分 5 连中，或者在罚球线完成一次 10 连中——这些有限观察究竟能告诉我们多少关于球员真实水准的信息？" *
                "本文从精确二项抽样、Beta-Binomial 经验贝叶斯收缩与马尔可夫链连中逆问题出发，并结合 $(ds["season_label"]) 赛季 NBA 全部 $(_acc_fmt_int(ds["n_total_shots"])) 次逐球出手与 $(ds["season_min"])–$(ds["season_max"]) 跨赛季样本，系统回答“看多少球才算准”以及“如何从有限观察反推真实命中率”。";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("实证样本：$(ds["season_label"]) 逐球（$(_acc_fmt_int(ds["n_3pt"])) 次三分 / $(_acc_fmt_int(ds["n_ft"])) 次罚球）"),
            DOM.span("方法：Beta-Binomial 经验贝叶斯 · 精确马尔可夫连中链 · 21 点 Gauss–Hermite 波动敏感性"),
            DOM.span("场景：野球场评估 · 一小时训练 · NBA 赛季初预测");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "罚球 10 连中的隐形阈值",
                value = "$(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球",
                note = "80% 罚球手平均仅需 $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球即可打出 10 连中；75% 命中率在 50 球内达成概率也达 $(_acc_fmt_pct(ft_w75["prob_n50"]))",
            ),
            (
                label = "训练三分 5 连中的门槛",
                value = _acc_fmt_pct(tp_w35["prob_n200"]),
                note = "哪怕真实三分只有 35%，一小时投 200 球也有近半概率看到 5 连中；通常只有频繁在 30 球内打出 5 连中，才更倾向于指向 55%–60% 左右的准度",
            ),
            (
                label = "NBA 三分 50% 信号稳定阈值",
                value = "$(_acc_fmt_int(stab_3p["n_50"])) 次",
                note = "弧顶三分需 $(_acc_fmt_int(stab_atb["n_50"])) 次才达到 50% 信度，而罚球仅需 $(_acc_fmt_int(stab_ft["n_50"])) 次",
            ),
            (
                label = "前 100 次三分样本外误差",
                value = "$(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2)) vs. $(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))",
                note = "经验贝叶斯收缩相对原始命中率大幅降低剩余赛季预测 RMSE（前 25 球更是从 $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2)) 降至 $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2))）",
            ),
        ]
    )

    verdict = callout_box(
        "核心结论：小样本容易骗人，但“连中里的隐形分母”骗得更深",
        [
            "在判断一名球员到底有多准时，人们最常犯两个相反的直觉错误：一是在普通比赛只看了 10–30 球就把偶然的高低起伏当成真实水平；二是只记住“轻松打出一次罚球 10 连中 / 三分 5 连中”，却忽略了背后一共投了多少球（隐形分母 " *
                tex("N") *
                "）。严格概率计算表明，真实罚球 80% 的球员投 50 球就有 $(_acc_fmt_pct(ft_w80["prob_n50"])) 概率完成 10 连中，投 100 球高达 $(_acc_fmt_pct(ft_w80["prob_n100"]))；真实三分 40% 的球员投 200 球有 $(_acc_fmt_pct(tp_w40["prob_n200"])) 概率出现 5 连中。",
            "真正决定小样本能否分出高下的，是“群体内部真实差距有多大”与“二项随机噪音有多大”的信噪比。在 NBA 里，射手之间的真实三分水平差距很窄（由 2024–25 赛季数据实测估计的标准差仅约 $(_acc_fmt_pct(stab_3p["true_sd"]))），因此需要累计 $(_acc_fmt_int(stab_3p["n_50"])) 次出手，球员之间观测到的命中率差异才有一半来自真实实力、另一半仍属随机波动（即达到 50% 信度门槛）；相反，由于普通野球场缺乏公开投篮数据库，若以常见的业余水平跨度（约 15% 到 55%，设参考假设标准差为 $(_acc_fmt_pct(pr_am_3p["sd"]))）来建模，大约只需 $(_acc_fmt_int(pr_am_3p["effective_n"])) 次三分出手就能达到同样的 50% 信度门槛。",
            "如果你只看 100 次投篮去评估一位球友：最该记录的是总命中数与总出手数（" *
                tex("k / N") *
                "），而不是只看他有没有连中 5 个。模拟显示，在真实三分 40% 的基准下，只观察“是否出现 5 连中”的估计均方根误差（RMSE）高达 $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2))，相对信息效率仅相当于完整计数的 $(_acc_fmt_pct(pr_40_bin["relative_efficiency"]))——也就是说，同样看 100 球，只记是否连中提取到的有效统计信息量，只抵得上认真记下约 22 球的完整命中数据！",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. 一场野球或一小时训练能说明什么？抽样误差与稳定阈值"),
        DOM.p(
            "假设一名球员真实固定命中率为 ",
            tex("p"),
            "，在独立同分布的条件下观察 ",
            tex("N"),
            " 次出手，命中数服从二项分布 ",
            tex("K \\sim \\text{Binomial}(N, p)"),
            "。单次样本比例 ",
            tex("\\hat{p} = K/N"),
            " 的标准误为 ",
            tex("\\sqrt{p(1-p)/N}"),
            "。这个看似温和的 ",
            tex("1/\\sqrt{N}"),
            " 法则，在篮球常见的出手数下仍存在相当可观的不确定性：当真实三分命中率 ",
            tex("p = 35\\%"),
            " 时，如果只看一场野球的 ",
            tex("N = 20"),
            " 次三分，95% 置信区间半宽高达 ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1))（即真实 35% 的人打出 16% 到 54% 都不足为奇）；哪怕看足 ",
            tex("N = 100"),
            " 球，95% 置信半宽仍有 ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1))；要将不确定性压缩到 ",
            tex("\\pm 5\\%"),
            " 以内，至少需要近 $(_acc_fmt_int(p35_n400["n_shots"])) 次出手。",
        ),
        DOM.p(
            "但“要投多少球才能分出谁比谁准”，并不仅仅取决于单人抽样方差，还取决于你所观察的",
            DOM.strong("参考群体内部真实差距有多大"),
            "。若将群体内球员真实命中率 ",
            tex("p_i"),
            " 建模为先验分布（即在具体观察某个人投篮之前，我们对这类人群总体命中率分布的事前认知）",
            tex("p_i \\sim \\text{Beta}(\\alpha_0, \\beta_0)"),
            "，令有效先验样本量为 ",
            tex("M_0 = \\alpha_0 + \\beta_0 = \\frac{\\mu(1-\\mu)}{\\sigma_{\\text{true}}^2} - 1"),
            "，则在观察 ",
            tex("N"),
            " 球后，观测方差中来自真实技术差异的比例——即经典测量理论中的",
            DOM.strong("信度（Reliability）"),
            "——恰好等于经验贝叶斯的收缩权重：",
        ),
        tex_block("R(N) = \\frac{\\text{Var}(p_i)}{\\text{Var}(\\hat{p}_i)} = \\frac{N}{N + M_0}, \\qquad N_{50} = M_0, \\quad N_{80} = 4 M_0."),
        DOM.p(
            "这个简洁的公式解释了一个事实：",
            DOM.strong("为什么野球场比 NBA 更容易通过小样本分出高下？"),
            "在 NBA，经过职业选拔后三分手的真实差距非常小（由真实赛季数据估计出的先验标准差仅约 $(_acc_fmt_pct(pr_nba_3p["sd"]))，对应有效先验样本量 ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_nba_3p["effective_n"]))"),
            "）。而在高校校队/训练馆或普通野球场，由于缺乏公开的业余投篮数据库，我们需要为这两类群体设定情景参考假设：假设校队三分标准差约 $(_acc_fmt_pct(pr_var_3p["sd"]))（",
            tex("M_0 \\approx $(_acc_fmt_int(pr_var_3p["effective_n"]))"),
            "），普通野球场三分水平可能从 15% 跨到 55%（设参考假设标准差约 $(_acc_fmt_pct(pr_am_3p["sd"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_am_3p["effective_n"]))"),
            "）。只要业余球友之间的真实水平跨度远大于职业球员（哪怕把假设标准差调整到 10%–15%），一小时训练投 100 颗三分在野球群体里的信度就已高达 $(_acc_fmt_pct(100 / (100 + pr_am_3p["effective_n"])))，而在 NBA 群体里还不到一半。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_sample_size_stabilization"]);
            number = "图 1",
            title = "二项抽样误差与不同投篮群体的信号稳定曲线",
            caption = "左图（A）展示不同真实命中率 " *
                tex("p") *
                " 下 95% Wilson 置信区间半宽随出手数 " *
                tex("N") *
                " 的衰减；右图（B）展示信号信度 " *
                tex("R(N) = N / (N + M_0)") *
                " 随观察样本量 " *
                tex("N") *
                " 的变化，真实差距越大的业余群体（参考假设）需要更少样本即可稳定区分强弱。",
        ),
        data_table(
            ["真实命中率 / 群体场景", "出手数 " * tex("N"), "95% 区间半宽", "说明"],
            [
                ["三分 35%（单场野球）", "20", _acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1), "单场抽样波动极大，很容易掩盖水平相近球员之间的真实差异"],
                ["三分 35%（一小时训练）", "100", _acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1), "足以大致分辨业余菜鸟与准星射手，但仍难区分 35% 与 42%"],
                ["三分 35%（高阶精度基准）", "400", _acc_fmt_pct(p35_n400["wilson_half_width"]; digits = 1), "接近传统媒体认为三分命中率稳定的大样本门槛"],
                ["罚球 75%（百球测试）", "100", _acc_fmt_pct(p75_n100["wilson_half_width"]; digits = 1), "因 " * tex("p") * " 远离 50% 且群体方差更大，稳定性显著高于三分"],
            ];
            caption = "表 1：二项抽样下的样本量与单人置信区间精度对照。",
        ),
    )

    # Section 2: Empirical Bayes Shrinkage
    lkp3_rows = [
        [
                _acc_scenario_3pt_zh(r["label"]),
                _acc_fmt_pct(r["obs_pct"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                _acc_fmt_pct(r["shrinkage_weight"]),
                "$(r["pred10_low"])–$(r["pred10_high"]) 球（均值 $(_acc_fmt_num(r["pred10_mean"]; digits = 1))）",
            ] for r in bs["lookup_3pt"]
    ]
    lkpf_rows = [
        [
                _acc_scenario_ft_zh(r["label"]),
                _acc_fmt_pct(r["obs_pct"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                _acc_fmt_pct(r["shrinkage_weight"]),
                "$(r["pred10_low"])–$(r["pred10_high"]) 球（均值 $(_acc_fmt_num(r["pred10_mean"]; digits = 1))）",
            ] for r in bs["lookup_ft"]
    ]
    sc_4_6 = bs["lookup_3pt"][1]
    sc_55_100 = bs["lookup_3pt"][4]

    sec2 = DOM.section(
        DOM.h2("2. 经验贝叶斯收缩：如何从有限观察反推真实准度与下一场表现？"),
        callout_box(
            "统计小课堂：什么是“先验”“后验”与“共轭 Beta-Binomial”框架？",
            [
                "在日常直觉里，贝叶斯推断其实就是“用背景经验修正眼前的小样本”，它包含三个核心角色：（1）先验分布（Prior）：在还没看某位球友出手前，根据他所在群体（比如普通野球场还是 NBA）对真实命中率 " *
                    tex("p") *
                    " 所作的初始概率判断；（2）似然（Likelihood）：假设真实命中率就是 " *
                    tex("p") *
                    "，出现眼前“" *
                    tex("N") *
                    " 投 " *
                    tex("K") *
                    " 中”这一战绩的概率，即二项分布概率 " *
                    tex("P(K \\mid N, p) = \\binom{N}{K} p^K (1-p)^{N-K}") *
                    "；（3）后验分布（Posterior）：根据贝叶斯定理 " *
                    tex("P(p \\mid K, N) \\propto P(K \\mid N, p)\\,P(p)") *
                    "，把“背景经验”与“刚刚看到的投篮数”融合后，更新得到的关于真实命中率 " *
                    tex("p") *
                    " 的最新概率分布。",
                "为什么这里会用到 " *
                    tex("\\text{Beta}(\\alpha_0, \\beta_0)") *
                    " 分布，并且称为“共轭（Conjugate）Beta-Binomial”框架？Beta 分布是定义在 " *
                    tex("[0, 1]") *
                    " 区间上的概率分布，其密度正比于 " *
                    tex("p^{\\alpha_0 - 1}(1-p)^{\\beta_0 - 1}") *
                    "——你可以把参数 " *
                    tex("\\alpha_0") *
                    " 和 " *
                    tex("\\beta_0") *
                    " 直观理解成“开场前已经存在的一批虚拟历史投篮”：" *
                    tex("\\alpha_0") *
                    " 次虚拟命中和 " *
                    tex("\\beta_0") *
                    " 次虚拟打铁，总等效样本量 " *
                    tex("M_0 = \\alpha_0 + \\beta_0") *
                    "。最美妙的数学性质在于：当 Beta 先验乘上二项似然 " *
                    tex("p^K (1-p)^{N-K}") *
                    " 时，幂次直接相加，后验分布自动保持为同一个 Beta 分布家族 " *
                    tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)") *
                    "！这种“先验与后验同属一族、更新只需做加法”的性质在统计学中就叫做共轭性。",
                "而所谓“经验贝叶斯（Empirical Bayes）”，是指先验参数 " *
                    tex("(\\alpha_0, \\beta_0)") *
                    " 并非拍脑袋瞎猜，而是直接从整个人群的投篮统计里反推拟合得到；在此基础上积分掉 " *
                    tex("p") *
                    " 的不确定性，还能直接给出未来出手的“后验预测分布”。",
            ];
            kind = :insight,
        ),
        DOM.p(
            "既然小样本包含大量随机噪音，直接把 ",
            tex("K / N"),
            " 当作球员的“真实命中率”，在统计期望上往往会系统性高估偏高样本、低估偏低样本。借助上面介绍的共轭 Beta-Binomial 贝叶斯框架，只要确定人群先验 ",
            tex("\\text{Beta}(\\alpha_0, \\beta_0)"),
            "（均值 ",
            tex("\\mu_0"),
            "，等效先验投篮数 ",
            tex("M_0 = \\alpha_0 + \\beta_0"),
            "），在观察到 ",
            tex("N"),
            " 投 ",
            tex("K"),
            " 中后，真实命中率的后验分布精确为 ",
            tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)"),
            "，其后验均值为“观测值”与“先验均值”的加权平均：",
        ),
        tex_block("\\mathbb{E}[p \\mid K, N] = w \\cdot \\frac{K}{N} + (1 - w) \\cdot \\mu_0, \\qquad w = \\frac{N}{N + M_0}."),
        DOM.p(
            "以普通野球/公开训练场三分人群的参考先验（均值 $(_acc_fmt_pct(pr_am_3p["mean"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_am_3p["effective_n"]))"),
            "）为例：如果一名球友在某场野球三分 6 中 4（表面高达 $(_acc_fmt_pct(sc_4_6["obs_pct"]))），由于数据权重 ",
            tex("w"),
            " 只有 $(_acc_fmt_pct(sc_4_6["shrinkage_weight"]))，他的后验真实命中率均值其实会回拉到 $(_acc_fmt_pct(sc_4_6["post_mean"]))（95% 可信区间 $(_acc_fmt_ci(sc_4_6["ci95_low"], sc_4_6["ci95_high"]))）；而如果他在一小时训练里实打实投出 100 中 55（$(_acc_fmt_pct(sc_55_100["obs_pct"]))），数据权重升至 $(_acc_fmt_pct(sc_55_100["shrinkage_weight"]))，后验均值落在 $(_acc_fmt_pct(sc_55_100["post_mean"]))（95% 区间 $(_acc_fmt_ci(sc_55_100["ci95_low"], sc_55_100["ci95_high"]))）。进一步利用 Beta-Binomial 后验预测分布，我们还能直接预测他“下一组 10 投”最可能投进几球。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_bayesian_shrinkage"]);
            number = "图 2",
            title = "常见野球与训练观测场景下的经验贝叶斯收缩对照",
            caption = "空心圆点为原始样本命中率，实心蓝点与横线分别表示在业余群体参考先验下（三分均值 35%、" *
                tex("M_0 = 15") *
                "；罚球均值 68%、" *
                tex("M_0 = 10") *
                "）的后验均值与 95% 可信区间。样本量越小，向先验均值的回拉幅度越大。",
        ),
        data_table(
            ["三分观测场景", "表面命中率", "后验均值", "95% 可信区间", "样本权重", "下 10 球预测区间（10%–90%）"],
            lkp3_rows;
            caption = "表 2：野球与训练场三分小样本反推真实命中率速查表（基于业余/训练群体先验）。",
        ),
        data_table(
            ["罚球观测场景", "表面命中率", "后验均值", "95% 可信区间", "样本权重", "下 10 球预测区间（10%–90%）"],
            lkpf_rows;
            caption = "表 3：罚球小样本反推真实命中率速查表（基于业余罚球群体先验）。",
        ),
    )

    # Section 3: Streak Inversion (FT 10-streak & 3PT 5-streak)
    ft_wait_tbl_rows = [
        [
                _acc_fmt_pct(r["true_p"]; digits = 0),
                "$(_acc_fmt_num(r["expected_shots"]; digits = 1)) 球",
                _acc_fmt_pct(r["prob_n30"]),
                _acc_fmt_pct(r["prob_n50"]),
                _acc_fmt_pct(r["prob_n100"]),
            ] for r in ft_wait
    ]
    tp_wait_tbl_rows = [
        [
                _acc_fmt_pct(r["true_p"]; digits = 0),
                "$(_acc_fmt_num(r["expected_shots"]; digits = 1)) 球",
                _acc_fmt_pct(r["prob_n30"]),
                _acc_fmt_pct(r["prob_n50"]),
                _acc_fmt_pct(r["prob_n100"]),
                _acc_fmt_pct(r["prob_n200"]),
            ] for r in tp_wait
    ]
    ft_post_tbl_rows = [
        [
                _acc_streak_lbl_zh(r["label"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_pct(r["post_median"]),
                _acc_fmt_ci(r["ci80_low"], r["ci80_high"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            ] for r in vcat(ft_posts, [stop_ft50])
    ]
    tp_post_tbl_rows = [
        [
                _acc_streak_lbl_zh(r["label"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_pct(r["post_median"]),
                _acc_fmt_ci(r["ci80_low"], r["ci80_high"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            ] for r in vcat(tp_posts, [stop_tp50])
    ]

    sec3 = DOM.section(
        DOM.h2("3. 连中反推的统计陷阱：“罚球十连中不难”与“三分五连中常见”的真相"),
        DOM.p(
            "回到文章开头最核心的两个问题：如果我自我感觉“完成罚球 10 连中不是一件困难的事”，或者在球友训练时“很容易看到他三分 5 连中”，那这究竟对应多少真实命中率？这里最关键的陷阱在于：",
            DOM.strong("“不难做到 / 轻松看见”并不是“只投 10 球就 10 中 10”，而是“在一轮总计 " * tex("N") * " 次出手的训练窗口内，至少出现一次长度为 " * tex("k") * " 的连中”"),
            "（即最长连中 ",
            tex("L_N \\ge k"),
            "）。在独立同分布的伯努利过程里，首次达成 ",
            tex("k"),
            " 连中所需的总出手数 ",
            tex("T_k"),
            " 的数学期望有着精确的解析解：",
        ),
        tex_block("\\mathbb{E}[T_k \\mid p] = \\frac{p^{-k} - 1}{1 - p}."),
        DOM.p(
            DOM.strong("注意区分“平均等待球数（数学期望）”与“50% 概率达成的球数（中位数）”："),
            "这里的“平均”指的是数学期望 ",
            tex("\\mathbb{E}[T_k \\mid p]"),
            "，并",
            DOM.strong("不是"),
            "“有 50% 概率达成所需的球数”。因为首次连中的等待时间是一个",
            DOM.strong("显著右偏的长尾分布"),
            "——多数尝试会在比期望更少的球数内完成，但少数“连续几轮都卡在第 8、9 球断掉”的极长等待序列把算术平均值拉高了。例如真实 75% 罚球手的期望等待球数是 $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) 球，但仅投 50 球时达成 10 连中的概率就已经过半（$(_acc_fmt_pct(ft_w75["prob_n50"]))）；同理，80% 罚球手期望需要 $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球，但投到 30 球时达成概率就已经接近一半（$(_acc_fmt_pct(ft_w80["prob_n30"]))）。",
        ),
        DOM.p(
            "代入具体命中率后，借助精确 ",
            tex("(k+1)"),
            "-状态马尔可夫转移链，可以清楚看到“连中难易度”与“真实水准”之间的定量关系：",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("罚球 10 连中（" * tex("k = 10") * "）："),
                "真实罚球只有 75% 的人，数学期望需投 $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) 球完成一次 10 连中（投 50 球有 $(_acc_fmt_pct(ft_w75["prob_n50"])) 概率达成，投 100 球高达 $(_acc_fmt_pct(ft_w75["prob_n100"]))）；真实 80% 的射手期望只需 $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球（50 球内概率 $(_acc_fmt_pct(ft_w80["prob_n50"]))，100 球内 $(_acc_fmt_pct(ft_w80["prob_n100"]))）。换言之，在一轮 50–100 球的罚球训练里“能轻松打出 10 连中”，真实水平很可能只在 75%–80%，远未达到 90%；通常只有当你常常能在二三十球内（",
                tex("\\mathbb{E}[T_{10}] \\approx $(_acc_fmt_num(ft_w90["expected_shots"]; digits = 1))"),
                " 球）完成 10 连中，才更倾向于指向 85%–90% 级别。",
            ),
            DOM.li(
                DOM.strong("三分 5 连中（" * tex("k = 5") * "）："),
                "哪怕训练空位三分真实只有 35%，只要投满一小时 200 球，出现至少一次 5 连中的概率也有 $(_acc_fmt_pct(tp_w35["prob_n200"]))（接近抛硬币）；真实 40% 的球友，投 100 球有 $(_acc_fmt_pct(tp_w40["prob_n100"])) 概率、投 200 球有 $(_acc_fmt_pct(tp_w40["prob_n200"])) 概率打出 5 连中；真实 50% 的训练准星期望需 $(_acc_fmt_num(tp_w50["expected_shots"]; digits = 1)) 球出现 5 连中（50 球内概率 $(_acc_fmt_pct(tp_w50["prob_n50"]))）。通常只有经常在热身二三十球内（",
                tex("\\mathbb{E}[T_5] \\approx $(_acc_fmt_num(tp_w60["expected_shots"]; digits = 1))"),
                " 球）就能打出的 5 连中，才更有力地支持 55%–60% 左右的空位投射水准。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_streak_forward"]);
            number = "图 3",
            title = "独立同分布假设下：在 " * tex("N") * " 次出手中打出目标连中的精确概率",
            caption = "由精确 " *
                tex("(k+1)") *
                "-状态马尔可夫转移链算得。左图（A）显示罚球 10 连中概率随总出手 " *
                tex("N") *
                " 的快速攀升；右图（B）显示三分 5 连中在一两百球的训练窗口中极其常见。",
        ),
        DOM.p(
            "把这一精确似然 ",
            tex("P(L_N \\ge k \\mid p)"),
            " 代入贝叶斯公式 ",
            tex("\\pi(p \\mid L_N \\ge k) \\propto P(L_N \\ge k \\mid p)\\,\\pi_0(p)"),
            "，就能严格反推出“看见连中后”的真实命中率分布——并且清晰量化",
            DOM.strong("隐形分母 " * tex("N") * " 效应"),
            "与",
            DOM.strong("停时偏差"),
            "：如果你只按“孤立 10 投全中”去算，后验均值会虚高到 $(_acc_fmt_pct(ft_p_iso["post_mean"]))；一旦承认自己其实是在 50 球或 100 球练习里达成的，后验均值立刻回落至 $(_acc_fmt_pct(ft_p_50["post_mean"])) 与 $(_acc_fmt_pct(ft_p_100["post_mean"]))。更微妙的是，如果是“打到第 50 球才刚刚首次完成 10 连中然后收工”（停时事件 ",
            tex("T_{10} = 50"),
            "），因为前 49 球都失败了，真实后验均值甚至进一步降到 $(_acc_fmt_pct(stop_ft50["post_mean"]))！三分 5 连中亦然：孤立 5 中 5 对应后验 $(_acc_fmt_pct(tp_p_iso["post_mean"]))，而在 100 球和 200 球窗口内看见 5 连中后，后验均值分别降至 $(_acc_fmt_pct(tp_p_100["post_mean"])) 与 $(_acc_fmt_pct(tp_p_200["post_mean"]))。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_streak_inversion"]);
            number = "图 4",
            title = "连中反推的贝叶斯逆问题：隐形分母 " * tex("N") * " 与停时偏差如何拉低后验估计",
            caption = "随着背景训练总出手窗口 " *
                tex("N") *
                " 增大，同样“观察到一次 10 连中（A）或 5 连中（B）”所支持的真实命中率显著左移；虚线展示“直到第 50 球才首次完成连中（" *
                tex("T_k = 50") *
                "）”的停时后验分布。",
        ),
        data_table(
            ["真实罚球命中率", "首次 10 连中期望出手 " * tex("\\mathbb{E}[T_{10}]"), "30 球内达成概率", "50 球内达成概率", "100 球内达成概率"],
            ft_wait_tbl_rows;
            caption = "表 4：罚球 10 连中正演概率与期望等待出手数（独立同分布基准）。",
        ),
        data_table(
            ["真实三分命中率", "首次 5 连中期望出手 " * tex("\\mathbb{E}[T_5]"), "30 球内达成概率", "50 球内达成概率", "100 球内达成概率", "200 球内达成概率"],
            tp_wait_tbl_rows;
            caption = "表 5：三分 5 连中正演概率与期望等待出手数（独立同分布基准）。",
        ),
        data_table(
            ["罚球 10 连中观察条件", "后验均值", "后验中位数", "80% 可信区间", "95% 可信区间"],
            ft_post_tbl_rows;
            caption = "表 6：不同隐藏分母 " * tex("N") * " 下“完成罚球 10 连中”对应的真实罚球命中率后验估计。",
        ),
        data_table(
            ["三分 5 连中观察条件", "后验均值", "后验中位数", "80% 可信区间", "95% 可信区间"],
            tp_post_tbl_rows;
            caption = "表 7：不同隐藏分母 " * tex("N") * " 下“看见三分 5 连中”对应的真实三分命中率后验估计。",
        ),
    )

    # Section 4: Link to Topic 3 — Overdispersion & Hot Hand Sensitivity
    sens3_rows = [
        [
                _acc_regime_zh(r["regime"], r["param_name"]),
                _acc_fmt_pct(r["forward_prob_at_ref"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                r["delta_post_mean_pp"] == 0.0 ? "基准" : _acc_fmt_pp(r["delta_post_mean_pp"]; digits = 2),
            ] for r in sens3
    ]
    sensf_rows = [
        [
                _acc_regime_zh(r["regime"], r["param_name"]),
                _acc_fmt_pct(r["forward_prob_at_ref"]),
                _acc_fmt_pct(r["post_mean"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                r["delta_post_mean_pp"] == 0.0 ? "基准" : _acc_fmt_pp(r["delta_post_mean_pp"]; digits = 2),
            ] for r in si["sensitivity_ft"]
    ]

    sec4 = DOM.section(
        DOM.h2("4. 与专题三联动：如果存在“状态波动”或微弱“热手”，反推会怎样偏移？"),
        DOM.p(
            "前面的概率推演都建立在每次投篮相互独立、命中率恒定的零假设之上。但在专题三中，我们已经在 NBA 逐球数据里发现：即使在没有防守干扰的罚球线上，球员在单场之间也存在着真实的潜在状态波动（对数几率标准差 ",
            tex("\\hat{\\sigma}_{\\text{FT}} \\approx 0.233"),
            "）。而在业余球友的日常训练中，不同天的疲劳程度、风向、起跳节奏带来的状态起伏往往更大（例如 ",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "）。此外，如果部分射手确实存在微弱的局部连续热手（即投进上一球后，下一球对数几率增加 ",
            tex("\\Delta_{\\text{hot}} > 0"),
            "，同时维持长期平均命中率不变），我们的连中反推会发生什么变化？",
        ),
        DOM.p(
            "直觉上很清楚，精确计算也证实了这一点：",
            DOM.strong("任何正的场间波动或局部热手，都会让连中变得“更容易出现”，从而进一步压低连中背后所需的真实平均命中率。"),
            "以 100 球内出现三分 5 连中为例：在长期平均命中率固定为 40% 时，独立同分布下的出现概率为 $(_acc_fmt_pct(sens3[1]["forward_prob_at_ref"]))；当存在业余场间状态波动（",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "）时，好日子拉高了连中产出，但 5 连中的后验均值会下修 $(_acc_fmt_pp(sens3_od35["delta_post_mean_pp"]; digits = 2)) 至 $(_acc_fmt_pct(sens3_od35["post_mean"]))；而若存在较强的马尔可夫局部热手（",
            tex("\\Delta_{\\text{hot}} = +0.30"),
            "，相当于“手热”时提升约 7 个百分点），40% 命中率在 100 球内打出 5 连中的概率会跳升到 $(_acc_fmt_pct(sens3_mk30["forward_prob_at_ref"]))，反推后验均值随之再下修 $(_acc_fmt_pp(sens3_mk30["delta_post_mean_pp"]; digits = 2))。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_streak_sensitivity"]);
            number = "图 5",
            title = "场间状态波动与局部热手对“连中反推”的敏感性检验",
            caption = "左图（A）展示 100 球内三分 5 连中、右图（B）展示 50 球内罚球 10 连中在不同状态波动（21 点 Gauss–Hermite 积分）与局部一阶马尔可夫热手下的后验均值与 95% 区间偏移。",
        ),
        data_table(
            ["模型设定（100 球内三分 5 连中）", "40% 射手达成概率", "后验均值", "95% 可信区间", "相对独立基准偏移"],
            sens3_rows;
            caption = "表 8：三分 5 连中反推对状态过度离散与微弱热手的敏感性对照。",
        ),
        data_table(
            ["模型设定（50 球内罚球 10 连中）", "80% 射手达成概率", "后验均值", "95% 可信区间", "相对独立基准偏移"],
            sensf_rows;
            caption = "表 9：罚球 10 连中反推对状态过度离散与微弱热手的敏感性对照。",
        ),
    )

    # Section 5: 2024-25 NBA Empirical Validation
    stab_rows = [
        [
                _acc_shot_zh(r["shot_type"]),
                _acc_fmt_int(r["n_players"]),
                _acc_fmt_pct(r["prior_mean"]),
                _acc_fmt_pct(r["true_sd"]),
                "$(_acc_fmt_int(r["n_50"])) 次",
                "$(_acc_fmt_int(r["n_80"])) 次",
            ] for r in nba_stab
    ]
    sv3_tbl_rows = [
        [
                r["accuracy_bin"],
                _acc_fmt_int(r["n_blocks"]),
                _acc_fmt_pct(r["mean_p_lbo"]),
                _acc_fmt_pct(r["observed_streak_rate"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                _acc_fmt_pct(r["theory_iid_rate"]),
            ] for r in sv3_rows
    ]
    svf_tbl_rows = [
        [
                r["accuracy_bin"],
                _acc_fmt_int(r["n_blocks"]),
                _acc_fmt_pct(r["mean_p_lbo"]),
                _acc_fmt_pct(r["observed_streak_rate"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
                "$(_acc_fmt_pct(r["theory_iid_rate"])) / $(_acc_fmt_pct(r["theory_od_rate"]))",
            ] for r in nba["streak_validation_ft"]
    ]
    e3_tbl_rows = [
        [
                "$(r["n_obs"]) 次三分",
                _acc_fmt_int(r["n_players"]),
                _acc_est_zh(r["estimator"]),
                _acc_fmt_pct(r["rmse_weighted"]; digits = 2),
                _acc_fmt_pct(r["talent_rmse"]; digits = 2),
                _acc_fmt_num(r["log_loss"]; digits = 4),
            ] for r in e3
    ]
    c3_tbl_rows = [
        [
                _acc_est_zh(r["estimator"]),
                _acc_fmt_int(r["n_pairs"]),
                _acc_fmt_pct(r["rmse_weighted"]; digits = 2),
                _acc_fmt_pct(r["talent_rmse"]; digits = 2),
                _acc_fmt_num(r["log_loss"]; digits = 4),
            ] for r in c3_rows
    ]

    sec5 = DOM.section(
        DOM.h2("5. NBA 实证检验：6 类投篮稳定阈值、真实连中频次与赛季初预测基准"),
        DOM.p(
            "把理论模型放回真实的职业赛场，我们利用 $(ds["season_label"]) 赛季 NBA 常规赛 $(_acc_fmt_int(ds["n_total_shots"])) 次逐球出手记录（剔除后场超远压哨抛投）以及 $(ds["season_min"])–$(ds["season_max"]) 年 $(_acc_fmt_int(ds["n_season_rows"])) 条球员赛季数据，从三个维度验证上述规律：",
        ),
        DOM.p(
            DOM.strong("第一，真实边际 Beta-Binomial 稳定阈值。"),
            "不同投篮类型的稳定速度差异显著：罚球因为球员间真实分化大（标准差 $(_acc_fmt_pct(stab_ft["true_sd"]))），仅需 $(_acc_fmt_int(stab_ft["n_50"])) 球即可达到 50% 信度；篮下终结与底角三分分别需要 $(_acc_fmt_int(_acc_find_by(nba_stab, "shot_type", "Restricted Area")["n_50"])) 次与 $(_acc_fmt_int(stab_c3["n_50"])) 次；而全联盟三分整体与弧顶三分因为射手间真实差距极窄（标准差分别仅 $(_acc_fmt_pct(stab_3p["true_sd"])) 与 $(_acc_fmt_pct(stab_atb["true_sd"]))），其 ",
            tex("N_{50}"),
            " 分别高达 $(_acc_fmt_int(stab_3p["n_50"])) 次与 $(_acc_fmt_int(stab_atb["n_50"])) 次，80% 信度阈值更是超过千次出手！",
        ),
        DOM.p(
            DOM.strong("第二，职业比赛的真实连中频次与“分组回归均值陷阱”。"),
            "我们将每位达标球员按时间顺序切成互不重叠的 100 次三分区块（以及 50 次罚球区块），并用“留出当前区块后的剩余赛季命中率”作为分组基准以消除机械相关性。在三分 36%–40% 的主力射手区间，真实比赛中每 100 球出现至少一次 5 连中的比例为 $(_acc_fmt_pct(sv3_36_40["observed_streak_rate"]))，与独立同分布理论预测 $(_acc_fmt_pct(sv3_36_40["theory_iid_rate"])) 非常接近。而在“留出命中率 ",
            tex("\\ge 40\\%"),
            "”的高分组中，实际观测 5 连中率为 $(_acc_fmt_pct(sv3_ge40["observed_streak_rate"]))（低于按照表面 42.5% 计算的 $(_acc_fmt_pct(sv3_ge40["theory_iid_rate"]))）——这恰好印证了第一节的收缩原理：在有限剩余样本下能靠原始命中率跨过 40% 门槛的球员，很大一部分真实三分实力其实在 37%–39% 左右，在留出测试区块中自然向均值回归。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_nba_stabilization_streaks"]);
            number = "图 6",
            title = "2024–25 NBA 实证：6 类投篮的稳定阈值与区块连中频率检验",
            caption = "左图（A）展示 2024–25 赛季 6 类出手的边际 Beta-Binomial 50%（" *
                tex("N_{50}") *
                "）与 80%（" *
                tex("N_{80}") *
                "）稳定出手数；右图（B）对比每 100 次三分出现 5 连中、每 50 次罚球出现 10 连中的实际观测频率（含 95% Wilson 区间）与理论曲线。",
        ),
        DOM.p(
            DOM.strong("第三，严格无数据泄漏的赛季初预测基准。"),
            "将每位球员赛季前 ",
            tex("N_{\\text{obs}} \\in \\{25, 50, 100, 150, 200\\}"),
            " 次三分作为观察窗口（严格仅使用该时间点之前的罚球与出手结构特征），去预测同一球员赛季剩余全部三分命中率，不同方法的预测差距十分明显：前 25 次三分时，直接外推原始命中率的加权 RMSE 高达 $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2))（扣除剩余赛季二项抽样噪音后的“真实能力 RMSE”为 $(_acc_fmt_pct(e3_25_mle["talent_rmse"]; digits = 2))），而经验贝叶斯收缩直接把误差压低到 $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2))（真实能力 RMSE 仅 $(_acc_fmt_pct(e3_25_eb["talent_rmse"]; digits = 2))）；即使看了 100 次三分，原始命中率误差仍有 $(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))，依然大幅落后于经验贝叶斯的 $(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2))。",
        ),
        isnothing(jokic_ex) ? DOM.p("") : DOM.p(
                "一个极具代表性的 $(ds["season_label"]) 赛季真实案例是尼古拉·约基奇（Nikola Jokić）：他在赛季前 100 次三分出手投出了高达 $(_acc_fmt_pct(jokic_ex["obs_pct"])) 的命中率，经验贝叶斯模型在当时将其收缩预测为 $(_acc_fmt_pct(jokic_ex["eb_pred"]))，而约基奇在赛季剩余 $(_acc_fmt_int(jokic_ex["n_rem"])) 次三分出手中的实际命中率最终回落至 $(_acc_fmt_pct(jokic_ex["rem_pct"]))。此外，在 2015–2025 跨赛季（第 ",
                tex("t"),
                " 年预测第 ",
                tex("t+1"),
                " 年）基准上，结合第 ",
                tex("t"),
                " 年罚球命中率与三分出手比重的“多信号联合收缩模型”进一步超越单一经验贝叶斯，将加权预测 RMSE 从原始年的 $(_acc_fmt_pct(c3_mle["rmse_weighted"]; digits = 2)) 降至 $(_acc_fmt_pct(c3_mul["rmse_weighted"]; digits = 2))（真实能力 RMSE 从 $(_acc_fmt_pct(c3_mle["talent_rmse"]; digits = 2)) 降至 $(_acc_fmt_pct(c3_mul["talent_rmse"]; digits = 2))）。",
            ),
        figure_block(
            joinpath(fig_dir, figs["fig7_nba_prediction_benchmark"]);
            number = "图 7",
            title = "2024–25 赛季初样本外预测基准与“均值回归”实景",
            caption = "左图（A）对比随着早春观察窗口扩大，原始命中率、经验贝叶斯与多信号联合模型在剩余赛季三分上的加权预测 RMSE；右图（B）展示前 100 次三分与剩余赛季命中率的实测散点，平缓的蓝色收缩线较好地刻画了向均值回归的斜率。",
        ),
        data_table(
            ["NBA 投篮类型", "达标球员数", "群体均值", "真实标准差", "50% 信度阈值", "80% 信度阈值"],
            stab_rows;
            caption = "表 10：2024–25 NBA 常规赛 6 类投篮的边际 Beta-Binomial 群体分布与稳定阈值。",
        ),
        data_table(
            ["三分留出命中率区间", "100 球区块数", "区块外均值", "实测 5 连中率", "95% Wilson 区间", "独立理论预测"],
            sv3_tbl_rows;
            caption = "表 11：2024–25 NBA 每 100 次三分出手出现 5 连中的实证频率检验。",
        ),
        data_table(
            ["罚球留出命中率区间", "50 球区块数", "区块外均值", "实测 10 连中率", "95% Wilson 区间", "理论（独立 / 波动 0.23）"],
            svf_tbl_rows;
            caption = "表 12：2024–25 NBA 每 50 次罚球出现 10 连中的实证频率检验。",
        ),
        data_table(
            ["观察窗口", "样本球员数", "预测方法", "加权 RMSE", "真实能力 RMSE", "对数损失"],
            e3_tbl_rows;
            caption = "表 13：2024–25 NBA 赛季初样本外预测剩余赛季三分命中率基准（严格无泄漏）。",
        ),
        data_table(
            ["跨赛季预测模型（2015–2025）", "连续赛季样本对", "加权 RMSE", "真实能力 RMSE", "对数损失"],
            c3_tbl_rows;
            caption = "表 14：现代 NBA 跨赛季（第 " * tex("t") * " 年预测第 " * tex("t+1") * " 年）三分命中率样本外预测对比。",
        ),
    )

    # Section 6: Context Translation & 1-Hour Scouting Protocol
    ctx_tbl_rows = [
        [
                _acc_shot_zh(r["context"]),
                _acc_fmt_int(r["attempts"]),
                _acc_fmt_pct(r["fg_pct"]),
                _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            ] for r in ctx["context_summary"]
    ]
    trans_tbl_rows = [
        [
                _acc_fmt_pct(r["practice_3pt_pct"]; digits = 0),
                _acc_fmt_pct(r["pickup_game_3pt_pct"]),
                _acc_fmt_pp(r["pickup_discount_pp"]),
                _acc_fmt_pct(r["competitive_game_3pt_pct"]),
                _acc_fmt_pp(r["competitive_discount_pp"]),
            ] for r in ctx["practice_translation"]
    ]
    proto_tbl_rows = [
        [
                _acc_fmt_pct(r["true_p"]; digits = 0),
                _acc_proto_zh(r["protocol"]),
                _acc_fmt_pct(r["rmse"]; digits = 2),
                _acc_fmt_pct(r["mean_post_sd"]; digits = 2),
                _acc_fmt_pct(r["relative_efficiency"]),
            ] for r in pr_rows
    ]

    sec6 = DOM.section(
        DOM.h2("6. 比赛 vs. 训练的“情境折损”，以及一小时如何最高效测出球友准度？"),
        DOM.p(
            "最后一个现实问题是：如何用一场正式比赛或野球的表现，去反推他平时无对抗训练有多准（或者反过来由训练外推比赛）？我们首先在 2024–25 NBA 数据上严格基于“出手前可见情境”（绝不使用仅在命中时记录的助攻标签）拆解了不同出手难度的落差：仅从普通接球跳投三分切换到持球急停/后撤步三分，全联盟三分命中率就会直接下降 $(_acc_fmt_num(ctx["jump_vs_pullup_3pt_diff_pp"]; digits = 2)) 个百分点；底角三分比弧顶与侧翼三分高出 $(_acc_fmt_num(ctx["corner_vs_atb_3pt_diff_pp"]; digits = 2)) 个百分点；而在无防守干扰下，球员的罚球命中率与三分命中率在跨球员维度呈显著正相关（在 $(_acc_fmt_int(ctx["n_corr_players"])) 名高出手球员中 ",
            tex("r = $(_acc_fmt_num(ctx["ft_to_3pt_r"]; digits = 2))"),
            "，这就是为什么罚球是跨赛季预测三分的重要辅助信号）。",
        ),
        DOM.p(
            "在缺乏直接配对追踪数据的情况下，我们基于“对数几率尺度（logit）上的对抗与体能折损”建立了一套透明的情境转换校准表：相对于空场无对抗定投，普通野球对抗大约带来 ",
            tex("-0.40"),
            " 的对数几率折损（对应高命中率端约 8–10 个百分点的下滑），而高强度比赛（或职业级别防守轮转与体能消耗）则对应约 ",
            tex("-0.78"),
            " 的对数几率折损。照此换算，一名在正规/NBA 比赛里投出约 36%–41% 三分的射手，平时空位定投训练的基准往往在 55%–60%；而如果一名球友在普通野球赛里能稳健投出 35% 的三分，他在训练馆空位接投大致在 45% 左右。",
        ),
        DOM.p(
            "至于“如果你只有一小时（大约可以观察 100 次三分或罚球出手），到底该怎么测一个球友有多准？”——我们通过 2,000 次蒙特卡洛模拟对比了三种观察协议的",
            DOM.strong("相对信息效率"),
            "。在统计估算里，后验方差越小、估得越准；由于方差大致与有效样本量成反比，因此可以把某项观察协议相对于“完整计数”的效率定义为后验方差之比：",
        ),
        tex_block("\\text{相对信息效率} = \\frac{\\text{Var}_{\\text{完整计数}}}{\\text{Var}_{\\text{对比方案}}} \\approx \\frac{N_{\\text{等效}}}{N}."),
        DOM.p(
            "换言之，如果一种观察方式的相对信息效率只有 22%，意味着它的后验方差比完整记录高出约 4.5 倍——看满 100 球实际只榨取出了约 22 球的有效统计信息，其余将近 78% 的投篮信息都在记录过程中白白丢掉了：",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("方案 A（完整记录命中数与总出手数 " * tex("k / N") * "）："),
                "在 30%–60% 真实水平下，估计 RMSE 始终稳定在 4.0%–5.5%，是信息效率 100% 的黄金基准。",
            ),
            DOM.li(
                DOM.strong("方案 B（仅记录第几球首次完成 5 连中 " * tex("T_5") * "）："),
                "当真实三分在 40%–60% 时，RMSE 上升至 $(_acc_fmt_pct(pr_40_wait["rmse"]; digits = 2))–14.4%，相对信息效率仅剩约 21%–24%——因为一旦未达成或者早早达成，大量后续出手的命中率细节都被丢弃了。",
            ),
            DOM.li(
                DOM.strong("方案 C（只记“出现过至少一次 5 连中” " * tex("L_N \\ge 5") * "）："),
                "对于高命中率射手，其信息量会进一步衰减（因为 50% 与 60% 射手在 100 球内绝大多数都会打出 5 连中，因而很难据此区分彼此）。",
            ),
        ),
        callout_box(
            "实战评估建议：给热爱量化投篮的球友的三条极简法则",
            [
                "1. 别再拿“有没有连中 5 个 / 10 个”当唯一标尺，哪怕随手用手机计数器记下“总投篮数与总命中数”，相对信息效率也能提升 4 倍以上（有效样本信息量从约 22% 提升至 100%，相应显著降低估计误差）。",
                "2. 评估连中时应先确认“分母 " * tex("N") * " 是多少”：如果一个人投 100 球罚球完成了 10 连中，他的真实命中率中心值大约在 77% 而非 90%；如果一小时投 200 个三分才勉强看见一次 5 连中，他真实训练三分可能只有 43% 上下（而在野球对抗中大约对应 34%）。",
                "3. 本仓库已在独立统计模块中封装了完整的 Beta-Binomial 共轭推断、精确马尔可夫连中逆问题求解以及情境转换校准工具，所有本文表与图均由可复现分析脚本自动生成。",
            ];
            kind = :insight,
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_context_scouting"]);
            number = "图 8",
            title = "训练场到比赛场的情境折损转换与一小时测试方案效率对比",
            caption = "左图（A）展示无对抗训练三分在不同对抗折损模型下向野球赛与高强度比赛的映射关系，并标出 2024–25 NBA 底角跳投三分与急停三分的实证基准；右图（B）展示 100 球测试中三种记录方式在不同真实命中率下的估计 RMSE。",
        ),
        data_table(
            ["2024–25 NBA 投篮情境", "出手样本量", "真实命中率", "95% Wilson 区间"],
            ctx_tbl_rows;
            caption = "表 15：2024–25 NBA 常规赛按出手前情境划分的命中率梯度（严格排除仅命中记录字段）。",
        ),
        data_table(
            ["无对抗训练三分", "预期野球对抗三分", "野球折损", "预期高强度/职业比赛三分", "高强度折损"],
            trans_tbl_rows;
            caption = "表 16：训练场空位三分向野球与高强度比赛的校准折损速查表（对数几率模型）。",
        ),
        data_table(
            ["真实三分命中率", "观察记录方案（" * tex("N = 100") * " 球）", "估计 RMSE", "平均后验标准差", "相对信息效率"],
            proto_tbl_rows;
            caption = "表 17：一小时 100 球测试中三种观察方案的统计效率对比（基于 2,000 次蒙特卡洛模拟）。",
        ),
    )

    return [hero, kpis, verdict, sec1, sec2, sec3, sec4, sec5, sec6]
end
