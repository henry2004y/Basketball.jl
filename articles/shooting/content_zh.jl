# Chinese (中文) prose, tables, and captions for Topic 1: NBA 投篮真的能练出来吗？

function _pos_zh(pos::AbstractString)
    pos == "Guard" && return "后卫"
    pos == "Forward" && return "前锋"
    pos == "Center" && return "中锋"
    return "未知"
end

function _model_name_zh(name::AbstractString)
    startswith(name, "M0:") && return "M0：零增长基线模型"
    startswith(name, "M1:") && return "M1：对数球龄效应模型"
    startswith(name, "M2: Quadratic") && return "M2：二次球龄曲线模型"
    startswith(name, "M2: Random") && return "M2：个体随机斜率模型"
    startswith(name, "M3:") && return "M3：个体随机斜率模型"
    return name
end

function shooting_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    diag = res["diagnostics"]
    ft = res["ft_models"]
    tp = res["tp_models"]

    ft_slope = _find_fe(ft["random_slope_fe"], "log_exp")
    ft_olre_slope = _find_fe(ft["olre_fe"], "log_exp")
    ft_re = ft["random_slope_re"]
    ft_g5 = _find_gain(ft["gains"], 75.0, 5)
    ft_g8 = _find_gain(ft["gains"], 75.0, 8)
    ft_g8_65 = _find_gain(ft["gains"], 65.0, 8)
    ft_g8_85 = _find_gain(ft["gains"], 85.0, 8)

    tp_slope = _find_fe(tp["random_slope_fe"], "log_exp")
    tp_vol_slope = _find_fe(tp["volume_fe"], "log_exp")
    tp_g8 = _find_gain(tp["gains"], 35.0, 8)
    par_slope = _find_fe(tp["three_par_fe"], "log_exp")
    par_g8 = _find_gain(tp["three_par_gains"], 25.0, 8)

    age_logexp = _find_fe(ft["age_experience_fe"], "log_exp")
    age_lin = _find_fe(ft["age_experience_fe"], "age_c")
    age_sq = _find_fe(ft["age_experience_fe"], "age_sq")
    entry_age = _find_fe(ft["age_experience_fe"], "entry_age_c")

    p_ft_1_5 = diag["paired_ft_1_5"]
    p_ft_1_8 = diag["paired_ft_1_8"]
    p_3p_1_5 = diag["paired_3p_1_5"]

    hero = DOM.section(
        DOM.span("专题一 · 投篮技术演进"; class = "topic-badge"),
        DOM.h1(
            "NBA 投篮真的能练出来吗？基于 $(ds["season_min"] - 1)–$(ds["season_max"]) 纵向混合效应模型的科学复盘";
            class = "article-title",
        ),
        DOM.p(
            "十年前我在虎扑（HoopChina）写过一篇文章，试图通过职业生涯不同年份的罚球命中率变化，探讨投篮究竟是天赋还是可以靠训练提升的技术。十年后的今天，虎扑的老帖子随着数据库更迭早已不知在何处，但借助近 $(ds["n_seasons"]) 个赛季的 NBA 完整数据，我们可以借助纵向二项广义线性混合效应模型（Binomial GLMM），系统控制幸存者偏差、小样本抽样噪声、时代漂移与生理年龄等混杂因素，从而得出更严谨的实证估计。";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("时间跨度：$(ds["season_min"] - 1)–$(ds["season_max"])（共 $(ds["n_seasons"]) 个赛季）"),
            DOM.span("样本规模：$(_fmt_int(ds["n_players"])) 名球员 · $(_fmt_int(ds["n_rows"])) 个球员赛季"),
            DOM.span("核心方法：纵向 Binomial GLMM（MixedModels.jl）");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "建模罚球总出手数",
                value = _fmt_int(ds["total_fta"]),
                note = "覆盖 $(ds["n_seasons"]) 个赛季、$(_fmt_int(ds["ft_panel_players"])) 名 NBA 球员",
            ),
            (
                label = "模型估计罚球提升（第1→8年）",
                value = isnothing(ft_g8) ? "—" : _fmt_delta_pct(ft_g8["delta_pp"]; digits = 2),
                note = isnothing(ft_g8) ? "" : "以新秀年 75% 基准（95% CI：$(_fmt_delta_pct(ft_g8["ci_lower_pp"]; digits = 2)) 至 $(_fmt_delta_pct(ft_g8["ci_upper_pp"]; digits = 2))）",
            ),
            (
                label = "截面均值表面涨幅",
                value = _fmt_delta_pct(diag["naive_ft_jump_pp"]; digits = 2),
                note = "第 1→10 年汇总涨幅（混杂了进步、时代与筛选效应）",
            ),
            (
                label = "模型估计三分提升（第1→8年）",
                value = isnothing(tp_g8) ? "—" : _fmt_delta_pct(tp_g8["delta_pp"]; digits = 2),
                note = "以新秀年 35% 基准（已控制赛季时代与出手量）",
            ),
        ]
    )

    verdict = callout_box(
        "核心结论：投篮确实能练出来，但进步集中于生涯早期，且个体差异极大",
        [
            "在剔除幸存者偏差与联盟时代漂移后，NBA 球员的罚球命中率在职业生涯中呈现高度显著的个体内增长：随机斜率二项混合效应模型估计的对数球龄斜率为 $(tex("\\hat{\\beta}_1 = $(_fmt_num(ft_slope["estimate"]))"))（$(tex("\\mathrm{SE} = $(_fmt_num(ft_slope["se"])),\\; p $(_fmt_pval_eq(ft_slope["p_value"]))"))）。对于一名新秀年罚球 75% 的典型球员，这意味着第 5 年预期提升 $(_fmt_delta_pct(ft_g5["delta_pp"]))，第 8 年预期提升 $(_fmt_delta_pct(ft_g8["delta_pp"]))——进步真实存在，但幅度比截面汇总曲线更温和。",
            "更关键的是，投篮进步呈典型的“边际收益递减”对数曲线，主要发生在进入联盟的前 3–5 年，同时存在显著的个体差异性（个体随机斜率标准差 $(tex("\\hat{\\sigma}_{\\text{slope}} = $(_fmt_num(ft_re["sigma_slope"]))"))）。新秀基线水平与生涯斜率之间的潜变量相关系数为 $(tex("\\hat{\\rho} = $(_fmt_num(ft_re["rho_intercept_slope"]))"))，说明即便在模型层面控制了二项抽样噪声带来的均值回归效应，起点较低的球员依然往往拥有更大的技术提升空间。",
        ];
        kind = :verdict,
    )

    sec1 = [
        DOM.h2("一、重访十年前的虎扑之问"),
        DOM.p(
            "无论是球迷讨论还是球队管理层选秀评估，“投篮到底能不能练出来”都是篮球世界最经典的争议之一。一个没有投射的前锋新秀，进入联盟后真能开发出稳定三分吗？一名罚球糟糕的中锋，靠休赛期苦练究竟能改观多少？十年前，我在虎扑用了一个直观而经典的思路：以罚球命中率（FT%）作为“纯投篮技术”的代理指标，按职业生涯年份计算平均命中率。因为罚球是篮球场上最接近受控实验的场景：投篮距离固定为 15 英尺、无防守干扰，且篮筐规格与基本条件高度一致。",
        ),
        DOM.p(
            "然而，直接按球龄画平均命中率曲线，会把五种截然不同的统计效应混为一谈：（1）幸存者偏差：留存更久的球员群体结构可能随球龄变化；（2）二项抽样噪声：单季 40 次罚球与 400 次罚球的信息量天差地别；（3）时代漂移：2025 年的联盟整体投篮环境与 1997 年并不相同；（4）职业训练经验与生理年龄老化的耦合；（5）三分球中的出手结构（产效权衡）变化。要给出科学答案，必须用现代纵向统计模型逐一拆解。",
        ),
    ]

    sec2 = [
        DOM.h2("二、数据样本与纵向 Binomial GLMM 模型框架"),
        DOM.p(
            "借助 Basketball Reference网站的数据，我们整理了 $(ds["season_min"] - 1)–$(ds["season_min"]) 至 $(ds["season_max"] - 1)–$(ds["season_max"]) 共 $(ds["n_seasons"]) 个 NBA 常规赛季的 $(_fmt_int(ds["n_rows"])) 条球员赛季记录，覆盖 $(_fmt_int(ds["n_players"])) 名球员、累计 $(_fmt_int(ds["total_fta"])) 次罚球出手与 $(_fmt_int(ds["total_fg3a"])) 次三分出手。我们不把单季命中率当作等权重高斯变量处理，而是直接对球员 $(tex("i")) 在赛季 $(tex("t")) 的实际命中数 $(tex("k_{it}")) 与出手数 $(tex("n_{it}")) 建立纵向二项广义线性混合效应模型：",
        ),
        tex_block(
            "\\begin{aligned}\n" *
                "k_{it} \\mid \\mathbf{b}_i &\\sim \\operatorname{Binomial}(n_{it},\\, p_{it}) \\\\[6pt]\n" *
                "\\operatorname{logit}(p_{it}) &= \\underbrace{\\beta_0}_{\\text{全联盟基准}} + \\underbrace{\\beta_1 \\ln(E_{it})}_{\\text{平均球龄进步曲线}} + \\underbrace{\\gamma_t}_{\\text{赛季时代效应}} + \\underbrace{b_{0i}}_{\\text{球员个体起点}} + \\underbrace{b_{1i} \\ln(E_{it})}_{\\text{球员个体成长差异}}\n" *
                "\\end{aligned}",
        ),
        DOM.p(
            "其中 $(tex("E_{it} \\in \\{1, 2, \\dots, 15\\}")) 表示球员第 $(tex("E_{it}")) 个 NBA 赛季（球龄），个体随机效应向量 $(tex("\\mathbf{b}_i = (b_{0i}, b_{1i})^{\\top} \\sim \\mathcal{N}(\\mathbf{0}, \\boldsymbol{\\Sigma})"))。",
        ),
        callout_box(
            "方法简介：什么是二项广义线性混合效应模型（Binomial GLMM）？",
            [
                "这个数学方法可以拆成三个非常直观的部分：",
                "① 二项分布（Binomial）：为什么不直接用普通回归去拟合单季命中率？因为命中率不仅被锁在 0% 到 100% 之间，而且不同赛季的出手次数差异很大——10 中 7（70%）和 500 中 350（70%）的统计含金量完全不同。二项模型将每次罚球近似视为一次“进或不进”的独立试验，自然依据出手次数 $(tex("n_{it}")) 对各赛季赋予相应权重，出手越多、话语权越重，无需粗暴丢弃小样本赛季。",
                "② 广义线性与对数几率（Generalized Linear / logit）：由于命中率 $(tex("p_{it}")) 不能超过 100%，模型先用对数几率变换 $(tex("\\operatorname{logit}(p) = \\ln\\!\\left(\\frac{p}{1-p}\\right)")) 把概率映射到实数轴，在该尺度上线性叠加球龄与时代效应，最后再转换回百分比。这天然刻画了现实中的“天花板效应”——从 65% 练到 70% 比从 85% 练到 90% 更容易。",
                "③ 混合效应（Mixed Effects = 固定效应 + 随机效应）：固定效应刻画全联盟的共同规律，包括随球龄对数增长的平均进步趋势 $(tex("\\beta_1 \\ln(E_{it})")) 以及每个赛季的整体大环境 $(tex("\\gamma_t"))；随机效应则允许每位球员拥有自己的个体起点 $(tex("b_{0i}")) 和专属成长斜率 $(tex("b_{1i}"))。因为模型始终衡量的是每位球员相对于“他自己起点”的纵向变化，能够在很大程度上避免将不同生涯长度群体间的结构差异误判为个人投篮进步。",
            ];
            kind = :insight,
        ),
    ]

    sec3 = [
        DOM.h2("三、检验干扰因素之一：幸存者偏差有多大？"),
        DOM.p(
            "如果只看全联盟截面汇总，NBA 球员第 1 年的平均罚球命中率为 $(_fmt_pct(diag["naive_y1_ft"]))，到第 10 年上升至 $(_fmt_pct(diag["naive_y10_ft"]))，表面涨幅为 $(_fmt_delta_pct(diag["naive_ft_jump_pp"]))。在很多讨论中，人们常怀疑这种上升纯粹来自“幸存者偏差”——也就是差射手早早被淘汰，留下的都是原本就准的老将。",
        ),
        DOM.p(
            "图 1 右栏（Panel B）用真实数据检验了这个假设，结果比直觉更有意思：按球员在样本期内的生涯总长度分层后，生涯 1–3 年（$(_fmt_pct(diag["y1_short_career_ft"]))）、4–7 年（$(_fmt_pct(get(diag, "y1_mid_career_ft", nothing)))）、8–11 年（$(_fmt_pct(get(diag, "y1_vet_career_ft", nothing)))）与 12 年以上（$(_fmt_pct(diag["y1_long_career_ft"]))）四个群体在",
            DOM.strong("新秀第 1 年的加权罚球命中率其实相差无几"),
            "（12+ 年组与 1–3 年组仅相差约 0.5%，反倒是 8–11 年组起点略高；部分原因在于 2022–2024 届新秀因尚未打满四年而被右删失归入 1–3 年组，而近年新秀整体罚球基线本就偏高）。这说明",
            DOM.strong("单靠新秀年罚球准度并不能解释谁会被提前淘汰"),
            "。",
        ),
        DOM.p(
            "但图 1 右栏同时揭示了两个非常关键的事实：第一，在",
            DOM.strong("每一个持续留队的寿命分组内部"),
            "（4–7 年、8–11 年、12+ 年），曲线在进入联盟后都依然陡峭攀升了 3% 到 5%，说明大部分涨幅确实是球员自身练出来的；第二，第 2 年以后，长青组（12+ 年）的拉升斜率明显高于 1–3 年组——说明“能否在进入联盟后持续进步”本身也与职业寿命存在动态筛选。因此，我们依然不能只看截面汇总，而必须追踪同一批球员的前后变化。",
        ),
        figure_block(
            joinpath(fig_dir, "fig1_survivorship_ft.svg");
            number = "图 1",
            title = "NBA 罚球命中率截面曲线与生涯寿命分层检验",
            caption = "左图（Panel A）为按球龄汇总的截面罚球命中率曲线；右图（Panel B）按生涯长度分层，显示各组新秀第 1 年起点差距很小，但在每个留队分组内部，命中率都在进入联盟后持续攀升。",
        ),
        DOM.p(
            "为消除跨球龄截面样本构成变化带来的混杂，我们进一步追踪在两个球龄节点均至少出手 $(tex("n \\ge 50")) 次的同一批球员，计算配对前后差值：",
        ),
        data_table(
            [
                "指标与对比区间",
                "配对球员数",
                "早期均值",
                "后期均值",
                "配对均值差 $(tex("\\Delta"))",
                "逆方差加权 $(tex("\\Delta \\pm \\mathrm{SE}"))",
                "$(tex("p")) 值",
                "进步占比",
            ],
            [
                [
                    "罚球 FT%：第 1 年 → 第 5 年",
                    _fmt_int(p_ft_1_5["n_players"]),
                    _fmt_pct(p_ft_1_5["mean_early"]),
                    _fmt_pct(p_ft_1_5["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_ft_1_5["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_ft_1_5["ivw_delta"]))) (±$(round(100.0 * Float64(p_ft_1_5["ivw_se"]); digits = 2))%)",
                    _fmt_pval(p_ft_1_5["p_value"]),
                    _fmt_pct(p_ft_1_5["frac_improved"]),
                ],
                [
                    "罚球 FT%：第 1 年 → 第 8 年",
                    _fmt_int(p_ft_1_8["n_players"]),
                    _fmt_pct(p_ft_1_8["mean_early"]),
                    _fmt_pct(p_ft_1_8["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_ft_1_8["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_ft_1_8["ivw_delta"]))) (±$(round(100.0 * Float64(p_ft_1_8["ivw_se"]); digits = 2))%)",
                    _fmt_pval(p_ft_1_8["p_value"]),
                    _fmt_pct(p_ft_1_8["frac_improved"]),
                ],
                [
                    "三分 3P%：第 1 年 → 第 5 年",
                    _fmt_int(p_3p_1_5["n_players"]),
                    _fmt_pct(p_3p_1_5["mean_early"]),
                    _fmt_pct(p_3p_1_5["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_3p_1_5["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_3p_1_5["ivw_delta"]))) (±$(round(100.0 * Float64(p_3p_1_5["ivw_se"]); digits = 2))%)",
                    _fmt_pval(p_3p_1_5["p_value"]),
                    _fmt_pct(p_3p_1_5["frac_improved"]),
                ],
            ];
            caption = "表 1：同批球员配对前后对比（两端均至少 50 次出手）。即使严格锁定同一批球员，自身的命中率仍显著上升。",
        ),
    ]

    sec4 = [
        DOM.h2("四、检验干扰因素之二：近三十年联盟时代变化"),
        DOM.p(
            "观察图 2 可以发现一个极具启发性的历史事实：在 $(ds["season_min"] - 1)–$(ds["season_max"]) 这近三十年里，NBA 联盟整体的",
            DOM.strong("三分命中率整体基本保持平稳"),
            "（从 $(_fmt_pct(diag["era_start_3p"])) 到 $(_fmt_pct(diag["era_end_3p"]))，长期稳定在 35%–36% 区间），联盟",
            DOM.strong("罚球命中率也仅呈温和缓升"),
            "（从 $(_fmt_pct(diag["era_start_ft"])) 升至 $(_fmt_pct(diag["era_end_ft"]))）；真正发生显著结构变化的，是",
            DOM.strong("三分出手占比"),
            "（$(tex("\\mathrm{3PAr} = \\mathrm{3PA} / \\mathrm{FGA}"))）从 $(_fmt_pct(diag["era_start_3par"])) 直接翻倍至 $(_fmt_pct(diag["era_end_3par"]))。",
        ),
        DOM.p(
            "换言之，全联盟在三分产量翻倍的同时稳住了命中率，而罚球命中率也存在约 +4% 的跨年代缓慢抬升。如果在纵向模型中不加入每个赛季的独立基准控制项 $(tex("\\gamma_t"))，就会把联盟整体罚球基准的缓慢漂移以及空间化浪潮的红利，错误地算成球员个人随球龄增长的进步。",
        ),
        figure_block(
            joinpath(fig_dir, "fig2_era_drift.svg");
            number = "图 2",
            title = "近三十年 NBA 联盟整体命中率与三分出手占比趋势",
            caption = "样本期内联盟整体 3P% 几乎持平（约 36%）、FT% 温和缓升（73.8% → 78.0%），而三分出手占比 3PAr 翻倍（21.2% → 42.1%）。因此后续纵向模型均加入赛季固定效应 $(tex("\\gamma_t")) 以隔离时代背景。",
        ),
    ]

    ft_cmp_rows = [
        [
                _model_name_zh(r["model"]),
                string(r["dof"]),
                _fmt_num(r["loglik"]; digits = 1),
                _fmt_num(r["aic"]; digits = 1),
                _fmt_num(r["delta_aic"]; digits = 1),
                _fmt_num(r["dispersion"]; digits = 2),
                _fmt_pval(r["lrt_p_vs_base"]),
            ] for r in ft["comparison"]
    ]

    sec5 = [
        DOM.h2("五、受控实验室检验：罚球命中率的纵向 Binomial GLMM"),
        DOM.p(
            "为了科学检验“罚球到底能不能随球龄进步，以及不同球员进步速度是否相同”，我们在 $(_fmt_int(ds["ft_panel_rows"])) 个有效罚球球员赛季上，从简到繁依次拟合了四个相互嵌套的对比模型（四者均已控制赛季时代效应 $(tex("\\gamma_t")) 与球员个人起点 $(tex("b_{0i}"))）：",
        ),
        callout_box(
            "四个模型分别在检验什么问题？",
            [
                "• M0（零增长基线模型）：假设“投篮完全练不出来”——球龄效应强制为 0，每位球员的真实水平终生不变，只受赛季大环境波动。它充当被检验的“反方靶子”。",
                "• M1（对数球龄效应模型）：在 M0 基础上加入全联盟统一的“前快后缓”对数进步曲线 $(tex("\\beta_1 \\ln(E_{it})"))，检验“平均而言球员是不是越打越准”。",
                "• M2（二次球龄曲线模型）：改用抛物线 $(tex("\\beta_1 (E_{it}-1) + \\beta_2 (E_{it}-1)^2"))，用来和 M1 对决，检验罚球是不是在生涯中后期会像爆发力一样明显下滑。",
                "• M3（个体随机斜率模型）：在 M1 基础上放开限制，允许每位球员拥有各自不同的进步速度 $(tex("b_{1i}"))，检验“大家是齐步走，还是有人突飞猛进、有人原地踏步”。",
            ];
            kind = :insight,
        ),
        data_table(
            ["模型设定", "自由度 df", "对数似然 $(tex("\\ell"))", "AIC", "$(tex("\\Delta\\mathrm{AIC}"))", "过度离散 $(tex("\\phi"))", "似然比 $(tex("p"))（对比 M0）"],
            ft_cmp_rows;
            caption = "表 2：NBA 罚球命中率（FT%）四个嵌套 Binomial GLMM 对比。M3（个体随机斜率模型）在拟合优度与信息准则上明显优于其余三个模型。",
        ),
        callout_box(
            "如何读懂表 2 中的统计指标？",
            [
                "• 自由度（df）：模型使用的可调节参数个数，数值越大表示模型越复杂。",
                "• 对数似然（$(tex("\\ell"))）：衡量模型预测与 164 万次真实罚球结果的吻合程度，数值越大越好（负数越接近 0 越佳）。",
                "• AIC 与 $(tex("\\Delta\\mathrm{AIC}"))：综合“拟合好不好”与“参数是否太复杂”的平衡打分，AIC 越小越好；$(tex("\\Delta\\mathrm{AIC} = 0")) 代表表格中拟合最佳的模型（通常相差超过 10 即表明模型拟合存在明显差异，在本研究大样本下 M3 的 AIC 显著低于 M0）。",
                "• 过度离散（$(tex("\\phi"))）：衡量单季真实波动是否超过纯“抛硬币”二项随机误差。理想值为 1.0；此处约 $(_fmt_num(ft["random_slope_dispersion"]; digits = 2))，说明伤病、手感起伏与角色变化带来了轻度额外波动。",
                "• 似然比 $(tex("p")) 值（LRT $(tex("p"))）：把当前模型与“零增长基线 M0”直接做统计检验。$(tex("p < 0.0001")) 意味着：如果投篮真的练不出来，几乎不可能靠随机巧合观测到如此巨大的拟合提升。",
            ];
            kind = :insight,
        ),
        callout_box(
            "稳健性检验：剔除额外赛季波动后，结论依然成立吗？",
            [
                "既然表 2 显示真实赛季存在轻度超二项波动（$(tex("\\hat{\\phi} = $(_fmt_num(ft["random_slope_dispersion"]; digits = 2))"))），统计上必须检查这是否会虚高显著性。我们在模型中额外加入赛季观测级随机效应 $(tex("\\varepsilon_{it} \\sim \\mathcal{N}(0, \\sigma_\\varepsilon^2)")) 后，离散度降至 $(tex("\\hat{\\phi} = $(_fmt_num(ft["olre_dispersion"]; digits = 2))"))，而对数球龄进步斜率依然高度显著且几乎不变：$(tex("\\hat{\\beta}_1 = $(_fmt_num(ft_olre_slope["estimate"]))"))（$(tex("\\mathrm{SE} = $(_fmt_num(ft_olre_slope["se"])),\\; p $(_fmt_pval_eq(ft_olre_slope["p_value"]))"))）。可见，在考虑赛季层面的过度离散后，罚球命中率随球龄上升的统计结论依然稳健。",
            ];
            kind = :caution,
        ),
        DOM.p(
            "为了把抽象的对数几率斜率还原为直观的命中率变化，图 3 展示了模型推演出的个体内罚球成长曲线。需要特别说明的是：图中的三条线并不是把全联盟球员按新秀表现硬切成了三组，而是使用同一个全局混合效应模型，分别假设三位代表性的新秀起点——偏弱射手（新秀年 65%）、联盟平均射手（新秀年 75%）和精英射手（新秀年 85%）——代入完全相同的联盟平均进步曲线 $(tex("\\hat{\\beta}_1 \\ln(E_{it})")) 后，映射回命中率尺度的预期轨迹。之所以展示三个不同起点，是因为在 $(tex("\\operatorname{logit}")) 非线性变换下，相同的技术增量对接近 100% 天花板的高起点射手带来的百分比增幅会自然收窄（到第 8 年，65% 新秀预期提升 $(_fmt_delta_pct(ft_g8_65["delta_pp"]))，75% 新秀预期提升 $(_fmt_delta_pct(ft_g8["delta_pp"]))，85% 新秀预期提升 $(_fmt_delta_pct(ft_g8_85["delta_pp"]))）。图中叠加的深色散点来自不预设曲线形状的“逐年独立因子模型”（锚定在 75% 起点），高度贴合光滑的对数成长曲线。",
        ),
        figure_block(
            joinpath(fig_dir, "fig3_aging_ft.svg");
            number = "图 3",
            title = "基于全局模型推演的三种典型新秀起点罚球成长轨迹",
            caption = "三条实线并非分组统计，而是同一个随机斜率 Binomial GLMM 对 65%、75% 与 85% 三种假设新秀起点的预测轨迹（阴影为 95% 置信带）；深色散点为锚定在 75% 起点的逐年非参数模型估计，验证了前快后缓的对数成长形态。",
        ),
        DOM.h3("职业球龄 vs. 生理年龄：究竟是练出来的，还是长大了？"),
        DOM.p(
            "由于 NBA 新秀入行年龄跨度在 18 到 24 岁之间（一年级天才与大四成熟即战力并存），我们可以在同一模型中同时拆解职业球龄 $(tex("E_{it}"))、生理年龄 $(tex("A_{it}")) 与入行年龄 $(tex("A_{i0}"))：",
        ),
        tex_block(
            "\\operatorname{logit}(p_{it}) = \\beta_0 + \\beta_{\\text{exp}} \\ln(E_{it}) + \\beta_{\\text{age}} (A_{it} - 25) + \\beta_{\\text{age}^2} (A_{it} - 25)^2 + \\beta_{\\text{entry}} (A_{i0} - 21) + \\gamma_t + b_{0i}",
        ),
        DOM.p(
            "结果显示，在控制生理年龄后，职业球龄仍保持显著正向贡献（$(tex("\\hat{\\beta}_{\\text{exp}} = $(_fmt_num(age_logexp["estimate"])),\\; p $(_fmt_pval_eq(age_logexp["p_value"]))"))），而生理年龄呈平缓凹形（$(tex("\\hat{\\beta}_{\\text{age}} = $(_fmt_num(age_lin["estimate"])),\\; \\hat{\\beta}_{\\text{age}^2} = $(_fmt_num(age_sq["estimate"]; digits = 5))"))；入行年龄 $(tex("\\hat{\\beta}_{\\text{entry}} = $(_fmt_num(entry_age["estimate"])),\\; p $(_fmt_pval_eq(entry_age["p_value"]))"))）。换言之，与职业球龄同步积累的 NBA 赛场适应、系统化投篮训练与教练指导等因素，更可能是生涯早期命中率提升的主要驱动；同时与身体爆发力不同，纯罚球表现进入 30 岁后未呈现明显衰退。",
        ),
    ]

    top_ft_rows = [
        [
                string(idx),
                r["player_name"],
                _pos_zh(r["position_group"]),
                string(r["rookie_season"]),
                _fmt_int(r["total_attempts"]),
                _fmt_pct(r["implied_y1_pct"]),
                _fmt_pct(r["implied_cmp_pct"]),
                _fmt_delta_pct(r["implied_gain_pp"]; digits = 1),
            ] for (idx, r) in enumerate(ft["top_improvers"])
    ]

    sec6 = [
        DOM.h2("六、谁真正练出来了？个体差异性与代表案例"),
        DOM.p(
            "“75% 新秀到第 8 年平均提升 $(_fmt_delta_pct(ft_g8["delta_pp"]))”只是全联盟的平均规律，背后隐藏着巨大的个体分化。要给具体球员排出靠谱的“真实生涯进步榜”，不能直接拿原始首年和第八年命中率相减——因为小样本运气很容易制造假象。为此，我们使用随机斜率模型给出的经验贝叶斯估计（Empirical Bayes / BLUP）。",
        ),
        callout_box(
            "方法简介：什么是经验贝叶斯（Empirical Bayes）？",
            [
                "假设一名球员新秀年只罚了 20 个球（命中 50%），第三年罚了 25 个球（命中 84%）。如果直接做减法，他看起来暴涨了 +34%，但这几乎全是小样本波动，而不是练成了神射手。",
                "经验贝叶斯的思想非常直观：它为每位球员的真实进步斜率同时结合两份证据——① 先从全联盟 $(_fmt_int(ds["ft_panel_players"])) 名球员的数据中统计出整体分布规律（这就是“经验”二字的由来：先验分布不是拍脑袋猜的，而是直接从海量球员数据中学出来的）；② 该球员自己每个赛季的真实命中数与出手量。",
                "由此产生“智能收缩（Shrinkage）”效果：如果某球员生涯出手很少、样本噪声大，模型会自动把他的进步估计向联盟均值拉回，避免被单季运气带偏；如果某球员打了八到十年、累计罚球数千次（例如布兰登·英格拉姆（Brandon Ingram）的 2,429 次或安德烈·德拉蒙德（Andre Drummond）的 3,696 次），充分的个人数据会主导估计结果。这样筛出来的进步榜，才能真正反映长期、扎实的技术蜕变。",
            ];
            kind = :insight,
        ),
        DOM.p(
            "更有意思的是“起点高低”与“进步快慢”之间的关系。在随机斜率模型中，我们直接估计了球员个体起点 $(tex("b_{0i}")) 与个体成长斜率 $(tex("b_{1i}")) 之间的相关系数：$(tex("\\hat{\\rho} = \\operatorname{Corr}(b_{0i},\\, b_{1i}) = $(_fmt_num(ft_re["rho_intercept_slope"]))"))。为什么这是一个负数？因为相关系数为负代表两个量呈反向变动关系——新秀起点 $(tex("b_{0i}")) 越低（数值越小甚至为负），对应的生涯成长斜率 $(tex("b_{1i}")) 往往越高（进步更快）；反之，一进联盟就已经具备 85% 以上水准的高起点射手，进一步拔高斜率的空间相对更小。在图 5 右栏（Panel B）中，这直观体现为整体散点云从左上向右下缓缓倾斜的分布形态。",
        ),
        DOM.p(
            "需要强调的是，如果直接把原始新秀年命中率和原始“后期减前期差值”算相关性，也会因为新秀年偶然投铁、随后回归正常（均值回归）而出现虚假负相关；而 Binomial GLMM 在显式建模二项抽样误差后仍得到 $(tex("\\hat{\\rho} = $(_fmt_num(ft_re["rho_intercept_slope"]))"))，这一结果支持“低起点球员在潜在技术层面往往具备更大提升空间”的判断。再叠加上 $(tex("\\operatorname{logit}")) 变换本身的非线性天花板效应，换算到命中率百分比尺度后，新秀年 65% 的球员到第 8 年平均可提升 $(_fmt_delta_pct(ft_g8_65["delta_pp"]))，而新秀年 85% 的精英射手平均涨幅为 $(_fmt_delta_pct(ft_g8_85["delta_pp"]))。",
        ),
        figure_block(
            joinpath(fig_dir, "fig5_heterogeneity_ft.svg");
            number = "图 5",
            title = "球员生涯罚球进步幅度分布与起点—斜率关系",
            caption = "左图（Panel A）为大样本球员第 1→8 年经验贝叶斯收缩涨幅分布；右图（Panel B）展示新秀起点与生涯净提升的关系，按后卫（Guard）、前锋（Forward）与中锋（Center）分色并标注代表性进步球员。",
        ),
        data_table(
            ["排名", "球员", "位置", "新秀年", "生涯总 FTA", "估测第1年 FT%", "估测第8年 FT%", "收缩净提升"],
            top_ft_rows;
            caption = "表 3：基于经验贝叶斯随机斜率模型评出的 NBA 生涯罚球进步榜（剔除低出手小样本干扰）。",
        ),
        DOM.p(
            "为了让模型拟合曲线更直观，图 6 选取了九位不同时代与技术类型的传奇球星——斯蒂芬·库里（Stephen Curry）、勒布朗·詹姆斯（LeBron James）、凯文·杜兰特（Kevin Durant）、特雷西·麦克格雷迪（Tracy McGrady）、科比·布莱恩特（Kobe Bryant）、科怀·伦纳德（Kawhi Leonard）、沙奎尔·奥尼尔（Shaquille O'Neal）、阿伦·艾弗森（Allen Iverson）与姚明（Yao Ming）——对比他们原始的单季罚球表现与 GLMM 拟合曲线。一张图就能看出全联盟的丰富光谱：像库里、杜兰特、科比这样顶尖射手仍在高位稳步精进；伦纳德、艾弗森与姚明实现了跨越档位的显著跃升；詹姆斯二十余年几乎保持一条平稳水平线；而奥尼尔则呈现出向下的退步曲线。",
        ),
        figure_block(
            joinpath(fig_dir, "fig6_player_trajectories_ft.svg");
            number = "图 6",
            title = "九位 NBA 传奇球星：原始单季罚球 vs. GLMM 拟合技术曲线（1996–2025）",
            caption = "散点为原始单季罚球命中率（气泡面积反映罚球出手数，误差棒为 $(tex("\\pm 1")) 二项标准误），红线为随机斜率 GLMM 拟合的个体潜在技术曲线。",
        ),
    ]

    top_3p_rows = [
        [
                string(idx),
                r["player_name"],
                _pos_zh(r["position_group"]),
                string(r["rookie_season"]),
                _fmt_int(r["total_attempts"]),
                _fmt_pct(r["implied_y1_pct"]),
                _fmt_pct(r["implied_cmp_pct"]),
                _fmt_delta_pct(r["implied_gain_pp"]; digits = 1),
            ] for (idx, r) in enumerate(tp["top_improvers"])
    ]

    sec7 = [
        DOM.h2("七、走出罚球线：三分准度、时代浪潮与位置差异"),
        DOM.p(
            "如果说罚球检验的是静态力学，三分球检验的则是高压防守、移动节奏与出手产量的综合博弈。在 $(_fmt_int(ds["tp_panel_rows"])) 个有效三分球员赛季中，纵向随机斜率 GLMM 同样发现了高度显著的个体内准度增长（$(tex("\\hat{\\beta}_1 = $(_fmt_num(tp_slope["estimate"])),\\; \\mathrm{SE} = $(_fmt_num(tp_slope["se"])),\\; p $(_fmt_pval_eq(tp_slope["p_value"]))"))），一名新秀年 35% 的射手到第 8 年预期提升 $(_fmt_delta_pct(tp_g8["delta_pp"]))。",
        ),
        DOM.p(
            "而对三分出手占比（$(tex("\\mathrm{3PAr}"))）的纵向拆解则给出了一个颇具反差感的发现：虽然图 2 显示全联盟的 $(tex("\\mathrm{3PAr}")) 在三十年间翻倍（21.2% → 42.1%），但一旦通过赛季固定效应 $(tex("\\gamma_t")) 剥离整个联盟的时代浪潮，",
            DOM.strong("单个球员相对于当季联盟平均的个人三分占比几乎是平的，甚至略微偏负且在统计上不显著"),
            "（$(tex("\\hat{\\beta}_1 = $(_fmt_num(par_slope["estimate"])),\\; p $(_fmt_pval_eq(par_slope["p_value"]))"))；新秀年 25% 三分占比到第 8 年变化仅为 $(_fmt_delta_pct(par_g8["delta_pp"]; digits = 1))）。这说明三分占比翻倍本质上是",
            DOM.strong("全联盟跨年代的战术潮流"),
            "（新秀和老将跟着时代一起多投三分），而非单一球员随年龄老化自然形成的轨迹（核心球星随着球权增加，有时还会开发更多中距离与篮下造杀伤，从而略微稀释个人三分占比）。",
        ),
        DOM.p(
            "更重要的是，当我们在三分命中率模型中同时控制球员单季三分出手量 $(tex("\\ln(1 + \\mathrm{3PA}_{it})")) 与 $(tex("\\mathrm{3PAr}_{it}")) 后，球龄对三分准度的正向效应依然高度显著（$(tex("\\hat{\\beta}_1 = $(_fmt_num(tp_vol_slope["estimate"])),\\; p $(_fmt_pval_eq(tp_vol_slope["p_value"]))"))）——也就是说，剔除了时代浪潮和出手结构变化之后，职业球员的三分命中率本身确实在随经验扎实提升。",
        ),
        figure_block(
            joinpath(fig_dir, "fig4_aging_3p.svg");
            number = "图 4",
            title = "基于全局模型推演的三种典型新秀起点三分成长轨迹",
            caption = "与图 3 相同，三条实线并非分组统计，而是同一个三分 Binomial GLMM 对 30%、35% 与 40% 三种假设新秀起点的预测曲线（阴影为 95% 置信带），叠加锚定在 35% 起点的逐年非参数因子估计。",
        ),
        figure_block(
            joinpath(fig_dir, "fig7_position_comparison.svg");
            number = "图 7",
            title = "后卫、前锋与中锋：不同位置的投篮成长对比",
            caption = "位置交互项 Binomial GLMM 揭示后卫（Guard）、前锋（Forward）与中锋（Center）在罚球（Panel A）与三分（Panel B）上的基线落差与成长轨迹。",
        ),
        data_table(
            ["排名", "球员", "位置", "新秀年", "生涯总 3PA", "估测第1年 3P%", "估测第8年 3P%", "收缩净提升"],
            top_3p_rows;
            caption = "表 4：基于经验贝叶斯随机斜率模型评出的 NBA 生涯三分进步榜。",
        ),
    ]

    cs = get(res, "case_studies", Dict())
    cs_players = get(cs, "players", Any[])
    lopez = get(cs, "lopez_split", Dict())
    cs_rows = [
        [
                r["group"] == "improver" ? "逆袭代表" : "分布末端",
                r["player_name"],
                _pos_zh(r["position_group"]),
                _fmt_int(r["total_fta"]),
                "$(_fmt_pct(r["early3_ft"])) → $(_fmt_pct(r["late3_ft"]))",
                "$(_fmt_pct(r["early3_3p"])) ($(_fmt_int(r["early3_3pa"]))) → $(_fmt_pct(r["late3_3p"])) ($(_fmt_int(r["late3_3pa"])))",
                _fmt_delta_pct(r["ft_gain_blup"]; digits = 1),
            ] for r in cs_players
    ]

    sec8 = [
        DOM.h2("八、两极案例剖析：传奇逆袭与巨星退步"),
        DOM.p(
            "既然图 5 揭示了球员生涯投篮变化是一个横跨数十个百分点的宽广分布，最能帮我们理解背后篮球机理的，莫过于直接聚焦分布的两端：一端是广为人知的三位投射逆袭传奇——贾森·基德（Jason Kidd）、科怀·伦纳德（Kawhi Leonard）与布鲁克·洛佩斯（Brook Lopez）；另一端则是在我们的经验贝叶斯随机斜率模型中处于退步末端、却同样拥有极高名气与数千次罚球大样本的三位 MVP / FMVP 级巨星——安德烈·伊戈达拉（Andre Iguodala）、扬尼斯·阿德托昆博（Giannis Antetokounmpo）与拉塞尔·威斯布鲁克（Russell Westbrook）。",
        ),
        data_table(
            ["分组", "球员", "位置", "生涯总 FTA", "前 3 季 → 后 3 季 FT%", "前 3 季 → 后 3 季 3P%（出手数）", "模型第 1→8 年 FT% 收缩变化"],
            cs_rows;
            caption = "表 5：分布两端六位知名球星的原始早/后期表现与经验贝叶斯收缩变化对比（1996–2025 样本内）。",
        ),
        figure_block(
            joinpath(fig_dir, "fig8_extremes_case_studies.svg");
            number = "图 8",
            title = "投篮进化的两极：三位传奇逆袭代表（上排）vs. 三位分布末端巨星（下排）",
            caption = "上排展示贾森·基德、科怀·伦纳德与布鲁克·洛佩斯的单季罚球走势；下排展示安德烈·伊戈达拉、扬尼斯·阿德托昆博与拉塞尔·威斯布鲁克的显著下滑轨迹（样本均超过 3,900 次罚球，排除小样本巧合）。",
        ),
        DOM.h3("右尾案例：三种截然不同的“练出来”路径"),
        DOM.p(
            "• 贾森·基德（Jason Kidd）：早年因外线不稳定被戏称为“没有 J（跳投）的 Ason Kidd”，但在样本期内他的前 3 季罚球为 75.0%，生涯最后 3 季稳步升至 84.3%（模型收缩变化 +5.5%）；三分产量翻倍的同时保持精准，生涯后期成为达拉斯夺冠功臣级空间控卫。",
        ),
        DOM.p(
            "• 科怀·伦纳德（Kawhi Leonard）：代表性的“职业投篮教练调整”样本。在圣安东尼奥马刺投篮教练奇普·英格兰德（Chip Engelland）的指导下，他的投篮机制趋于稳定成熟，罚球从前 3 季的 80.3% 跃升至近 3 季的 86.6%（模型第 1→8 年 +7.1%），三分命中率更从 37.6% 拔高至 41.5%。",
        ),
        DOM.p(
            "• 布鲁克·洛佩斯（Brook Lopez）：展示了另一种极具启发性的进化方式——“射程解锁”。与前两位不同，洛佩斯从新秀年起就拥有极佳的罚球手感（前 3 季即达 80.1%，且终身维持在 80% 之上）；但在生涯前 8 个赛季里，他总共只出手了 $(_fmt_int(get(lopez, "early_3pa", 31))) 次三分（命中 $(_fmt_int(get(lopez, "early_3pm", 3))) 球）。从第 9 赛季起，他在保持罚球水准的同时成功拓展出稳定的外线射程，累计投出 $(_fmt_int(get(lopez, "late_3pa", 3024))) 记三分、命中 $(_fmt_int(get(lopez, "late_3pm", 1072))) 球（$(_fmt_pct(get(lopez, "late_3p_pct", 0.354)))），也呼应了篮球分析中“良好罚球手感往往预示一定外线投射潜力”的常见经验观察。",
        ),
        DOM.h3("左尾案例：为什么连 MVP 与 FMVP 也会在罚球线上退步？"),
        DOM.p(
            "• 安德烈·伊戈达拉（Andre Iguodala）：2015 年总决赛 MVP，生涯前 3 季罚球命中率高达 78.5%，但随着职业生涯推进一路下滑至最后 3 季的 68.9%（模型第 1→8 年收缩变化 -12.2%，累计 3,918 次罚球），提示伤病累积、出手节奏变化或心理状态波动等因素，也可能导致原本稳定的罚球手出现长期下滑。",
        ),
        DOM.p(
            "• 扬尼斯·阿德托昆博（Giannis Antetokounmpo）：两届常规赛 MVP 与 2021 年总决赛 MVP。新秀前 3 季他身材偏瘦、动作舒展，罚球有 72.1%（第 3 季一度达 77%），但在大幅增肌强化篮下统治力并反复微调投篮手型后，近 3 季罚球回落至 64.0%（模型 -9.7%，累计 7,134 次罚球）——常被视为体型力量显著变化与动作调整可能影响投篮稳定性的代表性案例。",
        ),
        DOM.p(
            "• 拉塞尔·威斯布鲁克（Russell Westbrook）：2017 年常规赛 MVP，前 3 季罚球高达 81.6%，在雷霆巅峰期也是 82%–85% 级别的稳定罚球手。但自 2017–18 赛季 NBA 规则调整限制其在两次罚球间退回三分线外的常规准备动作后，他的罚球命中率出现明显下滑，近 3 季降至 66.5%（模型 -8.5%，累计 7,352 次罚球）——这一同步变化提示，罚球稳定性对既有动作节奏与准备程序可能具有较高敏感度（同期年龄增长、手部伤病与角色变化也可能产生叠加影响）。",
        ),
    ]

    sec9 = [
        DOM.h2("九、科学总结与一键复现"),
        DOM.p(
            "回望十年前在虎扑写下的那篇旧文，今天的统计结论既印证了当年的直觉，也修正了其中的细节：NBA 投篮确实是可以练出来的技术。这种进步高度集中在进入联盟的前 3 到 5 年（符合技能习得的对数规律），经受住了幸存者筛选、过度离散、时代漂移与出手量变化的层层检验，并同步体现在罚球线与三分线外。但与此同时，它并非单向必然——普通球员的模型估计生涯净提升大约在 +2% 到 +4% 之间；右尾站着像贾森·基德（Jason Kidd）、科怀·伦纳德（Kawhi Leonard）与布鲁克·洛佩斯（Brook Lopez）那样改写职业标签的传奇，而左尾的巨星退步案例也提醒我们，投篮手感同样脆弱，需要终生维护。",
        ),
        DOM.div(
            "# 运行完整测试、重算统计模型并导出双语网站：\n" *
                "julia --project=. -e 'using Pkg; Pkg.test()'\n" *
                "julia --project=articles articles/shooting/run.jl\n" *
                "julia --project=site site/build.jl",
            ;
            class = "formula-box",
        ),
    ]

    return [
        hero,
        kpis,
        verdict,
        DOM.article(sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8..., sec9...),
    ]
end
