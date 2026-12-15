# Chinese (中文) canonical prose, summary table, and captions for Topic 4: 命中率推断、连中反推与预测研究

function _acc_shot_zh(name::AbstractString)
    name == "Free Throw" && return "罚球"
    name == "3-Pointers (All)" && return "三分球（全部）"
    name == "Corner 3" && return "底角三分"
    name == "Above-the-Break 3" && return "弧顶与侧翼三分"
    name == "Mid-Range" && return "中距离跳投"
    name == "Restricted Area" && return "合理冲撞区（篮下）"
    return name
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
    pr_mod_3p = _acc_find_by(priors, "name", "Moderate-Spread 3PT")
    pr_wide_3p = _acc_find_by(priors, "name", "Wide-Spread 3PT")
    pr_wide_ft = _acc_find_by(priors, "name", "Wide-Spread FT")

    ft_wait = si["ft_waiting_table"]
    ft_w75 = _acc_find_by(ft_wait, "true_p", 0.75)
    ft_w80 = _acc_find_by(ft_wait, "true_p", 0.8)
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
    stab_ra = _acc_find_by(nba_stab, "shot_type", "Restricted Area")

    e3 = nba["early_3pt_metrics"]
    e3_25_mle = _acc_find_by2(e3, "n_obs", 25, "estimator", "Raw MLE")
    e3_25_eb = _acc_find_by2(e3, "n_obs", 25, "estimator", "Empirical Bayes")
    e3_100_mle = _acc_find_by2(e3, "n_obs", 100, "estimator", "Raw MLE")
    e3_100_eb = _acc_find_by2(e3, "n_obs", 100, "estimator", "Empirical Bayes")

    eft = nba["early_ft_metrics"]
    eft_20_mle = _acc_find_by2(eft, "n_obs", 20, "estimator", "Raw MLE")
    eft_20_eb = _acc_find_by2(eft, "n_obs", 20, "estimator", "Empirical Bayes")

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
    pr_40_wait = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Waiting Time (T_k <= N)")
    pr_60_wait = _acc_find_by2(pr_rows, "true_p", 0.6, "protocol", "Waiting Time (T_k <= N)")
    pr_40_bin = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Binary Streak (L_N >= k)")

    hero = DOM.section(
        DOM.span("专题四 · 命中率推断、连中反推与预测"; class = "topic-badge"),
        DOM.h1("“罚球十连中不难”与“三分五连中常见”：如何从小样本反推真实命中率？"; class = "article-title"),
        DOM.p(
            "三分 6 投 4 中、200 次出手内出现过一次三分 5 连中，或者在 50–100 次罚球里完成一次 10 连中——这些有限投篮统计究竟能说明多少关于真实命中率的信息？" *
                "本文从二项抽样误差、Beta-Binomial 经验贝叶斯收缩与精确马尔可夫链连中逆问题出发，并结合 $(ds["season_label"]) 赛季 NBA 全部 $(_acc_fmt_int(ds["n_total_shots"])) 次逐球出手与 $(ds["season_min"])–$(ds["season_max"]) 跨赛季样本，系统回答“看多少球才算准”以及“如何从有限观察反推真实命中率”。";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("实证样本：$(ds["season_label"]) 逐球（$(_acc_fmt_int(ds["n_3pt"])) 次三分 / $(_acc_fmt_int(ds["n_ft"])) 次罚球）"),
            DOM.span("方法：Beta-Binomial 经验贝叶斯 · 精确马尔可夫连中链 · 21 点 Gauss–Hermite 波动敏感性"),
            DOM.span("核心问题：样本稳定阈值 · 连中隐形分母 · 样本外预测精度与统计信息效率");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "罚球 10 连中的隐形阈值",
                value = "$(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球",
                note = "80% 罚球命中率平均仅需 $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球即可打出 10 连中；75% 命中率在 50 球内达成概率也达 $(_acc_fmt_pct(ft_w75["prob_n50"]))",
            ),
            (
                label = "200 球内三分 5 连中的门槛",
                value = _acc_fmt_pct(tp_w35["prob_n200"]),
                note = "即便真实三分只有 35%，在 200 次出手中仍有近半概率出现 5 连中；通常只有频繁在 30 球内打出 5 连中，才更指向 55%–60% 左右的准度",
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
            "在根据有限投篮数判断真实命中率时，最常见的两个误区分别是：一是把 10–30 次出手的偶然高低当成稳定能力；二是只记住“打出了罚球 10 连中或三分 5 连中”，却忽略了背后总共投了多少球（隐形分母 " *
                tex("N") *
                "）。精确马尔可夫链计算表明，真实罚球 80% 时，50 球内完成 10 连中的概率为 $(_acc_fmt_pct(ft_w80["prob_n50"]))，100 球内高达 $(_acc_fmt_pct(ft_w80["prob_n100"]))；真实三分 40% 时，200 球内出现 5 连中的概率高达 $(_acc_fmt_pct(tp_w40["prob_n200"]))。",
            "真正决定小样本能否分出高下的，是“群体内部真实差距有多大”与“二项随机噪音有多大”的信噪比。在 NBA 里，射手之间的真实三分水平差距很窄（2024–25 赛季实测标准差仅约 $(_acc_fmt_pct(stab_3p["true_sd"]))），因此需要累计 $(_acc_fmt_int(stab_3p["n_50"])) 次出手才能达到 50% 信度门槛；相反，在一个真实水平跨度更宽的群体中（例如标准差设定为 $(_acc_fmt_pct(pr_wide_3p["sd"]))），大约只需 $(_acc_fmt_int(pr_wide_3p["effective_n"])) 次三分出手就能达到同样的 50% 信度门槛。",
            "如果只观察 100 次出手来估计真实命中率：完整记录命中数与总出手数（" *
                tex("k / N") *
                "）远比只记录连中事件有效。蒙特卡洛模拟显示，在真实三分 40% 的基准下，只观察“是否出现 5 连中”的估计均方根误差（RMSE）高达 $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2))，相对信息效率仅相当于完整计数的 $(_acc_fmt_pct(pr_40_bin["relative_efficiency"]))——看满 100 球只记是否连中，提取到的有效信息量仅相当于完整记录约 22 球。",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. 抽样误差与信号稳定阈值：看多少球才算准？"),
        DOM.p(
            "假设真实固定命中率为 ",
            tex("p"),
            "，在独立同分布的条件下观察 ",
            tex("N"),
            " 次出手，命中数服从二项分布 ",
            tex("K \\sim \\text{Binomial}(N, p)"),
            "。单次样本比例 ",
            tex("\\hat{p} = K/N"),
            " 的标准误为 ",
            tex("\\sqrt{p(1-p)/N}"),
            "。在常见的样本量下，这一 ",
            tex("1/\\sqrt{N}"),
            " 规律意味着相当可观的随机误差：当真实三分命中率 ",
            tex("p = 35\\%"),
            " 时，仅观察 ",
            tex("N = 20"),
            " 次出手的 95% Wilson 置信区间半宽高达 ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1))；即便看足 ",
            tex("N = 100"),
            " 球，95% 半宽仍有 ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1))（相比之下，命中率远离 50% 的 ",
            tex("p = 75\\%"),
            " 罚球在 ",
            tex("N = 100"),
            " 球时半宽为 ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p75_n100["wilson_half_width"]; digits = 1))）；要将三分单人置信半宽压缩到 ",
            tex("\\pm 5\\%"),
            " 以内，至少需要约 $(_acc_fmt_int(p35_n400["n_shots"])) 次出手。",
        ),
        DOM.p(
            "但“要投多少球才能分出谁比谁准”，还取决于",
            DOM.strong("参考群体内部真实差距有多大"),
            "。将群体内真实命中率 ",
            tex("p_i"),
            " 建模为先验分布 ",
            tex("p_i \\sim \\text{Beta}(\\alpha_0, \\beta_0)"),
            "，令有效先验样本量为 ",
            tex("M_0 = \\alpha_0 + \\beta_0 = \\frac{\\mu(1-\\mu)}{\\sigma_{\\text{true}}^2} - 1"),
            "，则在观察 ",
            tex("N"),
            " 球后，观测方差中来自真实命中率差异的比例——即经典测量理论中的",
            DOM.strong("信度（Reliability）"),
            "——恰好等于经验贝叶斯的收缩权重：",
        ),
        tex_block("R(N) = \\frac{\\text{Var}(p_i)}{\\text{Var}(\\hat{p}_i)} = \\frac{N}{N + M_0}, \\qquad N_{50} = M_0, \\quad N_{80} = 4 M_0."),
        DOM.p(
            "这直接决定了不同离散度群体的稳定速度差异：在 NBA 这样高度筛选的职业群体中，三分真实差距很窄（先验标准差设定为 $(_acc_fmt_pct(pr_nba_3p["sd"]))，对应 ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_nba_3p["effective_n"]))"),
            "）；而在中等离散群体（参考标准差 $(_acc_fmt_pct(pr_mod_3p["sd"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_mod_3p["effective_n"]))"),
            "）或高离散度群体（参考标准差 $(_acc_fmt_pct(pr_wide_3p["sd"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_3p["effective_n"]))"),
            "）中，由于个体间真实水平跨度更大，观察 100 次三分在高离散群体中即可达到 $(_acc_fmt_pct(100 / (100 + pr_wide_3p["effective_n"]))) 的信度，而在窄离散的 NBA 群体中信度仍不到一半。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_sample_size_stabilization"]);
            number = "图 1",
            title = "二项抽样精度衰减与不同群体离散度下的信号稳定曲线",
            caption = "左图（A）展示不同真实命中率 " *
                tex("p") *
                " 下 95% Wilson 置信区间半宽随出手数 " *
                tex("N") *
                " 的衰减，并直接标出 " *
                tex("p = 35\\%") *
                " 在 " *
                tex("N = 20, 100, 400") *
                " 处的半宽；右图（B）展示信号信度 " *
                tex("R(N) = N / (N + M_0)") *
                " 随样本量 " *
                tex("N") *
                " 的变化，真实标准差越大，达成 50% 与 80% 信度所需的样本越少。",
        ),
    )

    sc_4_6 = bs["lookup_3pt"][1]
    sc_55_100 = bs["lookup_3pt"][4]

    sec2 = DOM.section(
        DOM.h2("2. 经验贝叶斯收缩：如何从有限计数反推真实命中率？"),
        callout_box(
            "统计原理：先验、后验与共轭 Beta-Binomial 框架",
            [
                "贝叶斯推断通过三部分将群体基准与有限样本结合：（1）先验分布（Prior）：在观察具体出手前，对所属群体真实命中率 " *
                    tex("p") *
                    " 分布的事前描述；（2）似然（Likelihood）：在真实命中率为 " *
                    tex("p") *
                    " 时出现“" *
                    tex("N") *
                    " 投 " *
                    tex("K") *
                    " 中”的二项概率 " *
                    tex("P(K \\mid N, p) = \\binom{N}{K} p^K (1-p)^{N-K}") *
                    "；（3）后验分布（Posterior）：依据贝叶斯定理 " *
                    tex("P(p \\mid K, N) \\propto P(K \\mid N, p)\\,P(p)") *
                    " 融合先验与观测数据后得到的更新分布。",
                "采用 " *
                    tex("\\text{Beta}(\\alpha_0, \\beta_0)") *
                    " 先验具有数学上的共轭便利性：其密度正比于 " *
                    tex("p^{\\alpha_0 - 1}(1-p)^{\\beta_0 - 1}") *
                    "，参数 " *
                    tex("\\alpha_0") *
                    " 与 " *
                    tex("\\beta_0") *
                    " 等价于 " *
                    tex("\\alpha_0") *
                    " 次先验命中与 " *
                    tex("\\beta_0") *
                    " 次先验失手（总等效先验样本量 " *
                    tex("M_0 = \\alpha_0 + \\beta_0") *
                    "）。当它与二项似然 " *
                    tex("p^K (1-p)^{N-K}") *
                    " 相乘时，后验仍属于同一分布族 " *
                    tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)") *
                    "。所谓“经验贝叶斯（Empirical Bayes）”，即利用群体总体统计直接估计先验参数 " *
                    tex("(\\alpha_0, \\beta_0)") *
                    "。",
            ];
            kind = :insight,
        ),
        DOM.p(
            "直接将原始比例 ",
            tex("K / N"),
            " 当作真实命中率，在统计期望上往往会系统性高估偏高样本、低估偏低样本。在共轭 Beta-Binomial 框架下，给定先验 ",
            tex("\\text{Beta}(\\alpha_0, \\beta_0)"),
            "（均值 ",
            tex("\\mu_0"),
            "，等效先验样本量 ",
            tex("M_0 = \\alpha_0 + \\beta_0"),
            "），观察到 ",
            tex("N"),
            " 投 ",
            tex("K"),
            " 中后的后验均值为“原始观测”与“先验均值”的加权平均：",
        ),
        tex_block("\\mathbb{E}[p \\mid K, N] = w \\cdot \\frac{K}{N} + (1 - w) \\cdot \\mu_0, \\qquad w = \\frac{N}{N + M_0}."),
        DOM.p(
            "以高离散三分参考先验（均值 $(_acc_fmt_pct(pr_wide_3p["mean"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_3p["effective_n"]))"),
            "）为例：当观测值为 6 投 4 中（表面高达 $(_acc_fmt_pct(sc_4_6["obs_pct"]))）时，样本权重 ",
            tex("w"),
            " 仅为 $(_acc_fmt_pct(sc_4_6["shrinkage_weight"]))，后验均值会明显回拉至 $(_acc_fmt_pct(sc_4_6["post_mean"]))（95% 可信区间 $(_acc_fmt_ci(sc_4_6["ci95_low"], sc_4_6["ci95_high"]))）；而当样本扩大到 100 投 55 中（$(_acc_fmt_pct(sc_55_100["obs_pct"]))）时，样本权重升至 $(_acc_fmt_pct(sc_55_100["shrinkage_weight"]))，后验均值落在 $(_acc_fmt_pct(sc_55_100["post_mean"]))（95% 区间 $(_acc_fmt_ci(sc_55_100["ci95_low"], sc_55_100["ci95_high"]))）。高离散罚球先验（均值 $(_acc_fmt_pct(pr_wide_ft["mean"]))，",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_ft["effective_n"]))"),
            "）也遵循完全相同的收缩逻辑。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_bayesian_shrinkage"]);
            number = "图 2",
            title = "不同投篮计数组合下的经验贝叶斯收缩对照",
            caption = "空心圆点为原始命中率 " *
                tex("K / N") *
                "，实心蓝点、粗线与细线分别表示在高离散群体先验下（三分均值 35%、" *
                tex("M_0 = 15") *
                "；罚球均值 68%、" *
                tex("M_0 = 10") *
                "）的后验均值、80% 与 95% 可信区间，右侧括号标出数据权重 " *
                tex("w") *
                "。",
        ),
    )

    sec3 = DOM.section(
        DOM.h2("3. 连中反推的统计陷阱：“罚球十连中不难”与“三分五连中常见”的真相"),
        DOM.p(
            "回到最初的核心问题：为什么“罚球 10 连中”或“三分 5 连中”在直观上并不罕见？关键陷阱在于：",
            DOM.strong("“经常打出一次连中”并不是“只投 " * tex("k") * " 球就 " * tex("k") * " 投全中”，而是“在一组总计 " * tex("N") * " 次出手的序列中，至少出现一次长度为 " * tex("k") * " 的连续命中”"),
            "（即最长连中 ",
            tex("L_N \\ge k"),
            "）。在独立同分布的伯努利序列中，首次达成 ",
            tex("k"),
            " 连中所需的出手数 ",
            tex("T_k"),
            " 的数学期望有着精确的解析解：",
        ),
        tex_block("\\mathbb{E}[T_k \\mid p] = \\frac{p^{-k} - 1}{1 - p}."),
        DOM.p(
            DOM.strong("注意区分“平均等待球数（数学期望）”与“50% 概率达成的球数（中位数）”："),
            "首次连中的等待时间是一个",
            DOM.strong("显著右偏的长尾分布"),
            "——多数尝试会在少于期望值的球数内完成，但少数连续卡在最后 1–2 球中断的极长序列拉高了算术平均。例如真实 75% 罚球命中率的期望等待球数为 $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) 球，但仅投 50 球时达成 10 连中的概率就已达 $(_acc_fmt_pct(ft_w75["prob_n50"]))；真实 80% 罚球命中率期望需 $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) 球，投 30 球时达成概率已有 $(_acc_fmt_pct(ft_w80["prob_n30"]))。",
        ),
        DOM.p(
            "利用精确 ",
            tex("(k+1)"),
            "-状态马尔可夫转移链，可以直接读出正演概率与等待球数随真实命中率的变化（见图 3）：",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("罚球 10 连中（" * tex("k = 10") * "）："),
                "真实罚球只有 75% 时，数学期望需 $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) 球完成一次 10 连中（50 球内概率 $(_acc_fmt_pct(ft_w75["prob_n50"]))，100 球内高达 $(_acc_fmt_pct(ft_w75["prob_n100"]))）；真实 80% 时，50 球内达成概率为 $(_acc_fmt_pct(ft_w80["prob_n50"]))，100 球内为 $(_acc_fmt_pct(ft_w80["prob_n100"]))。只有当平均能在二三十球内（",
                tex("\\mathbb{E}[T_{10}] \\approx $(_acc_fmt_num(ft_w90["expected_shots"]; digits = 1))"),
                " 球）频繁完成 10 连中，才更指向 85%–90% 的真实水准。",
            ),
            DOM.li(
                DOM.strong("三分 5 连中（" * tex("k = 5") * "）："),
                "即便真实三分命中率只有 35%，在 200 次出手中出现至少一次 5 连中的概率也有 $(_acc_fmt_pct(tp_w35["prob_n200"]))（期望等待 $(_acc_fmt_num(tp_w35["expected_shots"]; digits = 1)) 球）；真实 40% 时，100 球内概率为 $(_acc_fmt_pct(tp_w40["prob_n100"]))、200 球内为 $(_acc_fmt_pct(tp_w40["prob_n200"]))；真实 50% 时，期望仅需 $(_acc_fmt_num(tp_w50["expected_shots"]; digits = 1)) 球（50 球内概率 $(_acc_fmt_pct(tp_w50["prob_n50"]))）。只有经常在约 30 球内（",
                tex("\\mathbb{E}[T_5] \\approx $(_acc_fmt_num(tp_w60["expected_shots"]; digits = 1))"),
                " 球）完成 5 连中，才更有力地支持 55%–60% 的命中率。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_streak_forward"]);
            number = "图 3",
            title = "独立同分布假设下的连中正演概率与期望等待出手数",
            caption = "由精确 " *
                tex("(k+1)") *
                "-状态马尔可夫转移链算得。上排（A–B）展示在总出手数 " *
                tex("N") *
                " 内至少出现一次目标连中的概率 " *
                tex("P(L_N \\ge k \\mid p)") *
                "；下排（C–D）以对数坐标展示首次完成连中的数学期望出手数 " *
                tex("\\mathbb{E}[T_k \\mid p]") *
                "。",
        ),
        DOM.p(
            "将精确似然 ",
            tex("P(L_N \\ge k \\mid p)"),
            " 代入贝叶斯公式 ",
            tex("\\pi(p \\mid L_N \\ge k) \\propto P(L_N \\ge k \\mid p)\\,\\pi_0(p)"),
            "，即可完成连中逆问题的严格反推，并清晰展示",
            DOM.strong("隐形分母 " * tex("N") * " 效应"),
            "与",
            DOM.strong("停时偏差"),
            "（见图 4）：若按孤立 10 投全中计算，罚球后验均值会高达 $(_acc_fmt_pct(ft_p_iso["post_mean"]))；一旦明确它发生在 50 球或 100 球窗口内，后验均值立即回落至 $(_acc_fmt_pct(ft_p_50["post_mean"])) 与 $(_acc_fmt_pct(ft_p_100["post_mean"]))。若是“一直投到第 50 球才首次完成 10 连中”的停时事件（",
            tex("T_{10} = 50"),
            "），后验均值进一步降至 $(_acc_fmt_pct(stop_ft50["post_mean"]))。三分 5 连中同样如此：孤立 5 中 5 对应后验 $(_acc_fmt_pct(tp_p_iso["post_mean"]))，而在 100 球和 200 球窗口内出现 5 连中后，后验均值分别回落至 $(_acc_fmt_pct(tp_p_100["post_mean"])) 与 $(_acc_fmt_pct(tp_p_200["post_mean"]))（停时事件 ",
            tex("T_5 = 50"),
            " 对应 $(_acc_fmt_pct(stop_tp50["post_mean"]))）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_streak_inversion"]);
            number = "图 4",
            title = "连中反推的贝叶斯逆问题：隐形分母 " * tex("N") * " 与停时偏差对后验分布的影响",
            caption = "上排（A–B）展示不同总窗口 " *
                tex("N") *
                " 及停时事件（" *
                tex("T_k = 50") *
                "，虚线）下的完整后验密度曲线；下排（C–D）汇总各观察条件对应的后验均值、80% 粗条与 95% 细线可信区间。",
        ),
    )

    sec4 = DOM.section(
        DOM.h2("4. 与专题三联动：如果存在“状态波动”或微弱“热手”，反推会怎样偏移？"),
        DOM.p(
            "前面的概率推演都建立在每次投篮相互独立、命中率恒定的基准假设之上。但在专题三中，我们已经从 NBA 逐球数据观察到：即便在无防守干扰的罚球线上，球员单场之间也存在着真实的潜在状态波动（对数几率标准差 ",
            tex("\\hat{\\sigma}_{\\text{FT}} \\approx 0.233"),
            "）；当状态起伏更大（例如 ",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "）或存在微弱的一阶马尔可夫局部热手（投进上一球后下一球对数几率增加 ",
            tex("\\Delta_{\\text{hot}} > 0"),
            "，同时保持长期平均命中率不变）时，连中反推会如何变化？",
        ),
        DOM.p(
            "计算表明，",
            DOM.strong("正的场间波动或局部热手，都会使连中更容易发生，从而进一步压低连中背后所需的长期平均命中率。"),
            "如图 5 所示，在 100 球内三分 5 连中的设定下，当长期平均命中率固定为 40% 时，独立同分布基准的出现概率为 $(_acc_fmt_pct(sens3[1]["forward_prob_at_ref"]))；在状态过度离散（",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "）下，后验均值下修 $(_acc_fmt_pp(sens3_od35["delta_post_mean_pp"]; digits = 2)) 至 $(_acc_fmt_pct(sens3_od35["post_mean"]))；而在马尔可夫局部热手（",
            tex("\\Delta_{\\text{hot}} = +0.30"),
            "）下，40% 射手打出 5 连中的概率跃升至 $(_acc_fmt_pct(sens3_mk30["forward_prob_at_ref"]))，反推后验均值随之再下修 $(_acc_fmt_pp(sens3_mk30["delta_post_mean_pp"]; digits = 2))。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_streak_sensitivity"]);
            number = "图 5",
            title = "状态波动与局部热手对“连中正演概率”与“贝叶斯反推”的敏感性检验",
            caption = "上排（A–B）展示参考真实命中率（三分 40%、罚球 80%）在不同方差与热手设定下的正演连中达成概率；下排（C–D）对比 21 点 Gauss–Hermite 状态波动积分与一阶马尔可夫热手模型下的后验均值与 95% 可信区间偏移。",
        ),
    )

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

    sec5 = DOM.section(
        DOM.h2("5. NBA 实证检验：6 类投篮稳定阈值、真实连中频次与样本外预测基准"),
        DOM.p(
            "把统计模型放回真实数据中进行检验：基于 $(ds["season_label"]) 赛季 NBA 常规赛 $(_acc_fmt_int(ds["n_total_shots"])) 次逐球出手记录（剔除后场超远压哨抛投）以及 $(ds["season_min"])–$(ds["season_max"]) 年 $(_acc_fmt_int(ds["n_season_rows"])) 条球员赛季数据，我们从三个维度验证上述规律：",
        ),
        DOM.p(
            DOM.strong("第一，真实边际 Beta-Binomial 稳定阈值。"),
            "如表 1 与图 6A 所示，不同投篮类型的稳定速度差异极大：罚球因球员间真实分化宽（标准差 $(_acc_fmt_pct(stab_ft["true_sd"]))），仅需 $(_acc_fmt_int(stab_ft["n_50"])) 球即可达到 50% 信度；篮下终结与底角三分分别需要 $(_acc_fmt_int(stab_ra["n_50"])) 次与 $(_acc_fmt_int(stab_c3["n_50"])) 次；而全联盟三分整体与弧顶三分因为射手间真实差距极窄（标准差分别仅 $(_acc_fmt_pct(stab_3p["true_sd"])) 与 $(_acc_fmt_pct(stab_atb["true_sd"]))），其 ",
            tex("N_{50}"),
            " 分别高达 $(_acc_fmt_int(stab_3p["n_50"])) 次与 $(_acc_fmt_int(stab_atb["n_50"])) 次，80% 信度阈值更是超过千次出手。",
        ),
        data_table(
            ["NBA 投篮类型", "达标球员数", "群体均值", "真实标准差", "50% 信度阈值", "80% 信度阈值"],
            stab_rows;
            caption = "表 1：2024–25 NBA 常规赛 6 类投篮的边际 Beta-Binomial 群体分布与稳定阈值。",
        ),
        DOM.p(
            DOM.strong("第二，职业比赛的真实连中频次与“分组回归均值陷阱”。"),
            "我们将每位达标球员按时间顺序切成互不重叠的 100 次三分区块（与 50 次罚球区块），并用“留出当前区块后的剩余赛季命中率”作为分组基准以消除机械相关性（见图 6B）。在三分 36%–40% 的区间内，每 100 球出现至少一次 5 连中的实测比例为 $(_acc_fmt_pct(sv3_36_40["observed_streak_rate"]))，与独立同分布理论值 $(_acc_fmt_pct(sv3_36_40["theory_iid_rate"])) 几乎重合。而在“留出命中率 ",
            tex("\\ge 40\\%"),
            "”的高分组中，实际观测 5 连中率为 $(_acc_fmt_pct(sv3_ge40["observed_streak_rate"]))，低于按组内均值计算的 $(_acc_fmt_pct(sv3_ge40["theory_iid_rate"]))——这恰恰印证了小样本均值回归：依靠有限剩余样本跨过 40% 门槛的球员中，不少人的真实三分水平仍在 37%–39% 左右。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_nba_stabilization_streaks"]);
            number = "图 6",
            title = "2024–25 NBA 实证：6 类投篮的稳定阈值与区块连中频率检验",
            caption = "左图（A）展示 2024–25 赛季 6 类出手的边际 Beta-Binomial 50%（" *
                tex("N_{50}") *
                "）与 80%（" *
                tex("N_{80}") *
                "）稳定出手数；右图（B）对比每 100 次三分出现 5 连中、每 50 次罚球出现 10 连中的实测频率（附区块样本量与 95% Wilson 区间）与理论曲线。",
        ),
        DOM.p(
            DOM.strong("第三，严格无数据泄漏的赛季初与跨赛季预测基准。"),
            "取每位球员赛季前 ",
            tex("N_{\\text{obs}} \\in \\{25, 50, 100, 150, 200\\}"),
            " 次三分（仅使用截止该时刻的罚球与出手结构特征）去预测同一球员赛季剩余全部三分命中率（见图 7A–B）：前 25 次三分时，原始命中率的加权 RMSE 高达 $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2))（扣除剩余赛季二项抽样噪音后的真实能力 RMSE 为 $(_acc_fmt_pct(e3_25_mle["talent_rmse"]; digits = 2))），而经验贝叶斯收缩将误差压低至 $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2))（真实能力 RMSE 仅 $(_acc_fmt_pct(e3_25_eb["talent_rmse"]; digits = 2))）；即便看足 100 次三分，原始命中率误差（$(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))）依然明显落后于经验贝叶斯（$(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2))）。",
        ),
        isnothing(jokic_ex) ? DOM.p("") : DOM.p(
            "一个鲜明的 $(ds["season_label"]) 赛季实证个案是尼古拉·约基奇（Nikola Jokić）：他在赛季前 100 次三分出手投出高达 $(_acc_fmt_pct(jokic_ex["obs_pct"])) 的命中率，经验贝叶斯模型在当时将其收缩预测为 $(_acc_fmt_pct(jokic_ex["eb_pred"]))，而他在赛季剩余 $(_acc_fmt_int(jokic_ex["n_rem"])) 次三分出手中的实际命中率最终回落至 $(_acc_fmt_pct(jokic_ex["rem_pct"]))。在 2015–2025 跨赛季（$(_acc_fmt_int(c3_mle["n_pairs"])) 对连续赛季，见图 7C）上，结合上赛季罚球命中率与三分出手比重的多信号联合收缩模型将加权预测 RMSE 从原始年的 $(_acc_fmt_pct(c3_mle["rmse_weighted"]; digits = 2)) 降至 $(_acc_fmt_pct(c3_mul["rmse_weighted"]; digits = 2))（真实能力 RMSE 从 $(_acc_fmt_pct(c3_mle["talent_rmse"]; digits = 2)) 降至 $(_acc_fmt_pct(c3_mul["talent_rmse"]; digits = 2))）；同样的收缩优势在罚球前 20 球预测上也稳定成立（加权 RMSE 由 $(_acc_fmt_pct(eft_20_mle["rmse_weighted"]; digits = 2)) 降至 $(_acc_fmt_pct(eft_20_eb["rmse_weighted"]; digits = 2))，见图 7D）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_nba_prediction_benchmark"]);
            number = "图 7",
            title = "NBA 赛季初与跨赛季样本外预测基准及“均值回归”实景",
            caption = "图（A）展示随着观察窗口扩大，原始命中率、经验贝叶斯与多信号模型在剩余赛季三分上的加权预测 RMSE；图（B）展示前 100 次三分与剩余赛季命中率散点及约基奇个案的均值回归；图（C）对比 2015–2025 跨赛季三分预测的加权 RMSE 与真实能力 RMSE；图（D）展示罚球前 20–100 球预测剩余赛季的误差衰减。",
        ),
    )

    sec6 = DOM.section(
        DOM.h2("6. 投篮情境命中率梯度与不同观测方案的信息效率"),
        DOM.p(
            "脱离具体出手情境单独比较命中率同样容易失真。在 $(ds["season_label"]) 赛季 NBA 数据上，严格依据“出手前可见属性”（不使用仅在命中时记录的助攻标签）拆解 7 类投篮情境的命中率梯度（见图 8A）：仅从底角普通跳投三分切换到持球急停/后撤步三分，命中率就会出现显著落差；整体而言，普通跳投三分比持球急停/后撤步三分高出 $(_acc_fmt_num(ctx["jump_vs_pullup_3pt_diff_pp"]; digits = 2)) 个百分点，底角三分比弧顶与侧翼三分高出 $(_acc_fmt_num(ctx["corner_vs_atb_3pt_diff_pp"]; digits = 2)) 个百分点。同时，在 $(_acc_fmt_int(ctx["n_corr_players"])) 名高出手球员中，罚球命中率与三分命中率呈正相关（",
            tex("r = $(_acc_fmt_num(ctx["ft_to_3pt_r"]; digits = 2))"),
            "，见图 8B），这解释了为什么罚球命中率能够为小样本三分推断提供有效的跨项辅助信号。",
        ),
        DOM.p(
            "最后，如果只能观察 ",
            tex("N = 100"),
            " 次三分出手来估计一名射手的真实命中率，究竟应当记录什么统计量？我们通过 2,000 次蒙特卡洛模拟对比了三种观测方案的",
            DOM.strong("相对信息效率"),
            "。由于统计估计精度与后验方差成反比（等效样本量越大，方差越小），可将某一方案相对于“完整计数”的效率定义为后验方差之比：",
        ),
        tex_block("\\text{相对信息效率} = \\frac{\\text{Var}_{\\text{完整计数}}}{\\text{Var}_{\\text{对比方案}}} \\approx \\frac{N_{\\text{等效}}}{N}."),
        DOM.p(
            "图 8C 与图 8D 清晰展示了三种方案在 30%–60% 真实命中率范围内的巨大统计效率落差：",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("方案 A（完整记录命中数与总出手数 " * tex("k / N") * "）："),
                "在 30%–60% 真实命中率下，后验估计 RMSE 始终稳定在 4.0%–5.5%，是信息效率 100% 的统计基准。",
            ),
            DOM.li(
                DOM.strong("方案 B（仅记录第几球首次完成 5 连中 " * tex("T_5") * "）："),
                "在 40%–60% 区间内，估计 RMSE 恶化至 $(_acc_fmt_pct(pr_40_wait["rmse"]; digits = 2))–$(_acc_fmt_pct(pr_60_wait["rmse"]; digits = 2))，相对信息效率仅剩约 $(_acc_fmt_pct(pr_40_wait["relative_efficiency"]))——因为首次达成连中之后或未达连中之前的所有出手分布信息都被丢弃。",
            ),
            DOM.li(
                DOM.strong("方案 C（只记录“是否出现至少一次 5 连中” " * tex("L_N \\ge 5") * "）："),
                "当真实三分在 40% 时，RMSE 为 $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2))，相对信息效率仅 $(_acc_fmt_pct(pr_40_bin["relative_efficiency"]))；到了 50%–60% 的高命中区间，由于绝大多数序列都会包含至少一次 5 连中，该指标几乎丧失区分能力。",
            ),
        ),
        callout_box(
            "方法总结：小样本投篮统计推断的三条核心准则",
            [
                "1. 记录完整命中数与总出手数（" * tex("k / N") * "），避免只凭连中印象下结论：在 100 球样本下，完整计数的信息效率比只看 5 连中高出 4 倍以上。",
                "2. 判断连中时必须还原“分母 " * tex("N") * "”：在 100 球内完成罚球 10 连中，后验均值仅约 $(_acc_fmt_pct(ft_p_100["post_mean"]))；在 200 球内出现三分 5 连中，后验均值也只有约 $(_acc_fmt_pct(tp_p_200["post_mean"]))。",
                "3. 根据群体离散度决定收缩力度：真实差距窄的群体（如 NBA 三分）需要极高的稳定样本阈值（" * tex("N_{50} = $(_acc_fmt_int(stab_3p["n_50"]))") * " 次），小样本预测必须依赖经验贝叶斯收缩与多信号辅助。",
            ];
            kind = :insight,
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_context_scouting"]);
            number = "图 8",
            title = "NBA 出手情境命中率梯度、跨项相关性与 100 球观测方案信息效率",
            caption = "上排（A–B）展示 2024–25 NBA 严格出手前情境的命中率梯度（含 95% Wilson 区间与样本量）以及高出手球员罚球与三分命中率的相关性；下排（C–D）基于 2,000 次蒙特卡洛模拟对比三种 100 球记录方案的估计 RMSE 与相对信息效率。",
        ),
    )

    return [hero, kpis, verdict, sec1, sec2, sec3, sec4, sec5, sec6]
end
