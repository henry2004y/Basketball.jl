# Canonical Chinese article builder for Topic 5:
# Chinese Men's National Basketball Team Selection & CBA-to-FIBA Translation

function _nt_zh_pos(p::AbstractString)
    p == "Guard" && return "后卫 (Guard)"
    p == "Forward" && return "锋线 (Forward)"
    p == "Center" && return "中锋 (Center)"
    p == "All" && return "全位置汇总"
    return String(p)
end

function _nt_zh_ev(e::AbstractString)
    e == "Major" && return "正式大赛"
    e == "Qualifier" && return "窗口期预选赛"
    e == "All" && return "全部赛事"
    return String(e)
end

function _nt_zh_tier(t::AbstractString)
    startswith(t, "Tier 1") && return "一档（世界/大洋洲强队）"
    startswith(t, "Tier 2") && return "二档（亚洲主要竞争对手）"
    startswith(t, "Tier 3") && return "三档（预选赛下游球队）"
    return String(t)
end

function _nt_zh_pval(v)
    isnothing(v) && return "—"
    x = Float64(v)
    x < 0.001 && return "< 0.001"
    return string(round(x; digits = 3))
end

function _nt_zh_term(t::AbstractString)
    t == "z_vorp" && return "CBA 位置内不可替代价值（标准化）"
    t == "z_eff" && return "CBA 贝叶斯每40分钟效率（标准化）"
    t == "z_ppg" && return "CBA 场均得分（标准化）"
    t == "has_prior_nt" && return "往届国家队履历（有 vs. 无）"
    t == "team_win_pct" && return "母队 CBA 常规赛胜率"
    t == "is_powerhouse" && return "传统豪门俱乐部（粤辽厦浙新）"
    t == "age_c" && return "年龄中心项（相对 25 岁）"
    t == "age_c_sq" && return "年龄二次项"
    t == "team_import_usg_share" && return "母队外援回合占有率"
    t == "position_group: Forward" && return "位置效应：锋线 vs. 后卫"
    t == "position_group: Center" && return "位置效应：中锋 vs. 后卫"
    t == "(Intercept)" && return "截距项"
    return String(t)
end

function _nt_zh_comp(cslug::AbstractString, fallback::AbstractString)
    cslug == "fiba-basketball-world-cup-9472" && return "2019 篮球世界杯"
    cslug == "fiba-asia-cup-2021-qualifiers-208126" && return "2021 亚洲杯预选赛"
    cslug == "fiba-olympic-qualifying-tournament-victoria-canada-208180" && return "2021 奥运落选赛"
    cslug == "fiba-basketball-world-cup-2023-asian-qualifiers-208423" && return "2023 世界杯亚大区预选赛"
    cslug == "fiba-asia-cup-9554" && return "2022 亚洲杯"
    cslug == "fiba-basketball-world-cup-208182" && return "2023 篮球世界杯"
    cslug == "fiba-asiacup-2025-qualifiers" && return "2025 亚洲杯预选赛"
    cslug == "fiba-asiacup-2025" && return "2025 亚洲杯"
    cslug == "fiba-basketball-world-cup-2027-asian-qualifiers" && return "2027 世界杯亚大区预选赛"
    return String(fallback)
end

function _nt_zh_rank(v)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = 1)
    return isinteger(x) ? string(round(Int, x)) : string(x)
end

function _nt_find_coef(coefs, model::AbstractString, term::AbstractString)
    return _nt_find_by2(coefs, "model", model, "term", term)
end

function nationalteam_content_zh(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    audit = res["selection_audit"]
    pos_sum = audit["position_summary"]
    comp_sum = audit["competition_summary"]
    sens = audit["threshold_sensitivity"]
    snubs = audit["top_snubs"]
    unavail = audit["unavailable_stars"]
    reaches = audit["top_reaches"]

    smod = res["selection_models"]
    scoefs = smod["coefficients"]
    tmod = res["translation_models"]
    tiers = tmod["tier_summary"]
    slopes = tmod["skill_slopes"]
    tcoefs = tmod["coefficients"]

    cf = res["counterfactual_rosters"]
    cf_rows = cf["by_competition"]
    cases = res["case_studies"]
    nt_prof = cases["nt_profiles"]
    rec_snubs = cases["recurring_snubs"]
    non_cba = cases["non_cba_profiles"]
    latest_cba = cases["latest_cba_top15"]
    figs = res["figures"]

    # Key summary lookups
    all_all = _nt_find_by2(pos_sum, "event_class", "All", "position_group", "All")
    maj_all = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "All")
    qual_all = _nt_find_by2(pos_sum, "event_class", "Qualifier", "position_group", "All")
    maj_g = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Guard")
    maj_f = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Forward")
    maj_c = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Center")

    t1_row = _nt_find_by(tiers, "opponent_tier", "Tier 1: World / Oceania")
    t2_row = _nt_find_by(tiers, "opponent_tier", "Tier 2: Asia Contender")
    t3_row = _nt_find_by(tiers, "opponent_tier", "Tier 3: Qualifier Lower")

    c_prior_all = _nt_find_coef(scoefs, "M2_Full_All", "has_prior_nt")
    c_prior_maj = _nt_find_coef(scoefs, "M2_Full_Major", "has_prior_nt")
    c_vorp_all = _nt_find_coef(scoefs, "M2_Full_All", "z_vorp")
    c_vorp_maj = _nt_find_coef(scoefs, "M2_Full_Major", "z_vorp")
    c_vorp_qual = _nt_find_coef(scoefs, "M2_Full_Qualifier", "z_vorp")
    c_win_all = _nt_find_coef(scoefs, "M2_Full_All", "team_win_pct")
    c_pwr_all = _nt_find_coef(scoefs, "M2_Full_All", "is_powerhouse")
    c_pwr_maj = _nt_find_coef(scoefs, "M2_Full_Major", "is_powerhouse")

    t_tier1_main = _nt_find_coef(tcoefs, "T1_EFF_Tier", "opponent_tier: Tier 1: World / Oceania")
    t_tier1_inter = _nt_find_coef(tcoefs, "T1_EFF_Tier", "cba_eff_c & opponent_tier: Tier 1: World / Oceania")
    t_ts_tier1 = _nt_find_coef(tcoefs, "T2_TS_Crowding", "opponent_tier: Tier 1: World / Oceania")
    t_ts_center = _nt_find_coef(tcoefs, "T2_TS_Crowding", "position_group: Center")

    wc23_row = _nt_find_by(comp_sum, "competition_slug", "fiba-basketball-world-cup-208182")
    ac25_row = _nt_find_by(comp_sum, "competition_slug", "fiba-asiacup-2025")
    wc19_row = _nt_find_by(comp_sum, "competition_slug", "fiba-basketball-world-cup-9472")

    s_trb = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "TRB / 40")
    s_ft = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "FT%")
    s_ast = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "AST / 40")
    s_fg3 = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "3P%")
    s_fg3_t3 = _nt_find_by2(slopes, "regime", "Tier 3: Qualifier Lower", "skill", "3P%")

    oqt21_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-olympic-qualifying-tournament-victoria-canada-208180")
    wc23_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-basketball-world-cup-208182")
    ac25_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-asiacup-2025")

    hjq_prof = _nt_find_by(nt_prof, "canonical_id", "hu-jinqiu")
    wjj_prof = _nt_find_by2(non_cba, "canonical_id", "wang-junjie", "competition_name", "2025 FIBA Asia Cup")
    snub_zn = _nt_find_by(snubs, "canonical_id", "zhang-ning")
    snub_ys = _nt_find_by(snubs, "canonical_id", "yuan-shuai")
    rec_thl = _nt_find_by(rec_snubs, "canonical_id", "tao-hanlin")
    rec_jyx = _nt_find_by(rec_snubs, "canonical_id", "jiang-yuxing")

    # Hero block
    hero = DOM.section(
        DOM.span("专题研究 05 · 国家队选材审计与跨联赛迁移"; class = "topic-badge"),
        DOM.h1("中国男篮选出了 CBA 最出色的国内球员吗？"; class = "article-title"),
        DOM.p(
            "基于 2018–19 至 2025–26 赛季 CBA 国内球员全景数据与 2019–2026 年全部 9 项国际篮联（FIBA）正式赛事单场技术统计，对分位置选材偏误、强队/资历惯性以及 CBA 到世界赛场的表现断崖进行因果与可迁移性实证检验。";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "数据覆盖：",
                ds["cba_seasons_min"],
                "–",
                ds["cba_seasons_max"],
                " 八个 CBA 赛季（",
                _nt_fmt_int(ds["n_cba_domestic_rows"]),
                " 条本土球员赛季样本 / ",
                _nt_fmt_int(ds["n_cba_unique_domestic_players"]),
                " 名中国籍球员）× ",
                ds["n_fiba_competitions"],
                " 项 FIBA 官方赛事（",
                ds["n_fiba_games"],
                " 场正赛，",
                ds["n_fiba_wins"],
                " 胜 ",
                ds["n_fiba_losses"],
                " 负）",
            );
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "大赛 CBA 前五球员入选率",
                value = _nt_fmt_pct(maj_all["top5_vorp_avail_hit"]),
                note = string(
                    "大赛选中球员在 CBA 本位置 VORP 中位排名第 ",
                    _nt_fmt_int(maj_all["median_rank_vorp"]),
                    " 位（预选赛前五入选率 ",
                    _nt_fmt_pct(qual_all["top5_vorp_avail_hit"]),
                    "）",
                ),
            ),
            (
                label = "国家队往届资历优势比",
                value = string(_nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 2), "×"),
                note = string(
                    "正式大赛控制表现与年龄后的入选优势比（95% CI: ",
                    _nt_fmt_num(c_prior_maj["or_ci_low"]; digits = 2),
                    "–",
                    _nt_fmt_num(c_prior_maj["or_ci_high"]; digits = 2),
                    "，p ",
                    _nt_zh_pval(c_prior_maj["p_value"]),
                    "）",
                ),
            ),
            (
                label = "世界强队效率“断崖跌幅”",
                value = string(
                    _nt_fmt_num(
                        Float64(t1_row["fiba_eff_per40"]) - Float64(t1_row["cba_eff_per40"]);
                        digits = 2,
                        signed = true,
                    ),
                    " EFF/40",
                ),
                note = string(
                    "面对一档强队每40分钟效率从 CBA 的 ",
                    _nt_fmt_num(t1_row["cba_eff_per40"]; digits = 2),
                    " 骤降至 ",
                    _nt_fmt_num(t1_row["fiba_eff_per40"]; digits = 2),
                    "（胜率 ",
                    _nt_fmt_pct(t1_row["win_pct"]),
                    "）",
                ),
            ),
            (
                label = "理论最佳 CBA 阵容效率增益",
                value = string(_nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true), " EFF/40"),
                note = string(
                    "全赛事平均名单重合度仅 ",
                    _nt_fmt_pct(cf["mean_roster_overlap_pct"]),
                    "，但高强度下仅靠国内换人难以填平 ",
                    _nt_fmt_num(Float64(t1_row["cba_eff_per40"]) - Float64(t1_row["fiba_eff_per40"]); digits = 1),
                    " 的结构性鸿沟",
                ),
            ),
        ]
    )

    verdict = callout_box(
        "核心结论：球迷说对了一半，但现实比“换人”更残酷",
        [
            string(
                "1. 选材确实明显偏离了纯 CBA 战力榜——但偏误高度集中于外线且主要受“资历惯性”与“强队胜率”驱动：",
                " 在五项正式大赛（2019 与 2023 世界杯、2021 奥运落选赛、2022 与 2025 亚洲杯）中，健康可用的 CBA 各位置前五本土球员仅有 ",
                _nt_fmt_pct(maj_all["top5_vorp_avail_hit"]),
                " 入选终选名单；分位置看，中锋位置入选率达 ",
                _nt_fmt_pct(maj_c["top5_vorp_avail_hit"]),
                "（中位排名第 ",
                _nt_zh_rank(maj_c["median_rank_vorp"]),
                "），而后卫和锋线分别低至 ",
                _nt_fmt_pct(maj_g["top5_vorp_avail_hit"]),
                "（中位第 ",
                _nt_zh_rank(maj_g["median_rank_vorp"]),
                "）与 ",
                _nt_fmt_pct(maj_f["top5_vorp_avail_hit"]),
                "（中位第 ",
                _nt_zh_rank(maj_f["median_rank_vorp"]),
                "）。即便剥离易建联、郭艾伦、胡金秋、周琦等记录在案的重大伤病或留洋冲突后，仍然存在多位健康但长期落选的一线高产球员。",
            ),
            string(
                "2. 所谓“唯豪门论”实为“母队胜率溢价 + 既得国手资历锁定”的叠加效应：",
                " 相比仅看 CBA 个人数据，纳入球队战绩与国家队履历后，模型区分“谁能入选”的准确度明显提升：在正式大赛中，往届国家队资历将入选几率放大至 ",
                _nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 2),
                " 倍（p ",
                _nt_zh_pval(c_prior_maj["p_value"]),
                "），母队常规赛胜率也同样高度显著（p ",
                _nt_zh_pval(c_win_all["p_value"]),
                "）；反观在预选赛窗口解释力很强的 CBA 不可替代价值（",
                _nt_fmt_num(c_vorp_qual["odds_ratio"]; digits = 2),
                " 倍，p ",
                _nt_zh_pval(c_vorp_qual["p_value"]),
                "），进入正式大赛后统计学显著性明显退化（",
                _nt_fmt_num(c_vorp_maj["odds_ratio"]; digits = 2),
                " 倍，p = ",
                _nt_zh_pval(c_vorp_maj["p_value"]),
                "）。是否效力传统五大豪门这一俱乐部标签，在控制胜率与资历后反而不再显著（大赛 p = ",
                _nt_zh_pval(c_pwr_maj["p_value"]),
                "）。",
            ),
            string(
                "3. 然而，阵容替换模拟证明：单靠在 CBA 内部“选最对的 12 个人”，并不足以赢下世界级强队：",
                " 混合效应迁移模型显示，当中国男篮遭遇世界/大洋洲一档强队（平均世界排名第 ",
                _nt_fmt_num(t1_row["avg_opp_rank"]; digits = 1),
                "）时，球队每40分钟效率均值暴跌 ",
                _nt_fmt_num(Float64(t1_row["cba_eff_per40"]) - Float64(t1_row["fiba_eff_per40"]); digits = 2),
                "（从 ",
                _nt_fmt_num(t1_row["cba_eff_per40"]; digits = 2),
                " 跌至 ",
                _nt_fmt_num(t1_row["fiba_eff_per40"]; digits = 2),
                "），真实命中率下滑 ",
                _nt_fmt_num(100.0 * (Float64(t1_row["cba_ts_pct"]) - Float64(t1_row["fiba_ts_pct"])); digits = 1),
                " 个百分点，球员在 CBA 的三分命中率与其在一档国际赛场三分命中率之间的相关性甚至萎缩至几乎为零（r = ",
                _nt_fmt_num(s_fg3["pearson_r"]; digits = 3),
                "，平均命中率相对下滑 ",
                _nt_fmt_num(abs(Float64(s_fg3["delta_pct"])); digits = 1),
                "%）。将落选的 CBA 健康高产外线替换为理论最佳国内阵容后，模型预测的一档赛事每40分钟效率增益仅为 ",
                _nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true),
                "——足以提升亚洲赛场（二、三档对手）的下限与选材公信力，但距离填平中国篮球与世界高对抗舞台之间的结构性天花板差距仍相差甚远。",
            ),
        ];
        kind = :verdict,
    )

    # Sensitivity table rows
    sens_table_rows = [
        [
            string(round(Int, Float64(r["min_minutes"])), " 分钟"),
            _nt_fmt_int(r["n_pool_all"]),
            _nt_fmt_pct(r["all_top5_avail_hit"]),
            _nt_fmt_num(r["all_median_rank"]; digits = 1),
            _nt_fmt_pct(r["major_top5_avail_hit"]),
            _nt_fmt_num(r["major_median_rank"]; digits = 1),
        ] for r in sens
    ]

    # Section 1
    sec1 = [
        DOM.h2("一、数据工程、混淆因素剥离与评估框架"),
        DOM.p(
            string(
                "围绕“国家队是否挑出了 CBA 同位置表现最佳的国内球员”这一核心争论，直接对比原始场均得分既容易被上场时间与外援持球环境扭曲，也会混淆伤病缺阵、归化与海外留洋等非选材因素。本研究整合了两套相互独立的官方数据源：第一套覆盖 ",
                ds["cba_seasons_min"],
                " 至 ",
                ds["cba_seasons_max"],
                " 共八个 CBA 赛季的 ",
                _nt_fmt_int(ds["n_cba_raw_rows"]),
                " 条球员赛季记录与 ",
                _nt_fmt_int(ds["n_cba_teams_seasons"]),
                " 条球队战绩，并通过解密 CBA 联赛官方球员数据库接口补全全部中文姓名、精准位置、出生年份与注册协会属性；第二套抓取了国际篮联（FIBA）官网 2019 至 2026 年间中国男篮全部 ",
                ds["n_fiba_competitions"],
                " 项官方成年组赛事的 ",
                ds["n_fiba_games"],
                " 场正赛单场技术统计（",
                _nt_fmt_int(ds["n_fiba_player_games"]),
                " 条实际出场记录）。",
            ),
        ),
        DOM.p(
            string(
                "在构建样本池时，我们执行了四项严格的混淆因素剥离：（1）利用公式结合官方注册信息剔除全部外援以及来自中国台北、中国香港、中国澳门的港澳台球员，确保同位置排名严格限定于具备代表中国男篮出战资格的 ",
                _nt_fmt_int(ds["n_cba_unique_domestic_players"]),
                " 名中国内地本土球员（共 ",
                _nt_fmt_int(ds["n_cba_domestic_rows"]),
                " 条赛季记录，其中满足每季至少 15 场且 300 分钟的合格样本 ",
                _nt_fmt_int(ds["n_cba_qualified_rows"]),
                " 条）；（2）在 CBA 侧统一保留“后卫 / 锋线 / 中锋”三大位置群并映射五位置标签，避免双能卫或摇摆人在单一静态名单中失真；（3）将非 CBA 培养路径的国手，包括 2023 年世界杯的归化锋线",
                "李凯尔",
                "以及 2025 年亚洲杯与 2027 年世预赛期间效力美国 NCAA 的",
                "王俊杰",
                "单独分层分析，严防海外与归化样本污染纯 CBA 内部选拔评估（并消除 NCAA 旅美前锋与宁波队同名 CBA 后卫的姓名碰撞）；（4）针对有明确公开记录的重大伤病、退役、NBA 试训或奥运三人篮球国家队征调（如 2021 年东京周期转战三人篮球的",
                "胡金秋",
                "、2022 年脾脏破裂重伤以及 2025 年亚洲杯期间多位核心主力同时伤缺），建立可用性标注库以区分“被动缺阵”与“健康落选”。经过手工校验跨库映射后，全部 139 人次有 CBA 出场基础的 FIBA 有效出场记录实现 ",
                _nt_fmt_pct(ds["crosswalk_match_rate"]; digits = 1),
                " 对齐。",
            ),
        ),
        DOM.p(
            string(
                "为同时衡量球员的“单位时间含金量”与“整季持续贡献量”，我们在每个 CBA 赛季与大位置内部定义两项核心指标：其一，利用经验贝叶斯（Empirical Bayes）对每 40 分钟综合攻防效率 ",
                tex("\\mathrm{EFF}/40"),
                " 进行出场时间收缩，将低样本噪点拉向同位置均值，再转化为位置内部标准分 ",
                tex("z_{\\mathrm{EB}}"),
                "；其二，以同赛季同位置上场时间前 40% 至 75% 的平均效率作为“可替代基线水平”，计算国内本土不可替代价值 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                "：",
            ),
        ),
        tex_block(
            "\\mathrm{EFF}_{i,s} = \\mathrm{PTS} + \\mathrm{TRB} + \\mathrm{AST} + \\mathrm{STL} + \\mathrm{BLK} - \\mathrm{TOV} - (\\mathrm{FGA} - \\mathrm{FGM}) - (\\mathrm{FTA} - \\mathrm{FTM})",
        ),
        tex_block(
            "z_{\\mathrm{EB},i,s} = \\frac{\\hat{e}^{\\mathrm{EB}}_{i,s} - \\mu_{p,s}}{\\sigma_{p,s}}, \\qquad \\hat{e}^{\\mathrm{EB}}_{i,s} = \\frac{M_{i,s}}{M_{i,s} + M_0}\\cdot \\mathrm{EFF}/40_{i,s} + \\frac{M_0}{M_{i,s} + M_0}\\mu_{p,s}",
        ),
        tex_block(
            "\\mathrm{VORP}_{\\mathrm{dom},i,s} = \\frac{M_{i,s}}{40} \\cdot \\left(\\hat{e}^{\\mathrm{EB}}_{i,s} - e^{\\mathrm{repl}}_{p,s}\\right)",
        ),
        DOM.p(
            string(
                "上述三式中各项符号的具体含义如下：第一式计算球员 ",
                tex("i"),
                " 在赛季 ",
                tex("s"),
                " 的国际篮联通用效率总值 ",
                tex("\\mathrm{EFF}_{i,s}"),
                "，其中 ",
                tex("\\mathrm{PTS}"),
                " 为总得分、",
                tex("\\mathrm{TRB}"),
                " 为总篮板、",
                tex("\\mathrm{AST}"),
                " 为总助攻、",
                tex("\\mathrm{STL}"),
                " 为总抢断、",
                tex("\\mathrm{BLK}"),
                " 为总盖帽、",
                tex("\\mathrm{TOV}"),
                " 为总失误；",
                tex("\\mathrm{FGA}"),
                " 与 ",
                tex("\\mathrm{FGM}"),
                " 分别为投篮总出手数与命中数（差值 ",
                tex("\\mathrm{FGA}-\\mathrm{FGM}"),
                " 即投篮未中次数），",
                tex("\\mathrm{FTA}"),
                " 与 ",
                tex("\\mathrm{FTM}"),
                " 分别为罚球总出手数与命中数（差值 ",
                tex("\\mathrm{FTA}-\\mathrm{FTM}"),
                " 即罚球未中次数）。第二式在同赛季 ",
                tex("s"),
                " 与同一位置组 ",
                tex("p"),
                " 内进行标准化：",
                tex("M_{i,s}"),
                " 为球员赛季总出场分钟数，",
                tex("\\mathrm{EFF}/40_{i,s} = 40 \\cdot \\mathrm{EFF}_{i,s} / M_{i,s}"),
                " 为换算到每 40 分钟的原始效率，",
                tex("\\mu_{p,s}"),
                " 与 ",
                tex("\\sigma_{p,s}"),
                " 分别为同赛季同位置所有合格本土球员每 40 分钟效率的均值与标准差；",
                tex("M_0 = 240"),
                " 分钟为经验贝叶斯收缩先验权重，确保出场较少者的估计值 ",
                tex("\\hat{e}^{\\mathrm{EB}}_{i,s}"),
                " 适当向位置均值 ",
                tex("\\mu_{p,s}"),
                " 回拉，从而得到衡量单位时间水平相对位置高下多少个标准差的位置标准分 ",
                tex("z_{\\mathrm{EB},i,s}"),
                "。第三式计算整季总价值 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom},i,s}"),
                "：其中 ",
                tex("e^{\\mathrm{repl}}_{p,s}"),
                " 为该位置上场时间处于 40%–75% 区间轮换球员的平均每 40 分钟效率（即可替代基线水平），",
                tex("M_{i,s}/40"),
                " 表示该球员整季累计出场的等效 40 分钟场次数，二者相乘即刻画其整季高于可替代轮换水准的累计贡献。",
            ),
        ),
        let all_hits = [Float64(r["all_top5_avail_hit"]) for r in sens],
                maj_hits = [Float64(r["major_top5_avail_hit"]) for r in sens]
            DOM.p(
                string(
                    "所有 9 项国际比赛严格按开赛时间匹配前序或当季已完成之 CBA 赛季，以杜绝未来数据泄露。下表展示不同合格出场时间门槛下的选材指标敏感性：无论将入池标准放宽至 200 分钟或收紧至 500 分钟，全赛事前五入选率均稳定在 ",
                    _nt_fmt_pct(minimum(all_hits)),
                    "–",
                    _nt_fmt_pct(maximum(all_hits)),
                    " 之间，正式大赛稳定在 ",
                    _nt_fmt_pct(minimum(maj_hits)),
                    "–",
                    _nt_fmt_pct(maximum(maj_hits)),
                    "，核心结论对样本筛选阈值并不敏感。",
                ),
            )
        end,
        data_table(
            ["CBA 合格时间门槛", "选材面板总数", "全赛事前五可用入选率", "全赛事中位排名", "正式大赛前五可用入选率", "正式大赛中位排名"],
            sens_table_rows;
            caption = "表 1：合格样本最低出场时间阈值敏感性检验（基准设定为每季 ≥ 15 场且 ≥ 300 分钟）。",
        ),
    ]

    # Section 2: Positional Selection Audit
    pos_table_rows = [
        [
            _nt_zh_ev(r["event_class"]),
            _nt_zh_pos(r["position_group"]),
            _nt_fmt_int(r["n_pool"]),
            _nt_fmt_int(r["n_selected"]),
            _nt_fmt_num(r["median_rank_vorp"]; digits = 1),
            _nt_fmt_num(r["median_rank_eff"]; digits = 1),
            _nt_fmt_pct(r["top5_vorp_avail_hit"]),
            _nt_fmt_pct(r["top8_vorp_avail_hit"]),
        ] for r in pos_sum
    ]

    sec2 = [
        DOM.h2("二、分位置选材审计：内线高度匹配，侧翼与后场大量遗漏"),
        DOM.p(
            string(
                "将 ",
                _nt_fmt_int(ds["n_selection_panel_rows"]),
                " 条“合格国内球员 × 赛事”配对面板按赛事等级与位置展开后，出现了鲜明反差：中国男篮的选人并非在所有位置上同等失灵。在决定国家队成绩成败的正式大赛中，中锋位置的选拔基本遵循了国内战力序列：入选大国手在本位置 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " 的中位排名高达第 ",
                _nt_zh_rank(maj_c["median_rank_vorp"]),
                " 位，健康可用的 CBA 前五中锋入选率达到 ",
                _nt_fmt_pct(maj_c["top5_vorp_avail_hit"]),
                "（全赛事为 ",
                _nt_fmt_pct(_nt_find_by2(pos_sum, "event_class", "All", "position_group", "Center")["top5_vorp_avail_hit"]),
                "）。这与球迷日常观感一致：中锋位置人选长期争议不大，数据也证实该位置是中国男篮选拔最贴近联赛表现的一环。",
            ),
        ),
        DOM.p(
            string(
                "真正的选材断层集中爆发在后卫与锋线位置，尤其是大赛阶段。在正式大赛中，后卫线入选球员在 CBA 的同位置 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " 中位排名滑落至第 ",
                _nt_zh_rank(maj_g["median_rank_vorp"]),
                " 位，前五健康后卫的入选率仅为 ",
                _nt_fmt_pct(maj_g["top5_vorp_avail_hit"]),
                "；锋线位置更为严峻，中位排名跌至第 ",
                _nt_zh_rank(maj_f["median_rank_vorp"]),
                " 位，前五可用锋线入选率仅剩 ",
                _nt_fmt_pct(maj_f["top5_vorp_avail_hit"]),
                "（几乎每五位联盟顶尖可用本土锋线中，就有四位未能登上正赛舞台）。相比之下，在亚预赛、世预赛等轮换较宽、考察新人较多的窗口期赛事中，全位置前五入选率回升至 ",
                _nt_fmt_pct(qual_all["top5_vorp_avail_hit"]),
                "。这折射出国家队存在明显的“双轨制选材逻辑”：窗口期愿意启用 CBA 当季状态最火热的新锐得分手与功能型侧翼，但一旦临近世界杯、亚洲杯或奥运落选赛等高压力锦标赛，教练组便会迅速收缩信任圈。",
            ),
        ),
        data_table(
            ["赛事类型", "位置组", "候选池人次", "入选人次", "VORP 中位排名", "贝叶斯效率中位排名", "前五可用入选率", "前八可用入选率"],
            pos_table_rows;
            caption = "表 2：2019–2026 年中国男篮分赛事等级与分位置 CBA 战力审计汇总。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "图 1",
            title = "中国男篮入选球员的 CBA 同位置战力排名分布",
            caption = "虚线标示国内同位置前五分界线。中锋位置集中贴近顶部前三，而正式大赛的后卫与锋线分布明显向右拖尾（大量中下游排名球员入选，高排名遗珠众多）。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "图 2",
            title = "CBA 位置表现与实际入选国家队概率的经验响应曲线",
            caption = "左图对比传统场均得分与位置标准化 VORP 的入选单调性；右图揭示在相同的 CBA 产出水平下，往届国家队资历与母队胜率对最终入选概率造成的巨大系统性裂口。",
        ),
    ]

    # Section 3: Selection Model M1/M2
    coef_table_rows = Any[]
    for term_key in (
            "has_prior_nt",
            "team_win_pct",
            "z_vorp",
            "z_eff",
            "is_powerhouse",
            "team_import_usg_share",
            "age_c",
            "age_c_sq",
            "position_group: Forward",
            "position_group: Center",
        )
        ra = _nt_find_coef(scoefs, "M2_Full_All", term_key)
        rm = _nt_find_coef(scoefs, "M2_Full_Major", term_key)
        rq = _nt_find_coef(scoefs, "M2_Full_Qualifier", term_key)
        push!(
            coef_table_rows,
            [
                _nt_zh_term(term_key),
                string(_nt_fmt_ci_or(ra["odds_ratio"], ra["or_ci_low"], ra["or_ci_high"]), " (p=", _nt_zh_pval(ra["p_value"]), ")"),
                string(_nt_fmt_ci_or(rm["odds_ratio"], rm["or_ci_low"], rm["or_ci_high"]), " (p=", _nt_zh_pval(rm["p_value"]), ")"),
                string(_nt_fmt_ci_or(rq["odds_ratio"], rq["or_ci_low"], rq["or_ci_high"]), " (p=", _nt_zh_pval(rq["p_value"]), ")"),
            ],
        )
    end

    sec3 = [
        DOM.h2("三、谁主沉浮：选拔逻辑中的“资历惯性”与“强队光环”"),
        DOM.p(
            string(
                "为了检验球迷常提及的“任人唯熟”“豪门保护”或“外援挤占球权”假说究竟何者成立，我们为每位健康可用的候选球员建立两层对数几率模型。基准模型 ",
                tex("M_1"),
                " 仅纳入球员的 CBA 表现变量（",
                tex("z_{\\mathrm{VORP}},\\ z_{\\mathrm{EB}},\\ z_{\\mathrm{PPG}}"),
                " 与位置组）；完整偏误模型 ",
                tex("M_2"),
                " 则进一步引入往届国家队入选经历 ",
                tex("\\mathbb{I}_{\\mathrm{prior}}"),
                "、母队常规赛胜率 ",
                tex("W_{\\mathrm{team}}"),
                "、五大传统豪门标签 ",
                tex("\\mathbb{I}_{\\mathrm{pwr}}"),
                "、母队外援回合占比 ",
                tex("U_{\\mathrm{imp}}"),
                " 以及年龄的线性与二次项：",
            ),
        ),
        tex_block(
            "\\operatorname{logit}\\Pr(\\text{Selected}_{i,t} = 1) = \\beta_0 + \\beta_1 z_{\\mathrm{VORP}} + \\beta_2 z_{\\mathrm{EB}} + \\gamma_1 \\mathbb{I}_{\\mathrm{prior}} + \\gamma_2 W_{\\mathrm{team}} + \\gamma_3 \\mathbb{I}_{\\mathrm{pwr}} + \\gamma_4 U_{\\mathrm{imp}} + \\theta_1 (\\mathrm{Age}-25) + \\theta_2 (\\mathrm{Age}-25)^2 + \\alpha_{p}",
        ),
        DOM.p(
            string(
                "我们用衡量分类准确度的常用指标 ROC-AUC（取值为 0.5 到 1.0，0.5 表示随机猜测，1.0 表示完全区分“入选”与“落选”球员）来检验模型表现。当纳入非表现特征后，全赛事样本下的判别准确度从仅看个人数据的 ",
                _nt_fmt_num(smod["auc_m1_all"]; digits = 3),
                " 跃升至 ",
                _nt_fmt_num(smod["auc_m2_all"]; digits = 3),
                "（其中正式大赛子样本与预选赛子样本的 AUC 四舍五入后同为 ",
                _nt_fmt_num(smod["auc_m2_major"]; digits = 3),
                " 与 ",
                _nt_fmt_num(smod["auc_m2_qualifier"]; digits = 3),
                "——两者几乎一致，说明两类赛事的名单整体可预测度相当，但下文拆解可见，背后真正起主导作用的筛选因素并不相同）。模型揭示出两条关键机制：",
            ),
        ),
        DOM.p(
            string(
                "第一，往届国家队资历是最强大的“门票放大器”。在控制相同的 CBA ",
                tex("z_{\\mathrm{VORP}}"),
                "、效率、年龄与所在俱乐部战绩之后，曾进入过此前集训正赛名单的球员在全部赛事中入选优势比高达 ",
                _nt_fmt_num(c_prior_all["odds_ratio"]; digits = 1),
                " 倍（p ",
                _nt_zh_pval(c_prior_all["p_value"]),
                "），而在正式大赛阶段更进一步飙升至 ",
                _nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 1),
                " 倍（p ",
                _nt_zh_pval(c_prior_maj["p_value"]),
                "）。换言之，国家队在重大赛事中呈现极强的存量阵容锁定效应。",
            ),
        ),
        DOM.p(
            string(
                "第二，在预选赛中高度显著的 CBA 核心产出（",
                tex("z_{\\mathrm{VORP}}"),
                " 优势比 ",
                _nt_fmt_num(c_vorp_qual["odds_ratio"]; digits = 1),
                "，p ",
                _nt_zh_pval(c_vorp_qual["p_value"]),
                "），到了正式大赛中反而减弱为统计上不再显著的 ",
                _nt_fmt_num(c_vorp_maj["odds_ratio"]; digits = 1),
                " 倍（p = ",
                _nt_zh_pval(c_vorp_maj["p_value"]),
                "）。与此同时，球员所在俱乐部的常规赛胜率始终是重要的加分项（全赛事 p ",
                _nt_zh_pval(c_win_all["p_value"]),
                "）。相反，如果我们只比较母队胜率相近、过往国手资历相同的球员，是否效力“粤辽厦浙新”这五支传统豪门本身，对最终入选概率并无额外统计影响（全赛事优势比 ",
                _nt_fmt_num(c_pwr_all["odds_ratio"]; digits = 2),
                "，p = ",
                _nt_zh_pval(c_pwr_all["p_value"]),
                "；正式大赛 p = ",
                _nt_zh_pval(c_pwr_maj["p_value"]),
                "）。换言之，球迷感受到的“豪门偏爱”，并非仅仅偏袒某几块俱乐部招牌，而是“当季强队战绩光环”与“老国手惯性”叠加的结果——强队中的体系轮换往往比弱队中的高产得分手更容易获得教练组信任。此外，在当前样本下（CBA 场均外援回合占比约 ",
                _nt_fmt_pct(ds["mean_import_usg_share"]; digits = 1),
                "），母队外援占有率本身并不直接构成国家队选材的惩罚项。",
            ),
        ),
        data_table(
            ["解释变量", "全赛事模型优势比 (95% CI, p)", "正式大赛模型优势比 (95% CI, p)", "预选赛模型优势比 (95% CI, p)"],
            coef_table_rows;
            caption = string(
                "表 3：国家队入选概率完整 Logistic 回归结果（全赛事有效可用样本 n = ",
                _nt_fmt_int(smod["n_m2_all"]),
                "，入选正样本 = ",
                _nt_fmt_int(smod["n_pos_m2_all"]),
                "）。",
            ),
        ),
        DOM.p(
            "图 3 以森林图形式直观比较了上述因素在正式大赛与预选赛中的方向与强度。图中的横轴“对数几率系数”（Log-Odds Coefficient）衡量某个条件每增加一个单位时，球员入选可能性在统计模型上的变化幅度，它与表 3 的“优势比”（Odds Ratio）通过指数关系（优势比 = 对数几率系数的自然指数）一一对应：虚线 0 代表没有影响；圆点位于 0 右侧说明提升入选机会，位于左侧说明拉低机会；横向误差棒（95% 置信区间）只要跨越 0 线，就意味着该影响在统计上不显著（例如图中的豪门标签与外援使用率）。需要注意的是，横轴上的“母队 CBA 胜率”以 0 到 1 的小数计量（从 0% 到 100% 胜率），因此数值跨度天然较大——胜率每相差 10 个百分点，实际对应图中系数的十分之一。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "图 3",
            title = "国家队选材机制森林图：资历惯性、母队胜率与联赛产出的对决",
            caption = "横轴为对数几率系数（0 为无影响，正值提高入选概率，置信区间跨越 0 则不显著）。正式大赛中，往届国手履历与母队胜率是跨过 0 线且远离 0 点的决定性因素，而 CBA 个人产出价值（z_VORP）在正式大赛中显著退化。",
        ),
    ]

    # Section 4: Snubs vs Unavailable vs Reaches
    unavail_rows = [
        [
            r["player_name_zh"],
            _nt_zh_comp(r["competition_slug"], r["competition_name"]),
            _nt_zh_pos(r["position_group"]),
            string("第 ", Int(round(Float64(r["rank_vorp"]))), " 名"),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
            r["unavailability_note"],
        ] for r in first(unavail, min(10, length(unavail)))
    ]

    snub_rows = [
        [
            r["player_name_zh"],
            _nt_zh_comp(r["competition_slug"], r["competition_name"]),
            _nt_zh_pos(r["position_group"]),
            r["team_name"],
            string("第 ", Int(round(Float64(r["rank_vorp"]))), " 名 / 效率第 ", Int(round(Float64(r["rank_eff"])))),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
        ] for r in first(snubs, min(10, length(snubs)))
    ]

    reach_rows = [
        [
            r["player_name_zh"],
            _nt_zh_comp(r["competition_slug"], r["competition_name"]),
            _nt_zh_pos(r["position_group"]),
            r["team_name"],
            string("第 ", Int(round(Float64(r["rank_vorp"]))), " 名"),
            _nt_fmt_num(r["eff_per40"]; digits = 1),
            _nt_fmt_num(r["pos_z_eff"]; digits = 2, signed = true),
            _nt_fmt_num(r["fiba_minutes"]; digits = 1),
        ] for r in first(reaches, min(8, length(reaches)))
    ]

    sec4 = [
        DOM.h2("四、伤病剥离与遗珠榜单：谁被伤病阻挡，谁被系统冷落"),
        DOM.p(
            "本分析中还需要将重大伤病与赛事冲突单独剥离。表 4 汇集了横跨 2019–2026 年处于 CBA 个人战力前十、却因客观测评不可用而遗憾缺阵的核心主力：从 2019 年手肘骨折的韩德君、2021 年出征东京三人篮球奥运会的胡金秋与脚底筋膜受损的郭艾伦、2022 年遭遇脾脏破裂重伤的胡金秋，到 2025 年亚洲杯期间同时伤退或赴美备战的孙铭徽、周琦、曾凡博、张镇麟、崔永熙与杨瀚森。这些案例属于客观人才损耗，而非选材失当。",
        ),
        data_table(
            ["球员", "赛事窗口", "位置", "当季同位置 VORP 排名", "国内 VORP", "缺席客观原因标注"],
            unavail_rows;
            caption = "表 4：核心战力因客观伤病、三人篮球征调、退役或 NBA 备战缺阵清单（按 VORP 降序摘录）。",
        ),
        DOM.p(
            string(
                "然而，剔除上述客观原因后，表 5 与图 4 依然锁定了一批在对应赛季保持健康却在同位置名列前茅、且最终无缘大名单的典型“统计遗珠”。具有代表性的现象反复出现：例如 2023 年世界杯周期打出山西队本位置第 ",
                Int(round(Float64(snub_zn["rank_vorp"]))),
                " 顺位 ",
                tex("\\mathrm{VORP}"),
                "（场均 ",
                _nt_fmt_num(snub_zn["ppg"]; digits = 1),
                " 分、真实命中率 ",
                _nt_fmt_pct(snub_zn["ts_pct"]),
                "）的张宁；2025 年亚预赛周期场均 ",
                _nt_fmt_num(snub_ys["ppg"]; digits = 1),
                " 分、三分命中率 ",
                _nt_fmt_pct(snub_ys["fg3_pct"]),
                " 的顶尖纯射手原帅；2025 年亚洲杯周期同位置 ",
                tex("\\mathrm{VORP}"),
                " 领衔的李添荣与李弘权；2019 年本土效率名列前茅的时德帅以及当时已登顶内线榜单的胡金秋；还有横跨多个国家队窗口期保持高产的陶汉林（",
                Int(round(Float64(rec_thl["n_snub_windows"]))),
                " 次可用前五落选）与姜宇星（",
                Int(round(Float64(rec_jyx["n_snub_windows"]))),
                " 次落选）。与之形成镜像的是表 6 中的“低产入选（Reaches）”案例：多位入选者当季在 CBA 同位置排名远低于替补遗珠，但其共性十分鲜明——要么拥有高大的 3D 静态模型，要么早已沉淀为教练体系中熟悉的轮换熟面孔。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "图 4",
            title = "正式大赛分位置选材四象限（CBA 贝叶斯效率 × 不可替代价值）",
            caption = "黄色三角为伤病/客观缺阵明星，橙色菱形为健康可用的高排名遗珠，蓝色圆点为实际入选国手。后卫与锋线右上角高产象限聚集了大量橙色菱形。",
        ),
        data_table(
            ["球员", "赛事窗口", "位置", "母队", "CBA 同位置双榜排名", "场均得分", "TS%", "国内 VORP"],
            snub_rows;
            caption = "表 5：健康可用却未入选终选名单的十大典型 CBA 高产遗珠。",
        ),
        data_table(
            ["球员", "赛事窗口", "位置", "母队", "VORP 排名", "CBA EFF/40", "位置 z 分", "FIBA 累计分钟"],
            reach_rows;
            caption = "表 6：CBA 产出排名靠后但获得国家队征召的典型低效入选样本。",
        ),
    ]

    # Section 5: Translation & Cliff
    tier_table_rows = [
        [
            _nt_zh_tier(r["opponent_tier"]),
            string(Int(round(Float64(r["n_games"]))), " 场 / ", Int(round(Float64(r["n_player_games"]))), " 人次"),
            _nt_fmt_num(r["avg_opp_rank"]; digits = 1),
            _nt_fmt_pct(r["win_pct"]),
            _nt_fmt_num(r["avg_margin"]; digits = 1, signed = true),
            _nt_fmt_num(r["cba_eff_per40"]; digits = 2),
            _nt_fmt_num(r["fiba_eff_per40"]; digits = 2),
            _nt_fmt_num(Float64(r["fiba_eff_per40"]) - Float64(r["cba_eff_per40"]); digits = 2, signed = true),
            string(_nt_fmt_pct(r["cba_ts_pct"]), " → ", _nt_fmt_pct(r["fiba_ts_pct"])),
        ] for r in tiers
    ]

    slope_rows = [
        [
            r["skill"],
            _nt_fmt_num(r["cba_mean"]; digits = 2),
            _nt_fmt_num(r["fiba_mean"]; digits = 2),
            string(_nt_fmt_num(r["delta_pct"]; digits = 1, signed = true), "%"),
            _nt_fmt_num(r["slope"]; digits = 2),
            _nt_fmt_num(r["pearson_r"]; digits = 2),
            _nt_zh_pval(r["p_value"]),
        ] for r in filter(x -> x["regime"] == "Tier 1: World / Oceania", slopes)
    ]

    sec5 = [
        DOM.h2("五、CBA 到 FIBA 的强度断崖与分技能可迁移性"),
        DOM.p(
            string(
                "解释为什么“CBA 表现好”并不自动等于“能打国际硬仗”，必须跨越单一联赛维度，将球员的 CBA 赛季基线与他在 FIBA 单场面对不同强度对手的表现直接配对。排除 8 分钟以下的垃圾时间或极短轮换片段后，我们拟合了控制球员个人随机效应、赛事随机效应、对手档位及持续世界排名差距的线性混合效应迁移模型：",
            ),
        ),
        tex_block(
            "Y^{\\mathrm{FIBA}}_{i,g} = \\alpha_0 + \\beta_1 (\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e}) + \\sum_{k\\in\\{\\mathrm{T2},\\mathrm{T1}\\}} \\delta_k \\mathbb{I}_{\\mathrm{tier}=k} + \\sum_{k\\in\\{\\mathrm{T2},\\mathrm{T1}\\}} \\lambda_k (\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e})\\mathbb{I}_{\\mathrm{tier}=k} + \\alpha_{\\mathrm{pos}} + u_i + v_c + \\varepsilon_{i,g}",
        ),
        DOM.p(
            string(
                "上式各项含义如下：",
                tex("Y^{\\mathrm{FIBA}}_{i,g}"),
                " 为球员 ",
                tex("i"),
                " 在第 ",
                tex("g"),
                " 场国际比赛中的表现（每 40 分钟效率或真实命中率）；",
                tex("\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e}"),
                " 为该球员在对应 CBA 赛季的基线效率（减去样本均值 ",
                tex("\\bar{e}"),
                " 以方便解释截距），斜率 ",
                tex("\\beta_1"),
                " 度量他在面对“三档预选赛弱旅”基准组时每一分 CBA 效率能转化成多少国际赛效率；",
                tex("\\mathbb{I}_{\\mathrm{tier}=k}"),
                " 分别标记二档亚洲强队（",
                tex("\\mathrm{T2}"),
                "）和一档世界/大洋洲强队（",
                tex("\\mathrm{T1}"),
                "），对应主效应 ",
                tex("\\delta_k"),
                " 度量对手升级造成的整体得分效率落差，而交互项斜率 ",
                tex("\\lambda_k"),
                " 则度量在强队面前 CBA 个人效率优势被“打折扣”的幅度；此外，",
                tex("\\alpha_{\\mathrm{pos}}"),
                " 控制后卫、锋线与中锋之间的固定位置差异，",
                tex("u_i"),
                " 与 ",
                tex("v_c"),
                " 分别为球员个体与赛事随机效应（用于吸收同一球员反复出场和单届赛事风格带来的组内关联），",
                tex("\\varepsilon_{i,g}"),
                " 为单场随机误差。",
            ),
        ),
        DOM.p(
            string(
                "数据以近乎残酷的梯度呈现了所谓的“硬仗断崖”：当对手属于三档预选赛下游球队（平均世界排名第 ",
                _nt_fmt_num(t3_row["avg_opp_rank"]; digits = 1),
                "）时，中国男篮赢下了 ",
                _nt_fmt_pct(t3_row["win_pct"]),
                " 的比赛，场均净胜 ",
                _nt_fmt_num(t3_row["avg_margin"]; digits = 1, signed = true),
                " 分，全队加权 ",
                tex("\\mathrm{EFF}/40"),
                " 甚至从 CBA 的 ",
                _nt_fmt_num(t3_row["cba_eff_per40"]; digits = 2),
                " 微升至 ",
                _nt_fmt_num(t3_row["fiba_eff_per40"]; digits = 2),
                "；然而一旦面对世界/大洋洲一档强队（平均排名第 ",
                _nt_fmt_num(t1_row["avg_opp_rank"]; digits = 1),
                "），中国队胜率断崖跌至 ",
                _nt_fmt_pct(t1_row["win_pct"]),
                "，场均净负 ",
                _nt_fmt_num(abs(Float64(t1_row["avg_margin"])); digits = 1),
                " 分，场上平均每 40 分钟效率在混合模型中主效应骤降 ",
                _nt_fmt_num(t_tier1_main["estimate"]; digits = 2),
                " 分（p ",
                _nt_zh_pval(t_tier1_main["p_value"]),
                "）。更为致命的是效率斜率本身的压平：一档赛事交互项 ",
                tex("\\lambda_{\\mathrm{T1}} = " * _nt_fmt_num(t_tier1_inter["estimate"]; digits = 2)),
                "（p = ",
                _nt_zh_pval(t_tier1_inter["p_value"]),
                "）显著为负。这意味着球员在 CBA 打得再爆表，进入世界级身体对抗与防线轮转面前后，其领先国内二流球员的边际效率溢价也会遭到剧烈挤压。",
            ),
        ),
        DOM.p(
            string(
                "具体到各项技术统计（表 8 与图 6），哪类 CBA 技能在最高舞台上真正“保值”？答案高度不对称：内线对抗指标最抗衰减——面对一档强队时，每 40 分钟篮板球 ",
                tex("\\mathrm{TRB}/40"),
                " 仍保持 ",
                tex(string("r = ", _nt_fmt_num(s_trb["pearson_r"]; digits = 2))),
                "（p ",
                _nt_zh_pval(s_trb["p_value"]),
                "）的高度相关性，罚球命中率 ",
                tex("\\mathrm{FT}\\%"),
                " 保持 ",
                tex(string("r = ", _nt_fmt_num(s_ft["pearson_r"]; digits = 2))),
                " 且均值不降反升，在真实命中率混合模型中，中锋位置比后卫线高出 ",
                _nt_fmt_pct(t_ts_center["estimate"]),
                "（p ",
                _nt_zh_pval(t_ts_center["p_value"]),
                "）。组织传球 ",
                tex("\\mathrm{AST}/40"),
                " 虽然维持了 ",
                tex(string("r = ", _nt_fmt_num(s_ast["pearson_r"]; digits = 2))),
                " 的排序稳健性，但绝对产率被高大防线挤压变动 ",
                _nt_fmt_num(s_ast["delta_pct"]; digits = 1, signed = true),
                "%。与之相对，CBA 三分命中率 ",
                tex("\\mathrm{3P}\\%"),
                " 在世界一档强队面前几乎丧失任何跨联赛预测信号（",
                tex(string("r = ", _nt_fmt_num(s_fg3["pearson_r"]; digits = 3), ",\\ p = ", _nt_zh_pval(s_fg3["p_value"]))),
                "），均值从 CBA 的 ",
                _nt_fmt_pct(s_fg3["cba_mean"]),
                " 塌陷至 ",
                _nt_fmt_pct(s_fg3["fiba_mean"]),
                "（相对变动 ",
                _nt_fmt_num(s_fg3["delta_pct"]; digits = 1, signed = true),
                "%）。这解释了为什么纯空间投射型后卫/锋线在世界大赛中的正收益极易失效。",
            ),
        ),
        data_table(
            ["对手档位", "场次 / 样本量", "平均 FIBA 排名", "中国队胜率", "场均分差", "CBA 基线 EFF/40", "FIBA 实测 EFF/40", "净变化", "真实命中率对比"],
            tier_table_rows;
            caption = "表 7：跨不同国际对手强度梯度的中国男篮整体战绩与效率衰减汇总。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "图 5",
            title = "CBA-to-FIBA 跨联赛表现回归斜率（分对手档位）与硬仗悬崖",
            caption = "左图展示每位入选球员-赛季在各对手档位下的散点拟合线，一档强队下回归线显著压平且远低于 1:1 等效虚线；右图直观量化三档赛事的效率衰减落差。",
        ),
        data_table(
            ["技术指标（一档世界强队样本）", "CBA 均值", "FIBA 一档均值", "相对变动", "跨联赛迁移斜率", "相关系数 r", "显著性 p"],
            slope_rows;
            caption = "表 8：面对一档世界/大洋洲强队时，各项 CBA 技能的保值率与相关性分解。",
        ),
        DOM.p(
            string(
                "理解图 6A 时需要注意相关系数 ",
                tex("r"),
                " 的符号意义：图中对“高强度赛事（一、二档合并）”与“低强度赛事（三档）”两组比赛分别计算了球员在 CBA 与 FIBA 两端统计之间的皮尔逊相关性。正相关（",
                tex("r > 0"),
                "）且越接近 1，说明在 CBA 排名越靠前的球员，打国际比赛也依然排在前列（如篮板与罚球）；接近 0 说明 CBA 表现几乎无法预测在 FIBA 的同类输出（如一档三分命中率 ",
                tex("r = " * _nt_fmt_num(s_fg3["pearson_r"]; digits = 3)),
                "）；而三档赛事下三分命中率出现的轻微负值（",
                tex(string("r = ", _nt_fmt_num(s_fg3_t3["pearson_r"]; digits = 2), ",\\ p = ", _nt_zh_pval(s_fg3_t3["p_value"]))),
                "），并非“CBA 投得越准、打弱队越不准”，而是因为面对弱旅时样本量较少且大量空位三分容易受单场手感波动干扰，导致数据在统计上不显著、接近零相关。",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "图 6",
            title = "技术指标跨联赛可迁移性对比：篮板与罚球最稳，三分准星严重坍塌",
            caption = "左图对比“高强度（一、二档）”与“低强度（三档）”两类对抗环境下，各单项指标在 CBA 与 FIBA 之间的相关系数 r（正值越大越稳定，0 附近代表无预测力）；右图展示面对一档世界强队时的平均产率相对涨跌幅。",
        ),
    ]

    # Section 6: Counterfactual Optimal Roster & Coaching Eras
    cf_table_rows = Any[]
    for r in cf_rows
        cs = _nt_find_by(comp_sum, "competition_slug", r["competition_slug"])
        coach_str = isnothing(cs) ? "—" : string(cs["coach_zh"])
        hit_str = isnothing(cs) ? "—" : _nt_fmt_pct(cs["top5_vorp_avail_hit"])
        push!(
            cf_table_rows,
            [
                _nt_zh_comp(r["competition_slug"], r["competition_name"]),
                coach_str,
                string(Int(round(Float64(r["n_cba_slots"])))),
                string(Int(round(Float64(r["roster_overlap"]))), " 人 (", _nt_fmt_pct(r["overlap_pct"]), ")"),
                _nt_fmt_num(r["actual_mean_vorp"]; digits = 1),
                _nt_fmt_num(r["optimal_mean_vorp"]; digits = 1),
                _nt_fmt_num(r["actual_pred_eff40"]; digits = 2),
                _nt_fmt_num(r["optimal_pred_eff40"]; digits = 2),
                _nt_fmt_num(r["selection_gap_eff40"]; digits = 2, signed = true),
                hit_str,
            ],
        )
    end

    sec6 = [
        DOM.h2("六、阵容模拟推演与主帅时代：最佳 CBA 名单能改变什么？"),
        DOM.p(
            string(
                "回到球迷最迫切的假设问题：“如果我们按照客观 CBA 战力严格挑选每届位置名额，当年在世界杯和亚洲杯上的表现会有多大不同？”我们保持每届比赛实际的本土 CBA 阵位结构不变（后卫、锋线、中锋人数完全相同，剔除有伤病/不可用记录的球员），选出同位置 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " 最高的健康候选阵容作为“模型最优国内阵容”，再将其代入前文拟合的一档世界强队效率迁移模型（叠加贝叶斯收缩校准）。",
            ),
        ),
        DOM.p(
            string(
                "结果清晰划出了国内选拔改革的“能力边界”：从名额重合度看，中国男篮历届实选名单与 CBA 理论最佳健康名单的平均重合率仅为 ",
                _nt_fmt_pct(cf["mean_roster_overlap_pct"]),
                "——尤其是 2023 年世界杯仅重合 ",
                Int(round(Float64(wc23_cf["roster_overlap"]))),
                "/",
                Int(round(Float64(wc23_cf["n_cba_slots"]))),
                "（前五入选率 ",
                _nt_fmt_pct(wc23_row["top5_vorp_avail_hit"]),
                "），2025 年亚洲杯因大面积伤病加上阵容年轻化尝试也只重合 ",
                Int(round(Float64(ac25_cf["roster_overlap"]))),
                "/",
                Int(round(Float64(ac25_cf["n_cba_slots"]))),
                "。换入最佳可用球员后，全队国内 ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " 均值能够实现大幅跃升（如 2021 年落选赛从 ",
                _nt_fmt_num(oqt21_cf["actual_mean_vorp"]; digits = 1),
                " 提升至 ",
                _nt_fmt_num(oqt21_cf["optimal_mean_vorp"]; digits = 1),
                "，2023 年世界杯从 ",
                _nt_fmt_num(wc23_cf["actual_mean_vorp"]; digits = 1),
                " 提升至 ",
                _nt_fmt_num(wc23_cf["optimal_mean_vorp"]; digits = 1),
                "）。然而，一旦映射为面对世界前二十强队的预期 FIBA 场上效率，全部九届赛事的团队平均效率差值却仅在 ",
                _nt_fmt_num(cf["mean_selection_gap_eff40"]; digits = 2, signed = true),
                " 每 40 分钟上下徘徊（大赛均值 ",
                _nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true),
                "）。为什么差距如此克制？核心原因有二：第一，中锋位置在绝大多数赛事中已囊括最佳可用人选；第二，在世界强队面前被显著压平的斜率决定了，替补轮换上的 CBA 锋线与后卫即便换成本土排名第一的遗珠，转化为高强度国际化赛场的效率提升也远小于一档强队下的整体结构性鸿沟。",
            ),
        ),
        data_table(
            ["赛事名称", "当期主帅", "CBA 名额", "最佳名单重合度", "实际均值 VORP", "最优均值 VORP", "预测一档 EFF(实际)", "预测一档 EFF(最优)", "预测效率差", "前五可用入选"],
            cf_table_rows;
            caption = "表 9：分赛事“实际入选阵容 vs. 健康可用 CBA 最优阵容”阵容模拟推演。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7"]);
            number = "图 7",
            title = "阵容模拟检验：CBA 最优可用阵容与实际国家队在一档大赛中的预测效率对比",
            caption = "更换为客观 CBA VORP 最优阵容能够稳定提供正向但温和的效率提升（+0.13 至 +0.26 EFF/40），凸显国内选拔公信力提升空间与联赛本身天花板受限的双重现实。",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8"]);
            number = "图 8",
            title = "四任主帅周期选材偏离趋势与对手世界排名对胜率的决定性影响",
            caption = "左图呈现从李楠（2019）经杜锋、乔尔杰维奇到郭士强时代入选国手 CBA 排名中位线的演进；右图表明中国男篮单届胜率几乎完全由对手平均世界排名决定，在世界第 29 虚线左侧（世界强队区间）胜率明显偏低。",
        ),
    ]

    # Section 7: Case Studies, Non-CBA & 2026 Leaderboard
    prof_rows = [
        [
            r["player_name_zh"],
            _nt_zh_pos(r["position_group"]),
            string(Int(round(Float64(r["n_hi_games"]))), " 场 (", _nt_fmt_num(r["total_hi_mins"]; digits = 0), " 分)"),
            string("第 ", Int(round(Float64(r["cba_rank_vorp"]))), " 名"),
            _nt_fmt_num(r["cba_eff40"]; digits = 1),
            _nt_fmt_num(r["fiba_hi_eff40"]; digits = 1),
            _nt_fmt_num(r["eff40_diff"]; digits = 1, signed = true),
            string(_nt_fmt_pct(r["cba_ts"]), " → ", _nt_fmt_pct(r["fiba_hi_ts"])),
        ] for r in first(nt_prof, min(14, length(nt_prof)))
    ]

    rec_rows = [
        [
            r["player_name_zh"],
            _nt_zh_pos(r["position_group"]),
            string(Int(round(Float64(r["n_snub_windows"]))), " 次"),
            string("第 ", Int(round(Float64(r["best_rank_vorp"]))), " 名 / 效率第 ", Int(round(Float64(r["best_rank_eff"])))),
            _nt_fmt_num(r["mean_ppg"]; digits = 1),
            _nt_fmt_pct(r["mean_ts"]),
            _nt_fmt_num(r["mean_vorp"]; digits = 1),
        ] for r in first(rec_snubs, min(8, length(rec_snubs)))
    ]

    non_cba_rows = [
        [
            r["player_name_zh"],
            r["pathway"] == "Naturalized" ? "归化球员 (NBA 体系)" : "海外培养 (NCAA 体系)",
            r["competition_name"],
            _nt_zh_pos(r["position_group"]),
            string(Int(round(Float64(r["games"]))), " 场 / ", _nt_fmt_num(r["mpg"]; digits = 1), " 分"),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["eff_per40"]; digits = 1),
        ] for r in non_cba
    ]

    top26_rows = [
        [
            r["player_name_zh"],
            _nt_zh_pos(r["position_group"]),
            r["team_name"],
            string("第 ", Int(round(Float64(r["rank_vorp"]))), " / 第 ", Int(round(Float64(r["rank_eff"])))),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["pos_z_eff"]; digits = 2, signed = true),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
        ] for r in first(latest_cba, min(10, length(latest_cba)))
    ]

    sec7 = [
        DOM.h2("七、国手高强度硬仗画像、非 CBA 补强路径与 2025–26 战力榜"),
        DOM.p(
            string(
                "最后，表 10 通过个人高强度国际赛事（面对世界/大洋洲及亚洲主要强队）的真实输出回答“谁在 CBA 与国际赛场真正表里如一”。数据印证了极少数的正迁移核心：中锋位置上，胡金秋在高强度比赛中每 40 分钟效率不仅未降反而净增 ",
                _nt_fmt_num(hjq_prof["eff40_diff"]; digits = 1, signed = true),
                "（达 ",
                _nt_fmt_num(hjq_prof["fiba_hi_eff40"]; digits = 1),
                " EFF/40，真实命中率 ",
                _nt_fmt_pct(hjq_prof["fiba_hi_ts"]),
                "），杨瀚森与周琦同样维持了顶级篮下统治力；而在锋线与后卫线上，除了李弘权与赵嘉义凭借高效率无球吃饼保持正向盈余外，其余多数高产外线均有显著跌幅。",
            ),
        ),
        data_table(
            ["球员", "位置", "一/二档强队出场", "对应 CBA 最佳 VORP 排名", "CBA EFF/40", "FIBA 强队 EFF/40", "硬仗涨跌", "真实命中率对比"],
            prof_rows;
            caption = "表 10：国家队主要轮换球员面对世界一、二档强队的跨联赛实际效率表现（按硬仗每40分钟效率排序）。",
        ),
        data_table(
            ["长期健康遗珠", "位置", "健康可用前五落选次数", "最佳双榜排名", "期间场均得分", "期间 TS%", "期间均值 VORP"],
            rec_rows;
            caption = "表 11：2019–2026 年跨窗口期累计落选次数最多的高产本土 CBA 球员。",
        ),
        DOM.p(
            string(
                "当国内联赛效率被系统性压缩时，非 CBA 路径的补充效应在表 12 中显得极为突出。2023 年世界杯的归化锋线李凯尔贡献了全队最稳健的高持球梳理，而 2025 年亚洲杯起由 NCAA 引入的年轻前锋王俊杰打出了高达 ",
                _nt_fmt_num(wjj_prof["eff_per40"]; digits = 1),
                " 的每 40 分钟效率与 ",
                _nt_fmt_pct(wjj_prof["ts_pct"]),
                " 的真实命中率——直观证明了海外高对抗体系培养出的年轻侧翼在接轨 FIBA 身体强度方面的天然优势。",
            ),
        ),
        data_table(
            ["球员", "培养/准入路径", "赛事", "位置", "出场 / 场均时间", "场均得分", "TS%", "FIBA EFF/40"],
            non_cba_rows;
            caption = "表 12：非 CBA 路径（归化与 NCAA 海外培养）国手在 FIBA 正式比赛中的单独分层评估。",
        ),
        DOM.p(
            string(
                "立足最新的 ",
                ds["cba_seasons_max"],
                " 赛季 CBA 战绩快照（表 13），当前国内本土战力金字塔尖由",
                latest_cba[1]["player_name_zh"],
                "、",
                latest_cba[2]["player_name_zh"],
                "、",
                latest_cba[3]["player_name_zh"],
                "、",
                latest_cba[4]["player_name_zh"],
                " 与 ",
                latest_cba[5]["player_name_zh"],
                " 领衔——一份兼顾效率含金量、年龄结构与现代空间属性的数据化国家队观察大名单由此清晰勾勒。",
            ),
        ),
        data_table(
            ["球员", "位置", "当前效力俱乐部", "VORP / 效率同位置排名", "场均得分", "TS%", "位置 z 分", "国内 VORP"],
            top26_rows;
            caption = string("表 13：", ds["cba_seasons_max"], " 赛季（2025–26）CBA 本土国内球员 VORP 前十实时榜单。"),
        ),
    ]

    # Section 8: Limitations & Conclusion
    sec8 = [
        DOM.h2("八、研究局限与综合启示"),
        callout_box(
            "方法学边界与未观测变量说明",
            [
                "1. 体能、横移速度与无球防守未被完全编码：CBA 基础技术统计无法直接反映国际大赛最残酷的外线一对一防持球能力与防挡拆挤过能力，这也是部分身材单薄的纯得分后卫落选但蓝领 3D 侧翼入选的潜在战术理据。",
                "2. 集训内部评估与短窗口化学反应：本文检验的是各期 FIBA 官方终选 12 人大名单与出场记录，并未包括未进入最终正赛的初期 20 人集训队淘汰信息。",
                "3. 联赛结构性改革方向：数据显示，真正压制中国男篮国际竞争力的，不只是“漏选了谁”，更是 CBA 常规赛高强度身体对抗频率与本土外线持球高压决策环境的整体不足。提高选材透明度与客观战力权重可以显著改善窗口期稳定性并杜绝结构性遗珠，但重返世界大赛赢球区间仍必须依赖更深层次的高水平留洋输出与本土联赛对抗升级。",
            ];
            kind = :caution,
        ),
    ]

    return vcat(
        [hero],
        [DOM.article(kpis, verdict, sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8...)],
    )
end
