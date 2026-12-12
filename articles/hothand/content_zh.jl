# Chinese (中文) canonical prose, tables, and captions for Topic 3: 投篮手感与热手效应

function _hh_zone_zh(name::AbstractString)
    name == "Restricted Area" && return "合理冲撞区（篮下）"
    name == "Above-the-Break 3" && return "弧顶与侧翼三分"
    name == "In The Paint" && return "禁区（非合理冲撞区）"
    name == "Corner 3" && return "底角三分"
    name == "Mid-Range" && return "中距离跳投"
    name == "Backcourt/Heave" && return "超远压哨抛投"
    return name
end

function _hh_subgroup_zh(name::AbstractString)
    name == "All Field Goals" && return "全部运动战投篮"
    name == "3-Pointers" && return "三分球"
    name == "2PT Mid-Range / Paint" && return "两分中投 / 抛投"
    name == "Rim / Layup / Dunk" && return "篮下 / 上篮 / 扣篮"
    name == "Pullup / Stepback" && return "急停 / 后撤步跳投"
    name == "< 60s" && return "小于 60 秒"
    name == "60–180s" && return "60–180 秒"
    name == "180–360s" && return "180–360 秒"
    name == "> 360s" && return "大于 360 秒"
    return name
end

function _hh_slot_zh(name::AbstractString)
    name == "1_of_2" && return "两罚第 1 罚"
    name == "2_of_2" && return "两罚第 2 罚"
    name == "1_of_1" && return "加罚（2+1 / 3+1）"
    name == "tech_flagrant" && return "技术 / 恶意犯规罚球"
    name == "1_of_3" && return "三罚第 1 罚"
    name == "2_of_3" && return "三罚第 2 罚"
    name == "3_of_3" && return "三罚第 3 罚"
    return name
end

function hothand_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    sim = res["theory_simulations"]
    xfg = res["xfg_model"]
    ft = res["free_throw"]
    fg = res["field_goal"]
    lat = res["latent_state"]
    cases = res["case_studies"]
    figs = res["figures"]

    ms_rows = sim["miller_sanjurjo"]
    ms_n10_k1 = _hh_find_by2(ms_rows, "n_shots", 10, "streak_k", 1)
    ms_n10_k2 = _hh_find_by2(ms_rows, "n_shots", 10, "streak_k", 2)
    ms_n20_k1 = _hh_find_by2(ms_rows, "n_shots", 20, "streak_k", 1)
    ms_n20_k2 = _hh_find_by2(ms_rows, "n_shots", 20, "streak_k", 2)

    rs_rows = sim["random_streaks"]
    rs_20_3 = _hh_find_by2(rs_rows, "n_shots", 20, "streak_len", 3)
    rs_20_4 = _hh_find_by2(rs_rows, "n_shots", 20, "streak_len", 4)
    rs_25_4 = _hh_find_by2(rs_rows, "n_shots", 25, "streak_len", 4)

    fg_ct = fg["contrast_table"]
    fg_k1 = _hh_find_by(fg_ct, "streak_k", 1)
    fg_k2 = _hh_find_by(fg_ct, "streak_k", 2)
    fg_k3 = _hh_find_by(fg_ct, "streak_k", 3)

    fg_sp = fg["streak_profile"]
    sp_m3 = _hh_find_by(fg_sp, "streak_bucket", "<=-3")
    sp_m1 = _hh_find_by(fg_sp, "streak_bucket", "-1")
    sp_p1 = _hh_find_by(fg_sp, "streak_bucket", "+1")
    sp_p2 = _hh_find_by(fg_sp, "streak_bucket", "+2")
    sp_p3 = _hh_find_by(fg_sp, "streak_bucket", ">=+3")

    ft_seq_k1 = _hh_find_by(ft["seq_table"], "streak_k", 1)
    ft_seq_k2 = _hh_find_by(ft["seq_table"], "streak_k", 2)

    sub_rows = fg["subgroups"]
    sub_3p = _hh_find_by(sub_rows, "subgroup", "3-Pointers")
    sub_rim = _hh_find_by(sub_rows, "subgroup", "Rim / Layup / Dunk")
    sub_mid = _hh_find_by(sub_rows, "subgroup", "2PT Mid-Range / Paint")
    sub_pull = _hh_find_by(sub_rows, "subgroup", "Pullup / Stepback")
    tg_60 = _hh_find_by(sub_rows, "subgroup", "< 60s")
    tg_180 = _hh_find_by(sub_rows, "subgroup", "60–180s")

    od_all = lat["overdispersion_all"]
    od_3p = lat["overdispersion_3p"]
    od_ft = lat["overdispersion_ft"]
    hmm_all = lat["hmm_all"]
    hmm_3p = lat["hmm_3p"]

    curry = cases["curry"]
    giannis = cases["giannis"]
    c_hot = curry["hottest_game"]
    c_cold = curry["coldest_game"]
    g_hot = giannis["hottest_game"]
    g_cold = giannis["coldest_game"]

    hero = DOM.section(
        DOM.span("专题三 · 投篮手感与热手效应"; class = "topic-badge"),
        DOM.h1(
            "投篮“手感”真的存在，还是大脑对随机波动的错觉？";
            class = "article-title",
        ),
        DOM.p(
            "每个打过球的人都熟悉那种感觉：有时连中几球后仿佛进入了“Zone”状态，篮筐像大海一样宽广；有时却怎么投都砸筐而出。基于 $(ds["season_label"]) 赛季 NBA 常规赛全部 $(_hh_fmt_int(ds["n_games"])) 场比赛、$(_hh_fmt_int(ds["n_total_shots"])) 次逐球出手记录，我们结合 Miller–Sanjurjo 有限样本去偏检验、仅基于出手前信息的预期命中率（",
            tex("\\widehat{\\text{xFG}}"),
            "）模型、21 点 Gauss–Hermite 场间波动估计与两状态隐马尔可夫（HMM）模型，对“热手效应”做一次仔细的统计检验。";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("赛季范围：$(ds["season_label"]) 常规赛"),
            DOM.span("方法：置换检验 · 条件伯努利零假设 · 21 点 Gauss–Hermite · 两状态 HMM"),
            DOM.span("个案：斯蒂芬·库里 & 扬尼斯·阿德托昆博");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "常规赛逐球样本",
                value = _hh_fmt_int(ds["n_fg"]),
                note = "运动战出手（另含 $(_hh_fmt_int(ds["n_ft"])) 次罚球），覆盖 $(_hh_fmt_int(ds["n_games"])) 场比赛",
            ),
            (
                label = "无防守纯罚球手感",
                value = _hh_fmt_pp(ft["cmh_diff_pp"]),
                note = "组内 CMH 检验（" * tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") * "），场间波动 " * tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits = 3))"),
            ),
            (
                label = "Heat Check 难度惩罚",
                value = _hh_fmt_pp(fg_k1["heat_check_xfg_pp"]),
                note = "命中后下一球预期命中率显著下降（" * tex("p $(_hh_fmt_pval_eq(fg_k1["heat_check_p_value"]))") * "），射程远 +$(_hh_fmt_num(fg_k1["delta_dist_ft"])) 英尺",
            ),
            (
                label = "控难度后运动战净手感",
                value = _hh_fmt_pp(fg_k1["debiased_resid_pp"]),
                note = "全部运动战投篮条件伯努利检验 " * tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))") * "；两状态 HMM 未显著优于零假设",
            ),
        ]
    )

    verdict = callout_box(
        "核心结论：手感并非“全有或全无”，而是两种机制的混合真相",
        [
            "在剔除防守干扰与出手选择的无防守罚球中，真实且微小的人体节律确实存在：同回合两罚中，第一罚命中后第二罚的组内配对命中率提升 $(_hh_fmt_pp(ft["cmh_diff_pp"]))（" *
                tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") *
                "；Logistic 模型边际效应 $(_hh_fmt_pp(ft["glm_marginal_pp"]))，" *
                tex("p $(_hh_fmt_pval_eq(ft["glm_prev_make_p_value"]))") *
                "），且单场间存在显著的潜在状态方差（" *
                tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits = 3))") *
                "，约等于 " *
                tex("\\pm 1") *
                " 个标准差对应 $(_hh_fmt_pp(od_ft["plus_1sd_pp"])) / $(_hh_fmt_pp(od_ft["minus_1sd_pp"]))，" *
                tex("p $(_hh_fmt_pval_eq(od_ft["p_value"]))") *
                "）。",
            "然而在真实的 NBA 运动战比赛中，控制住每球出手位置、距离与球员基准能力后，全联盟平均的“逐球热手提升”几乎为零（" *
                tex("k=1") *
                " 净残差 $(_hh_fmt_pp(fg_k1["debiased_resid_pp"]))，" *
                tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))") *
                "），单场整体手热方差也不显著（" *
                tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_all["sigma_game"]; digits = 3))") *
                "，" *
                tex("p $(_hh_fmt_pval_eq(od_all["p_value"]))") *
                "），两状态“Zone”隐马尔可夫模型同样未通过 BIC 与似然比检验（" *
                tex("\\text{LRT} = $(_hh_fmt_num(hmm_all["lrt_stat"]))") *
                "，" *
                tex("p $(_hh_fmt_pval_eq(hmm_all["p_value"]))") *
                "）。",
            "真正被大多数球迷误认为“手热/手冷”的，主要是三件事：（1）纯随机抛硬币本身就会频繁产生 4 连中（单场 20 投出现 4 连中的纯随机概率高达 $(_hh_fmt_pct(rs_20_4["prob_make_streak"]))）；（2）连进之后球员真的会变得更敢投难球（“Heat Check”使预期命中率下降 $(_hh_fmt_pp(fg_k1["heat_check_xfg_pp"]))）；（3）防守端随即收紧外线扑防，使三分球在命中后的下一回合反而出现 $(_hh_fmt_pp(sub_3p["prev_make_pp"])) 的负残差，而篮下冲击因快攻与错位延续呈现 $(_hh_fmt_pp(sub_rim["prev_make_pp"])) 的正向小幅动量。",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. 为什么直觉和“朴素统计”都会同时骗人？"),
        DOM.p(
            "研究“热手效应（Hot Hand）”之所以在统计学史上极具戏剧性，是因为两个截然相反的认知陷阱。第一重陷阱来自人类直觉对“聚类”的低估：在一个完全独立同分布（i.i.d.）的伯努利投篮过程里，即便每次命中率恒定在 $(_hh_fmt_pct(ds["league_fg_pct"]))（$(ds["season_label"]) 赛季全联盟平均运动战命中率），只要一名球员单场出手 20 次，他出现至少一次“连续 3 球命中”的概率就高达 $(_hh_fmt_pct(rs_20_3["prob_make_streak"]))，出现“连续 4 球命中”的概率也达到 $(_hh_fmt_pct(rs_20_4["prob_make_streak"]))；若出手 25 次，出现 4 连中的纯随机概率更是接近一半（$(_hh_fmt_pct(rs_25_4["prob_make_streak"]))）。如果把连续打铁也算进来，20 投比赛里经历至少一次 4 连中或 4 连铁的概率高达 $(_hh_fmt_pct(rs_20_4["prob_either_streak"]))。",
        ),
        DOM.p(
            "第二重陷阱则来自反直觉的数学定理。Miller 与 Sanjurjo（2018）在《Econometrica》证明的“有限样本选择偏差”。1985 年心理学家 Gilovich、Vallone 与 Tversky 曾计算球员连中后与连铁后的样本条件命中率差值，发现未见显著提升从而提出“热手谬误”。但 Miller 与 Sanjurjo 指出：在长度有限为 ",
            tex("n"),
            " 的纯随机独立序列中，若只挑出“前面刚连续发生 ",
            tex("k"),
            " 次命中”之后的那一球来算样本平均命中率，其数学期望严格小于真实概率 ",
            tex("p"),
            "！在我们的蒙特卡洛模拟中，对于一名命中率恒定为 $(_hh_fmt_pct(ms_n10_k1["true_p"])) 的纯随机射手，10 投序列里朴素计算的 ",
            tex("\\hat{P}(\\text{Hit} \\mid +1) - \\hat{P}(\\text{Hit} \\mid -1)"),
            " 平均竟然低至 $(_hh_fmt_pp(100.0 * ms_n10_k1["naive_hit_minus_miss"]))（",
            tex("k=2"),
            " 时更是深达 $(_hh_fmt_pp(100.0 * ms_n10_k2["naive_hit_minus_miss"]))）；即便拉长到 20 投，朴素差值依然带有 $(_hh_fmt_pp(100.0 * ms_n20_k1["naive_hit_minus_miss"]))（",
            tex("k=1"),
            "）和 $(_hh_fmt_pp(100.0 * ms_n20_k2["naive_hit_minus_miss"]))（",
            tex("k=2"),
            "）的负向假象。只有减去每场内部序列置换的精确零期望，偏差才能被完全消除。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_miller_sanjurjo"]);
            number = "图 1",
            title = "纯随机连中概率与 Miller–Sanjurjo 有限样本选择偏差",
            caption = "左图：在纯随机独立伯努利过程下（恒定命中率 $(_hh_fmt_pct(ms_n10_k1["true_p"]))），单场 10–25 次出手自然出现 3–6 连中的概率。右图：在同样的纯随机投篮过程下，直接计算连中后与连铁后样本条件命中率之差会产生系统性负偏差，而单场内部置换去偏后严格回归零线。",
        ),
        callout_box(
            "直觉演示：为什么抛 3 次公平硬币，竟然会算出 41.7%？",
            [
                "并不是连中后下一球真的变不准了（公平硬币下一次永远是 50%），而是“先在每场内算条件命中率、再跨场取平均”的算法本身有权重扭曲。以抛 3 次公平硬币（1 = 命中，0 = 投丢）为例，共有 8 种等可能序列；其中有 6 种存在“紧跟在 1 后面”的机会：1,1,1 算得 100%（2/2），1,1,0 算得 50%（1/2），1,0,1、1,0,0 与 0,1,0 均算得 0%（0/1），0,1,1 算得 100%（1/1）。这 6 种有效场次的平均值为 " *
                tex("(100\\% + 50\\% + 0\\% + 0\\% + 100\\% + 0\\%) / 6 \\approx 41.7\\% < 50\\%") *
                "！原因在于：连进的序列把两次机会挤在同一场里分摊了权重，而“进完就丢”则独享一整场的 0% 权重；对称地，“投丢后下一球”会算出 58.3%，一低一高相减竟凭空制造出 -16.7% 的负假象。",
                "需要注意的是：修正这一数学偏差只是“把失准的统计尺子重新归零”，并不代表修正后就一定能测出热手效应。当 Miller 与 Sanjurjo（2018）用去偏方法重新检验 1985 年无防守定点投篮实验数据时，确实发现了原先被负偏差掩盖的温和正手感（与本文第 2 节 NBA 罚球结果一致）；但在有高强度防守调整与 Heat Check 干扰的 NBA 实战运动战投篮中，即便把这把尺子完全归零，全联盟平均的逐球净手感依然接近于零。",
            ];
            kind = :insight,
        ),
    )

    streak_tbl_rows = []
    for n_val in (10, 15, 20, 25)
        r3 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 3)
        r4 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 4)
        r5 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 5)
        r6 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 6)
        push!(
            streak_tbl_rows,
            [
                "$(n_val) 次出手",
                _hh_fmt_pct(r3["prob_make_streak"]),
                _hh_fmt_pct(r4["prob_make_streak"]),
                _hh_fmt_pct(r5["prob_make_streak"]),
                _hh_fmt_pct(r6["prob_make_streak"]),
                _hh_fmt_pct(r4["prob_either_streak"]),
            ],
        )
    end

    sec1_tbl = data_table(
        ["单场出手数", "≥3 连中概率", "≥4 连中概率", "≥5 连中概率", "≥6 连中概率", "≥4 连中或连铁"],
        streak_tbl_rows;
        caption = "表 1：纯随机独立投篮（恒定命中率 $(_hh_fmt_pct(ms_n10_k1["true_p"]))）在单场比赛中自然出现连中/连铁的概率（基于 20,000 次模拟）。",
    )

    sec2 = DOM.section(
        DOM.h2("2. NBA 罚球里的微小真实手感"),
        DOM.p(
            "想先剥离对手防守调整和球员主观出手选择的影响，罚球线是天然的理想实验室：固定 15 英尺距离、无人防守、站定节奏几乎完全一致。$(ds["season_label"]) 赛季常规赛共包含 $(_hh_fmt_int(ft["n_ft_total"])) 次罚球，其中 $(_hh_fmt_int(ft["n_pairs"])) 组同回合两罚（",
            tex("1\\text{ of }2 \\to 2\\text{ of }2"),
            "）。",
        ),
        DOM.p(
            "首先，数据清晰再现了一个常被忽略的物理“校准效应”：两罚中第 1 罚的平均命中率为 $(_hh_fmt_pct(ft["pct_shot1"]))，而第 2 罚直接跃升至 $(_hh_fmt_pct(ft["pct_shot2"]))（上升 $(_hh_fmt_pp(ft["warmup_jump_pp"]))）。因此，不应直接拿第 2 罚命中率去对比整体平均罚球命中率。若直接把所有球员混在一起比较，第 1 罚命中后第 2 罚命中率为 $(_hh_fmt_pct(ft["naive_p2_given_make"]))，第 1 罚投丢后第 2 罚命中率为 $(_hh_fmt_pct(ft["naive_p2_given_miss"]))，看似相差 $(_hh_fmt_pp(ft["naive_pair_diff_pp"]))——但其中绝大部分来自“库里第 1 罚更常进、字母哥第 1 罚更常丢”的球员能力混淆（辛普森悖论）。",
        ),
        DOM.p(
            "当我们采用严格限制在同一名球员内部配对的 Cochran–Mantel–Haenszel（CMH）分层检验（覆盖 $(ft["cmh_n_players"]) 名既有罚进也有罚丢记录的球员），“球员差异”与“第 1 罚到第 2 罚的固定热身跃迁”同时被消除。此时仍然保留了一个统计上稳健且显著的正向效应：第 1 罚命中使同一名球员第 2 罚的命中率提高 $(_hh_fmt_pp(ft["cmh_diff_pp"]))（标准误 $(_hh_fmt_pp(ft["cmh_se_pp"]))，",
            tex("z = $(_hh_fmt_num(ft["cmh_z"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))"),
            "）。在进一步控制球员留一场交叉验证（LOGO）罚球基准、主客场与关键时刻的聚类 Logistic 回归中，前罚命中的对数优势比系数为 ",
            tex("$(_hh_fmt_num(ft["glm_prev_make_logit"]; digits = 3, signed = true))"),
            "（平均边际效应 $(_hh_fmt_pp(ft["glm_marginal_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(ft["glm_prev_make_p_value"]))"),
            "）。这一结果支持以下判断：在纯粹重复、无对抗的精细运动技能中，可能确实存在短时的动作或状态校准延续——只不过幅度大约在 1.6 至 2.2 个百分点，远小于日常印象中“命中率暴涨 20%”的夸张说法。",
        ),
        DOM.p(
            "有趣的是，当把检验从“同一回合两罚之间”拉长到“整场比赛跨越数十分钟的所有罚球序列”（$(_hh_fmt_int(ft_seq_k1["n_games"])) 场单场至少 4 罚的比赛）时，原始的 ",
            tex("k=1"),
            " 差值 $(_hh_fmt_pp(ft_seq_k1["obs_diff_pp"])) 反而不及场内置换零假设期望 $(_hh_fmt_pp(ft_seq_k1["perm_null_pp"]))（去偏后 $(_hh_fmt_pp(ft_seq_k1["debiased_diff_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(ft_seq_k1["p_value"]))"),
            "），",
            tex("k=2"),
            " 亦然（$(_hh_fmt_pp(ft_seq_k2["debiased_diff_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(ft_seq_k2["p_value"]))"),
            "）。换言之，罚球手感的短程连贯性主要发生在间隔几秒钟的同一回合内，跨度拉长后逐球序列的自相关便迅速消散。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_free_throw"]);
            number = "图 2",
            title = "NBA 罚球里的校准效应、球员混淆与真实组内手感",
            caption = "左图：两罚第一罚到第二罚存在 $(_hh_fmt_pp(ft["warmup_jump_pp"])) 的校准跃迁；未分层的第二罚条件命中率对比被球员实力差异放大。右图：消除球员差异后，同回合 CMH 配对检验仍呈显著正值（$(_hh_fmt_pp(ft["cmh_diff_pp"]))，" *
                tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") *
                "），而跨回合的场内置换检验未见显著效应（接近于零）。",
        ),
    )

    slot_rows = []
    for r in ft["trip_slot_table"]
        push!(slot_rows, [_hh_slot_zh(r["ft_slot"]), _hh_fmt_int(r["n_attempts"]), _hh_fmt_pct(r["ft_pct"])])
    end
    sec2_tbl = data_table(
        ["罚球轮次类型", "样本量", "平均命中率"],
        slot_rows;
        caption = "表 2：$(ds["season_label"]) 赛季 NBA 常规赛各罚球轮次命中率分布（均呈现清晰的次罚校准上升）。",
    )

    sec3 = DOM.section(
        DOM.h2("3. 运动战投篮：剥离“Heat Check 难度惩罚”与真实手感"),
        DOM.p(
            "相比罚球，运动战投篮（$(_hh_fmt_int(ds["n_fg"])) 次非超远压哨出手）最大的障碍在于“出手难度内生变化”：球员连进两球后往往信心大增，开始在三分线外两步强投干拔（即篮球迷常说的 Heat Check）；同时对方防守也会迅速缩紧空间、甚至采取双人夹击。如果只统计原始命中率，这种“主动和被动增加的出手难度”可能会掩盖甚至抵消原本潜在的手感效应。",
        ),
        DOM.p(
            "为了分离“投得更难”与“投得更准”，我们构建了一套严格的投篮前预期命中率（",
            tex("\\widehat{\\text{xFG}}"),
            "）Logistic 模型，仅使用出手前可知的信息：两分/三分属性、真实投篮距离及其二次项与三分交互项、球场区域、出手动作类别（篮下上篮扣篮、抛投勾手、急停后撤步等）、主客场、出手前实时分差、关键时刻与节末压哨标志，以及每名球员在该场比赛之外其余全部场次的两分/三分留一法（LOGO）经验贝叶斯命中率基准。模型刻意排除了仅在命中后记录的“受助攻”与仅在投丢后记录的“被盖帽”字段，避免模型借事后信息“偷看答案”。",
        ),
        tex_block("\\text{logit}\\!\\left(\\widehat{\\text{xFG}}_{igt}\\right) = \\beta_0 + f(\\text{距离},\\, \\text{区域},\\, \\text{动作类型},\\, \\text{比赛情境}) + \\gamma \\cdot \\text{LOGO\\_Skill}_{i,-g}"),
        DOM.p(
            "模型在全部 $(_hh_fmt_int(ds["n_fg"])) 次出手上的 Brier 分数由基准 $(_hh_fmt_num(xfg["baseline_brier"]; digits = 4)) 显著降至 $(_hh_fmt_num(xfg["brier_score"]; digits = 4))（Brier 技巧得分 $(_hh_fmt_pct(xfg["brier_skill_score"]))，对数损失 $(_hh_fmt_num(xfg["log_loss"]; digits = 4))），各分位校准曲线与五大投篮区域（篮下 $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Restricted Area")["obs_fg_pct"]))、底角三分 $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Corner 3")["obs_fg_pct"]))、弧顶三分 $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Above-the-Break 3")["obs_fg_pct"])) 等）高度吻合。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_xfg_calibration"]);
            number = "图 3",
            title = "出手前预期命中率模型（xFG）的校准曲线与区域表现",
            caption = "左图：十分位预测难度 " * tex("\\widehat{\\text{xFG}}") * " 与实际观测命中率的校准曲线。右图：五大球场区域的实际命中率与平均预期命中率高度一致，有助于大幅削弱空间位置难度对后续残差检验的混淆。",
        ),
        DOM.p(
            "一旦把每次出手的“实际命中与否”拆解为“预期难度 ",
            tex("\\widehat{\\text{xFG}}"),
            "”和“超额残差 ",
            tex("r_{igt} = y_{igt} - \\widehat{\\text{xFG}}_{igt}"),
            "”，一个清晰的实证画面浮现出来：",
        ),
        DOM.p(
            "第一，",
            DOM.strong("命中后出手难度上升（与 Heat Check 相一致的行为模式）在数据中高度显著"),
            "。当一名球员命中上一球后（",
            tex("k=1"),
            "），他下一球的平均出手距离拉远 $(_hh_fmt_num(fg_k1["delta_dist_ft"]; signed = true)) 英尺，三分出手占比上升 $(_hh_fmt_pp(fg_k1["delta_3pr_pp"]))，直接导致预期命中率 ",
            tex("\\widehat{\\text{xFG}}"),
            " 下降 $(_hh_fmt_pp(fg_k1["heat_check_xfg_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(fg_k1["heat_check_p_value"]))"),
            "）。有趣的反转出现在连中三球之后（",
            tex("k=3"),
            "）：因为能维持 3 连中的样本高度富集了内线扣篮/吃饼型球员，该组的平均三分占比反而下降 $(_hh_fmt_pp(fg_k3["delta_3pr_pp"]))，预期命中率回升 $(_hh_fmt_pp(fg_k3["heat_check_xfg_pp"]))。",
        ),
        DOM.p(
            "第二，",
            DOM.strong("在基于出手前可观测特征控制每次出手的预期难度之后，全联盟平均的“逐球热手效应”接近于零"),
            "。在保留真实每球 ",
            tex("\\widehat{\\text{xFG}}_{igt}"),
            " 序列的条件伯努利零假设（",
            tex("y^*_{igt} \\sim \\text{Bernoulli}(\\widehat{\\text{xFG}}_{igt})"),
            "，$(_hh_fmt_int(ds["n_perm"])) 次全联盟重抽样）下：连中 1 球与投丢 1 球后的净残差对比为 $(_hh_fmt_pp(fg_k1["debiased_resid_pp"]))（",
            tex("z = $(_hh_fmt_num(fg_k1["resid_z"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))"),
            "）；连中 2 球对比连铁 2 球为 $(_hh_fmt_pp(fg_k2["debiased_resid_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(fg_k2["resid_p_value"]))"),
            "）；连中 3 球对比连铁 3 球为 $(_hh_fmt_pp(fg_k3["debiased_resid_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(fg_k3["resid_p_value"]))"),
            "）。以 ",
            tex("\\text{logit}(\\widehat{\\text{xFG}}_{igt})"),
            " 为固定偏置项（offset）、按球员聚类的 Logistic 回归也给出了高度一致的无显著效应结果：上一球命中系数为 ",
            tex("$(_hh_fmt_num(fg["prev_make_logit"]; digits = 4, signed = true))"),
            "（边际效应 $(_hh_fmt_pp(fg["prev_make_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(fg["prev_make_p_value"]))"),
            "）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_heat_check_vs_hothand"]);
            number = "图 4",
            title = "连续命中/打铁后的出手难度变化（Heat Check）与控难度净残差",
            caption = "左图：原始命中率（蓝线）与投篮前预期命中率 " * tex("\\widehat{\\text{xFG}}") * "（橙虚线）几乎贴合，并在 +1/+2 位置同步下探，印证投进后出手变难。右图：扣除预期命中率后的净残差在全部区间均围绕零轴微小波动，未出现随连中递增的阶梯式上升。",
        ),
        callout_box(
            "读图提示：为什么图 4A 中 ≥+3 处的原始命中率与预期命中率双双回升？",
            [
                "这是两股相反力量在不同连中门槛下的此消彼长。在 +1 与 +2 阶段，门槛较低，外线射手与持球手大量进入样本，此时 Heat Check 行为占主导：相比 -1 组（平均距离 $(_hh_fmt_num(sp_m1["mean_dist"])) 英尺、三分占比 $(_hh_fmt_pct(sp_m1["three_pt_rate"]))），+1 与 +2 组的平均出手距离分别拉远至 $(_hh_fmt_num(sp_p1["mean_dist"])) 与 $(_hh_fmt_num(sp_p2["mean_dist"])) 英尺，三分占比跃升至 $(_hh_fmt_pct(sp_p1["three_pt_rate"])) 与 $(_hh_fmt_pct(sp_p2["three_pt_rate"]))，两条曲线因此同步下探。但当门槛提高到 ≥+3 时，跨球员筛选效应压倒了 Heat Check：一名 36% 的纯外线射手连续命中 3 球的概率仅约 " *
                    tex("0.36^3 \\approx 4.7\\%") *
                    "，而一名 65% 的篮下终结型内线连中 3 球的概率高达 " *
                    tex("0.65^3 \\approx 27.5\\%") *
                    "（接近前者的 6 倍）。因此 ≥+3 样本高度富集了更接近篮筐、平时基准命中率更高的终结者，平均出手距离反而回落至 $(_hh_fmt_num(sp_p3["mean_dist"])) 英尺，三分占比回落至 $(_hh_fmt_pct(sp_p3["three_pt_rate"]))，模型预测的预期命中率也随之回升至 $(_hh_fmt_pct(sp_p3["mean_xfg"]; digits = 2))。",
                "这也恰恰说明为什么不能只看图 4A 的蓝线，而必须看图 4B 的净残差：在 ≥+3 处，实际命中率（$(_hh_fmt_pct(sp_p3["raw_fg_pct"]; digits = 2))）与预期命中率（$(_hh_fmt_pct(sp_p3["mean_xfg"]; digits = 2))）几乎完全重合（净残差仅 $(_hh_fmt_pp(100.0 * sp_p3["mean_resid"]))），说明回升反映的是“谁更容易连进 3 球”，而非连中带来了额外的手感红利。对称地，最左侧 ≤-3 处高度富集了外线打铁回合（三分占比 $(_hh_fmt_pct(sp_m3["three_pt_rate"]))），预期命中率因此被拉低至 $(_hh_fmt_pct(sp_m3["mean_xfg"]; digits = 2))。",
            ];
            kind = :insight,
        ),
    )

    ct_rows = []
    for r in fg_ct
        push!(
            ct_rows,
            [
                "k = $(r["streak_k"])",
                _hh_fmt_int(r["n_hot"]) * " / " * _hh_fmt_int(r["n_cold"]),
                _hh_fmt_pp(r["raw_diff_pp"]),
                _hh_fmt_pp(r["heat_check_xfg_pp"]),
                _hh_fmt_pp(r["delta_3pr_pp"]),
                _hh_fmt_pp(r["debiased_resid_pp"]),
                _hh_fmt_pval(r["resid_p_value"]),
            ],
        )
    end
    sec3_tbl = data_table(
        ["连中/连铁阈值", "样本量（热 / 冷）", "原始命中率差", "Heat Check 难度差", "三分占比差", "控难度净残差", "条件零假设 p 值"],
        ct_rows;
        caption = "表 3：$(ds["season_label"]) 赛季运动战投篮连中 vs. 连铁后的难度变化与条件伯努利净残差检验。",
    )

    sec4 = DOM.section(
        DOM.h2("4. 细分投篮类型与时间衰减：三分呈微负残差，篮下呈小幅动量"),
        DOM.p(
            "全联盟平均值为零，是否掩盖了不同投篮类型的结构性差异？把 $(_hh_fmt_int(ds["n_fg"])) 次运动战出手拆成四大类后，一个极有篮球战术含金量的分化出现了：",
        ),
        DOM.p(
            "• ",
            DOM.strong("三分球（$(_hh_fmt_int(sub_3p["n_shots"])) 次）"),
            "：上一球命中后，下一次三分在控制了坐标距离与动作类别后的净效应反而为 ",
            DOM.strong(_hh_fmt_pp(sub_3p["prev_make_pp"])),
            "（",
            tex("p $(_hh_fmt_pval_eq(sub_3p["prev_make_p"]))"),
            "）。这并不意味着“投进会让人变铁”，而极可能是因为对手的外线防守贴防强度、扑防脚步速度在射手起势后会立刻升级——而静态坐标无法观测到防守人指尖与投篮人之间少了的那半步距离。",
        ),
        DOM.p(
            "• ",
            DOM.strong("篮下 / 上篮 / 扣篮（$(_hh_fmt_int(sub_rim["n_shots"])) 次）"),
            "：呈现出唯一显著为正的延续性，上一球命中后篮下命中率提升 ",
            DOM.strong(_hh_fmt_pp(sub_rim["prev_make_pp"])),
            "（",
            tex("p $(_hh_fmt_pval_eq(sub_rim["prev_make_p"]))"),
            "，条件伯努利检验 ",
            tex("p $(_hh_fmt_pval_eq(sub_rim["resid_k1_p"]))"),
            "）。这更多反映了比赛节奏、内线错位优势或对手护筐核心受犯规/疲劳困扰时的“连续打穿禁区”。",
        ),
        DOM.p(
            "• ",
            DOM.strong("两分中投/抛投（$(_hh_fmt_int(sub_mid["n_shots"])) 次）与急停后撤步（$(_hh_fmt_int(sub_pull["n_shots"])) 次）"),
            "：分别为 $(_hh_fmt_pp(sub_mid["prev_make_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(sub_mid["prev_make_p"]))"),
            "）和 $(_hh_fmt_pp(sub_pull["prev_make_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(sub_pull["prev_make_p"]))"),
            "），统计上均与零无异。",
        ),
        DOM.p(
            "• ",
            DOM.strong("时间间隔衰减"),
            "：当两次出手间隔不到 60 秒时，前球命中后的净效应略呈正值（$(_hh_fmt_pp(tg_60["prev_make_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(tg_60["prev_make_p"]))"),
            "），但并未达到 5% 显著性水平；在 60–180 秒区间回落至 $(_hh_fmt_pp(tg_180["prev_make_pp"]))（",
            tex("p $(_hh_fmt_pval_eq(tg_180["prev_make_p"]))"),
            "），超过 3 分钟后则基本接近于零（统计上不显著）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_shot_type_decay"]);
            number = "图 5",
            title = "按投篮类型拆分的净手感效应与出手时间间隔衰减",
            caption = "左图：在控制静态距离与动作后，三分球呈轻微负残差（$(_hh_fmt_pp(sub_3p["prev_make_pp"]))，可能源于未观测到的外线防守加压），篮下终结呈小幅正动量（$(_hh_fmt_pp(sub_rim["prev_make_pp"]))），中投与急停跳投接近零。右图：60 秒内极短间隔略偏正但不显著，3 分钟以上基本接近于零。",
        ),
    )

    sec5 = DOM.section(
        DOM.h2("5. “今晚整体手热”与潜在 Zone 状态究竟有多大？"),
        DOM.p(
            "也许手感并不是“上一球决定下一球”的马尔可夫连击，而是以“整场比赛”或“数分钟区间”为单位起伏的潜在状态（例如“今晚休息充分、投篮感觉很好”）？为了回答这个问题，我们分别拟合了两个严格的潜在变量模型。",
        ),
        DOM.p(
            "第一个模型检验",
            DOM.strong("场间过度离散（Overdispersion）"),
            "：假设每名球员在第 ",
            tex("g"),
            " 场的每一投满足 ",
            tex("\\text{logit}(p_{igt}) = \\text{logit}(\\widehat{\\text{xFG}}_{igt}) + u_{ig}"),
            "，其中单场随机状态 ",
            tex("u_{ig} \\sim \\mathcal{N}(0, \\sigma_{\\text{game}}^2)"),
            "。利用 21 点 Gauss–Hermite 求积计算精确边际似然函数并做似然比检验（LRT）：",
        ),
        DOM.p(
            "• 在全部 $(_hh_fmt_int(od_all["n_games"])) 场至少 6 次出手的运动战比赛样本中，单场标准化残差 ",
            tex("Z_{ig}"),
            " 的分布非常贴合纯独立二项分布的 ",
            tex("\\mathcal{N}(0, 1)"),
            " 理论曲线：离散比率仅 ",
            tex("\\hat{\\phi} = $(_hh_fmt_num(od_all["dispersion_ratio"]; digits = 3))"),
            "（纯随机理论值为 1.000），极端场次（",
            tex("|Z| \\ge 1.96"),
            "）占比 $(_hh_fmt_pct(od_all["frac_gt_2sd"]; digits = 2))，几乎等同于理论值 $(_hh_fmt_pct(od_all["expected_frac_gt_2sd"]; digits = 2))。模型估计的单场状态标准差 ",
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_all["sigma_game"]; digits = 3))"),
            "（95% 剖面置信区间 [$(_hh_fmt_num(od_all["sigma_ci_low"]; digits = 3)), $(_hh_fmt_num(od_all["sigma_ci_high"]; digits = 3))]），",
            tex("\\text{LRT} = $(_hh_fmt_num(od_all["lrt_stat"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(od_all["p_value"]))"),
            "。单独检验三分球（$(_hh_fmt_int(od_3p["n_games"])) 场）时，离散比率更是 $(_hh_fmt_num(od_3p["dispersion_ratio"]; digits = 3))，估计标准差直接收敛到 ",
            tex("0.000"),
            "（",
            tex("p $(_hh_fmt_pval_eq(od_3p["p_value"]))"),
            "）。",
        ),
        DOM.p(
            "• 作为鲜明对照，",
            DOM.strong("罚球线上却存在统计上高度显著的“今晚手热/手冷”"),
            "！在 $(_hh_fmt_int(od_ft["n_games"])) 场至少 4 次罚球的样本中，离散比率升至 $(_hh_fmt_num(od_ft["dispersion_ratio"]; digits = 3))，",
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits = 3))"),
            "（95% 置信区间 [$(_hh_fmt_num(od_ft["sigma_ci_low"]; digits = 3)), $(_hh_fmt_num(od_ft["sigma_ci_high"]; digits = 3))]，",
            tex("\\text{LRT} = $(_hh_fmt_num(od_ft["lrt_stat"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(od_ft["p_value"]))"),
            "），相当于在平均罚球命中率 $(_hh_fmt_pct(od_ft["base_pct"])) 附近，正负 1 个标准差的状态起伏（手热场次与手冷场次）分别对应 $(_hh_fmt_pp(od_ft["plus_1sd_pp"])) 与 $(_hh_fmt_pp(od_ft["minus_1sd_pp"])) 的真实波动。",
        ),
        DOM.p(
            "第二个模型则是直接把“正常（Normal）”与“Zone”写为场内隐马尔可夫状态（两状态 HMM），通过精确对数前向算法联合估计状态转移概率与命中率跃迁幅度。结果同样清晰：无论全部运动战投篮（",
            tex("\\text{LRT} = $(_hh_fmt_num(hmm_all["lrt_stat"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(hmm_all["p_value"]))"),
            "，且惩罚复杂度的 ",
            tex("\\text{BIC}_{\\text{HMM}} = $(_hh_fmt_int(hmm_all["bic_hmm"]))"),
            " 劣于零模型的 ",
            tex("\\text{BIC}_0 = $(_hh_fmt_int(hmm_all["bic_null"]))"),
            "，估计的“Zone”平均持续长度仅有 $(_hh_fmt_num(hmm_all["expected_zone_shots"])) 球）还是纯三分球（",
            tex("\\text{LRT} = $(_hh_fmt_num(hmm_3p["lrt_stat"]))"),
            "，",
            tex("p $(_hh_fmt_pval_eq(hmm_3p["p_value"]))"),
            "），两状态 Zone 模型均未能显著优于不含潜状态的零假设。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_overdispersion_hmm"]);
            number = "图 6",
            title = "单场标准化得分残差分布与潜在场间状态方差",
            caption = "左图：$(_hh_fmt_int(od_all["n_games"])) 场运动战比赛的标准化残差 " *
                tex("Z_{ig}") *
                " 紧贴标准正态 " *
                tex("\\mathcal{N}(0, 1)") *
                " 零假设曲线（" *
                tex("\\hat{\\phi} = $(_hh_fmt_num(od_all["dispersion_ratio"]; digits = 3))") *
                "）。右图：全运动战与三分球的场间标准差 " *
                tex("\\hat{\\sigma}_{\\text{game}}") *
                " 接近零且不显著，唯有无防守罚球呈现显著的场间状态波动（" *
                tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits = 3)),\\; p $(_hh_fmt_pval_eq(od_ft["p_value"]))") *
                "）。",
        ),
    )

    od_rows = [
        [
            "全部运动战投篮（≥6 FGA）",
            _hh_fmt_int(od_all["n_games"]),
            _hh_fmt_int(od_all["n_shots"]),
            _hh_fmt_num(od_all["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_all["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_all["sigma_ci_low"]; digits = 3)), $(_hh_fmt_num(od_all["sigma_ci_high"]; digits = 3))]",
            _hh_fmt_pp(od_all["plus_1sd_pp"]),
            _hh_fmt_pval(od_all["p_value"]),
        ],
        [
            "三分球（≥4 3PA）",
            _hh_fmt_int(od_3p["n_games"]),
            _hh_fmt_int(od_3p["n_shots"]),
            _hh_fmt_num(od_3p["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_3p["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_3p["sigma_ci_low"]; digits = 3)), $(_hh_fmt_num(od_3p["sigma_ci_high"]; digits = 3))]",
            _hh_fmt_pp(abs(od_3p["plus_1sd_pp"]); signed = false),
            _hh_fmt_pval(od_3p["p_value"]),
        ],
        [
            "罚球（≥4 FTA）",
            _hh_fmt_int(od_ft["n_games"]),
            _hh_fmt_int(od_ft["n_shots"]),
            _hh_fmt_num(od_ft["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_ft["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_ft["sigma_ci_low"]; digits = 3)), $(_hh_fmt_num(od_ft["sigma_ci_high"]; digits = 3))]",
            _hh_fmt_pp(od_ft["plus_1sd_pp"]),
            _hh_fmt_pval(od_ft["p_value"]),
        ],
    ]
    sec5_tbl = data_table(
        ["投篮域", "场次数", "总出手", "离散比率 φ", "场间标准差 σ (95% CI)", "+1 SD 幅度", "LRT p 值"],
        od_rows;
        caption = "表 4：基于 21 点 Gauss–Hermite 边际似然的场间潜在投篮状态波动估计。",
    )

    sec6 = DOM.section(
        DOM.h2("6. 球星个案解剖：斯蒂芬·库里 vs. 扬尼斯·阿德托昆博"),
        DOM.p(
            "全联盟平均之外，球迷最关心的往往是超级巨星：历史级投射大核",
            DOM.strong("斯蒂芬·库里"),
            "与历史级篮下冲击怪兽",
            DOM.strong("扬尼斯·阿德托昆博"),
            "，这两位打法几乎互为镜像的 MVP 级球员，在 $(ds["season_label"]) 赛季呈现出怎样的手感结构？",
        ),
        DOM.p(
            "• ",
            DOM.strong("截然相反的投篮版图"),
            "：库里本季出战 $(curry["n_games"]) 场、出手 $(_hh_fmt_int(curry["fga"])) 球，三分出手占比高达 $(_hh_fmt_pct(curry["three_pt_rate"]))（三分命中率 $(_hh_fmt_pct(curry["fg3_pct"]))），平均出手距离 $(_hh_fmt_num(curry["mean_dist"]; digits = 1)) 英尺，罚球命中率 $(_hh_fmt_pct(curry["ft_pct"]))；字母哥出战 $(giannis["n_games"]) 场、出手 $(_hh_fmt_int(giannis["fga"])) 球，三分占比仅 $(_hh_fmt_pct(giannis["three_pt_rate"]))，平均出手距离仅 $(_hh_fmt_num(giannis["mean_dist"]; digits = 1)) 英尺，运动战命中率高达 $(_hh_fmt_pct(giannis["fg_pct"]))，但罚球 $(_hh_fmt_int(giannis["fta"])) 投仅中 $(_hh_fmt_pct(giannis["ft_pct"]))。",
        ),
        DOM.p(
            "• ",
            DOM.strong("运动战 Heat Check 与“没有外挂的 Zone”"),
            "：投进一球后，库里的三分占比立刻上扬 $(_hh_fmt_pp(curry["heat_check_3pr_pp"]))、出手拉远 $(_hh_fmt_num(curry["heat_check_dist_ft"])) 英尺（",
            tex("\\Delta \\widehat{\\text{xFG}}"),
            " = $(_hh_fmt_pp(curry["heat_check_k1_pp"]))）；字母哥投进一球后同样更敢尝试跳投（出手拉远 $(_hh_fmt_num(giannis["heat_check_dist_ft"])) 英尺，",
            tex("\\Delta \\widehat{\\text{xFG}}"),
            " = $(_hh_fmt_pp(giannis["heat_check_k1_pp"]))）。控制难度后，两人的逐球净残差均呈不显著的微负（库里 $(_hh_fmt_pp(curry["debiased_resid_k1_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(curry["resid_k1_p_value"]))"),
            "；字母哥 $(_hh_fmt_pp(giannis["debiased_resid_k1_pp"]))，",
            tex("p $(_hh_fmt_pval_eq(giannis["resid_k1_p_value"]))"),
            "），且两人的单场运动战波动标准差均估计为 ",
            tex("\\hat{\\sigma}_{\\text{game}} = 0.000"),
            "（库里离散比率 $(_hh_fmt_num(curry["dispersion_ratio"]; digits = 3))，字母哥仅 $(_hh_fmt_num(giannis["dispersion_ratio"]; digits = 3))——几乎每晚稳定输出）。放眼全联盟高产球星，绝大多数球星的单场 ",
            tex("\\hat{\\sigma}_{\\text{game}}"),
            " 也都集中在 0 到 0.25 之间，仅极少数样本出现微弱的场间起伏。",
        ),
        DOM.p(
            "• ",
            DOM.strong("罚球线上的反差"),
            "：在 $(giannis["ft_pair_n"]) 次同回合两罚中，字母哥呈现出颇为明显的 ",
            DOM.strong(_hh_fmt_pp(giannis["ft_pair_diff_pp"])),
            " 第一罚对第二罚顺延差（不过单球员单赛季样本仍存在一定抽样波动；库里因整体 $(_hh_fmt_pct(curry["ft_pct"])) 命中率极高且投丢样本稀少，配对差值为 $(_hh_fmt_pp(curry["ft_pair_diff_pp"]))）。这恰恰呼应了全联盟发现：没有防守人干扰时，机械重复度越不稳定、动作越依赖临场节奏的罚球，越容易出现短程手感的正相关。",
        ),
        DOM.p(
            "• ",
            DOM.strong("高光爆发夜的精确概率解剖"),
            "：图 8 展示了两人 $(ds["season_label"]) 赛季超额命中数最高的两场代表作：库里在 $(c_hot["game_date"]) 对阵 $(c_hot["opp_team_abbrev"]) 全场 $(c_hot["fgm"])/$(c_hot["fga"])（三分 $(c_hot["fg3m"])/$(c_hot["fg3a"])），比预期 $(_hh_fmt_num(c_hot["expected_makes"]; digits = 1)) 球多进 +$(_hh_fmt_num(c_hot["excess_makes"]; digits = 1)) 球（最长 $(c_hot["max_make_streak"]) 连中）；字母哥在 $(g_hot["game_date"]) 对阵 $(g_hot["opp_team_abbrev"]) 全场 $(g_hot["fgm"])/$(g_hot["fga"])（最长 $(g_hot["max_make_streak"]) 连中），多进 +$(_hh_fmt_num(g_hot["excess_makes"]; digits = 1)) 球。令人警醒的是：即使在",
            DOM.strong("没有任何 Zone 状态"),
            "、每球严格独立服从 ",
            tex("\\text{Bernoulli}(\\widehat{\\text{xFG}}_{t})"),
            " 的零假设下，库里打出这种级别爆发夜的概率为 $(_hh_fmt_pct(c_hot["prob_ge_obs"]; digits = 2))，字母哥为 $(_hh_fmt_pct(g_hot["prob_ge_obs"]; digits = 2))——也就是说，在一个大约 70 场的常规赛里，仅靠独立随机涨落，平均也大致预期会出现约 1 场这类高光爆发夜与 1 场对应的低谷夜（库里 $(c_cold["game_date"]) 对 $(c_cold["opp_team_abbrev"]) $(c_cold["fgm"])/$(c_cold["fga"])，纯随机概率 $(_hh_fmt_pct(c_cold["prob_le_obs"]; digits = 1))；字母哥 $(g_cold["game_date"]) 对 $(g_cold["opp_team_abbrev"]) $(g_cold["fgm"])/$(g_cold["fga"])，纯随机概率 $(_hh_fmt_pct(g_cold["prob_le_obs"]; digits = 1))，在整季尺度上并不罕见）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_curry_vs_giannis"]);
            number = "图 7",
            title = "库里 vs. 字母哥多维手感拆解与高产球星对照图谱",
            caption = "左图：两人连中 1 球后的原始差值、Heat Check 难度惩罚、净残差及两罚配对效应对比（字母哥两罚配对差达 $(_hh_fmt_pp(giannis["ft_pair_diff_pp"]; digits = 1))）。右图：全联盟高产得分手的 Heat Check 难度变化与单场波动度分布，绝大多数球星连中后出手变难且场间方差接近零。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_zone_timelines"]);
            number = "图 8",
            title = "库里与字母哥 $(ds["season_label"]) 赛季最高光爆发夜的逐球累计超额命中轨迹",
            caption = "实线（左轴）：逐球累计超额命中数 " *
                tex("\\sum (y_t - \\widehat{\\text{xFG}}_t)") *
                "；橙虚线（右轴）：两状态 HMM 后验状态概率 " *
                tex("P(\\text{Zone})") *
                "。两场代表性爆发比赛在纯独立投篮下均有约 1% 出现概率，且 HMM 始终未检测到稳态锁定式的 Zone 切换。",
        ),
    )

    star_rows = []
    for r in cases["league_stars"]
        push!(
            star_rows,
            [
                r["player_name"],
                _hh_fmt_int(r["fga"]),
                _hh_fmt_pct(r["fg_pct"]),
                _hh_fmt_pct(r["three_pt_rate"]),
                _hh_fmt_pct(r["ft_pct"]),
                _hh_fmt_pp(r["heat_check_k1_pp"]),
                _hh_fmt_pp(r["debiased_resid_k1_pp"]),
                _hh_fmt_num(r["sigma_game"]; digits = 3),
            ],
        )
    end
    sec6_tbl = data_table(
        ["球员", "FGA", "FG%", "3PT 占比", "FT%", "Heat Check ΔxFG", "净残差 k=1", "场间 σ"],
        star_rows;
        caption = "表 5：$(ds["season_label"]) 赛季高产球星（按 FGA 排序并含库里与字母哥）的出手结构、Heat Check 与单场波动率对比。",
    )

    sec7 = DOM.section(
        DOM.h2("7. 结论与方法论边界：为何业余球友仍会强烈感到“Zone”？"),
        DOM.p(
            "综合 $(ds["season_label"]) 赛季全联盟 $(_hh_fmt_int(ds["n_total_shots"])) 次逐球数据，我们可以给开头的问题一个明确而严谨的答案：",
            DOM.strong("极致的、动辄提升十几二十个百分点的“运动战超自然 Zone 状态”在本赛季 NBA 常规赛数据中并未得到统计支持"),
            "；一旦用仅基于出手前信息的 ",
            tex("\\widehat{\\text{xFG}}"),
            " 扣除出手难度并消除 Miller–Sanjurjo 选择偏差，联盟整体的运动战逐球序列几乎与条件独立伯努利过程不可区分，场间潜在方差也不显著。",
        ),
        DOM.p(
            "但这并不代表“手感”是一句纯粹的胡话。第一，",
            DOM.strong("在没有防守博弈的罚球线上，真实存在约 +1.6% 至 +2.2% 的短程顺延手感，以及显著的场间状态波动"),
            "（",
            tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits = 3)),\\; p $(_hh_fmt_pval_eq(od_ft["p_value"]))"),
            "）。第二，在运动战中，",
            DOM.strong("三分球命中后呈现出微弱的负残差（$(_hh_fmt_pp(sub_3p["prev_make_pp"]))，很可能与外线防守强度随射手起势而迅速收紧有关），而篮下进攻呈现 $(_hh_fmt_pp(sub_rim["prev_make_pp"])) 的小幅正动量"),
            "。第三，为什么我们平时在野球场或半职业比赛中会比 NBA 球员更强烈地感受到“进入 Zone”？主要有两个原因：其一，NBA 顶级防守者会用换防与夹击",
            DOM.strong("主动抹平"),
            "进攻手的真实手感红利（Heat Check 与防守加压抵消效应），而在防守松散的业余球场，没有高强度扑防去惩罚连进者的信心膨胀，心理自信、动作微调与空位红利更容易同向叠加；其二，即便没有任何状态起伏，纯随机过程本身就会频繁制造 4–5 连中，并在约 70 场的赛季中预期产生约 1 场级别的戏剧性爆发场次，而人类大脑天生擅长记住高光连击、忘却平庸序列。",
        ),
        callout_box(
            "方法论局限与后续扩展方向",
            [
                "1. 公开 ESPN Play-by-Play 数据包含投篮坐标、时间、分差与投篮动作，但不包含光流追踪级的“最近防守人距离”与“剩余进攻时间”，因此外线连中后防守人贴防加紧造成的难度上升，会被部分吸收进负的残差项中。",
                "2. 本研究聚焦 $(ds["season_label"]) 单个完整常规赛（$(_hh_fmt_int(ds["n_games"])) 场、$(_hh_fmt_int(ds["n_total_shots"])) 次出手）以保证时间一致与可复现速度；若未来接入光学追踪防守人距离数据或扩展至多个赛季，有望进一步把“防守人反应惩罚”与“纯神经肌肉热手”拆开。",
            ];
            kind = :caution,
        ),
    )

    return [hero, kpis, verdict, sec1, sec1_tbl, sec2, sec2_tbl, sec3, sec3_tbl, sec4, sec5, sec5_tbl, sec6, sec6_tbl, sec7]
end
