# Within-game sequential feature engineering & leave-one-game-out (LOGO) skill baselines

function _streak_bucket_label(s::Int)::String
    s == 0 && return "First"
    s <= -3 && return "<=-3"
    s == -2 && return "-2"
    s == -1 && return "-1"
    s == 1 && return "+1"
    s == 2 && return "+2"
    return ">=+3"
end

function _compute_logo_logit(
    player_ids::AbstractVector{<:AbstractString},
    game_ids::AbstractVector{<:AbstractString},
    made::AbstractVector{Bool},
    prior_p::Float64,
    prior_m::Float64,
)::Vector{Float64}
    n = length(player_ids)
    tot_att = Dict{String, Int}()
    tot_mk = Dict{String, Int}()
    pg_att = Dict{Tuple{String, String}, Int}()
    pg_mk = Dict{Tuple{String, String}, Int}()

    for i in 1:n
        pid = player_ids[i]
        gid = game_ids[i]
        m = made[i] ? 1 : 0
        tot_att[pid] = get(tot_att, pid, 0) + 1
        tot_mk[pid] = get(tot_mk, pid, 0) + m
        k = (pid, gid)
        pg_att[k] = get(pg_att, k, 0) + 1
        pg_mk[k] = get(pg_mk, k, 0) + m
    end

    out = Vector{Float64}(undef, n)
    for i in 1:n
        pid = player_ids[i]
        gid = game_ids[i]
        k = (pid, gid)
        other_att = tot_att[pid] - pg_att[k]
        other_mk = tot_mk[pid] - pg_mk[k]
        p_shrunk = clamp((other_mk + prior_m * prior_p) / (other_att + prior_m), 0.03, 0.97)
        out[i] = logit(p_shrunk)
    end
    return out
end

function _compute_logo_split_logit(
    player_ids::AbstractVector{<:AbstractString},
    game_ids::AbstractVector{<:AbstractString},
    made::AbstractVector{Bool},
    is_three::AbstractVector{Bool},
    prior_p2::Float64,
    prior_p3::Float64,
    prior_m::Float64,
)::Vector{Float64}
    n = length(player_ids)
    tot_att2 = Dict{String, Int}()
    tot_mk2 = Dict{String, Int}()
    tot_att3 = Dict{String, Int}()
    tot_mk3 = Dict{String, Int}()
    pg_att2 = Dict{Tuple{String, String}, Int}()
    pg_mk2 = Dict{Tuple{String, String}, Int}()
    pg_att3 = Dict{Tuple{String, String}, Int}()
    pg_mk3 = Dict{Tuple{String, String}, Int}()

    for i in 1:n
        pid = player_ids[i]
        gid = game_ids[i]
        m = made[i] ? 1 : 0
        k = (pid, gid)
        if is_three[i]
            tot_att3[pid] = get(tot_att3, pid, 0) + 1
            tot_mk3[pid] = get(tot_mk3, pid, 0) + m
            pg_att3[k] = get(pg_att3, k, 0) + 1
            pg_mk3[k] = get(pg_mk3, k, 0) + m
        else
            tot_att2[pid] = get(tot_att2, pid, 0) + 1
            tot_mk2[pid] = get(tot_mk2, pid, 0) + m
            pg_att2[k] = get(pg_att2, k, 0) + 1
            pg_mk2[k] = get(pg_mk2, k, 0) + m
        end
    end

    out = Vector{Float64}(undef, n)
    for i in 1:n
        pid = player_ids[i]
        gid = game_ids[i]
        k = (pid, gid)
        if is_three[i]
            oa = get(tot_att3, pid, 0) - get(pg_att3, k, 0)
            om = get(tot_mk3, pid, 0) - get(pg_mk3, k, 0)
            p_shrunk = clamp((om + prior_m * prior_p3) / (oa + prior_m), 0.05, 0.90)
        else
            oa = get(tot_att2, pid, 0) - get(pg_att2, k, 0)
            om = get(tot_mk2, pid, 0) - get(pg_mk2, k, 0)
            p_shrunk = clamp((om + prior_m * prior_p2) / (oa + prior_m), 0.05, 0.90)
        end
        out[i] = logit(p_shrunk)
    end
    return out
end

"""
    build_fg_sequences(shots::AbstractDataFrame; exclude_heaves=true) -> DataFrame

Filter `shots` to field-goal attempts (`points_attempted in (2, 3)`), sort chronologically
within each `(player_id, game_id)`, and construct strictly prior within-game streak
features (`prev_made`, `streak_len`, `streak_bucket`, `prev3_makes`, `sec_since_prev`) plus
leave-one-game-out Empirical Bayes player shooting skill (`logo_skill_logit`,
`logo_split_logit`) so that no outcome from game `g` enters game `g`'s baseline.
"""
function build_fg_sequences(shots::AbstractDataFrame; exclude_heaves::Bool = true)::DataFrame
    df = filter(shots) do r
        r.points_attempted in (2, 3) &&
            !(exclude_heaves && r.shot_dist > 35.0 && r.sec_remaining_qtr <= 3.0)
    end
    sort!(df, [:player_id, :game_id, :play_order])
    n = nrow(df)

    shot_idx = Vector{Int}(undef, n)
    n_shots_game = Vector{Int}(undef, n)
    prev_made = Vector{Int}(undef, n)
    streak_len = Vector{Int}(undef, n)
    streak_bucket = Vector{String}(undef, n)
    prev3_makes = Vector{Int}(undef, n)
    prev3_n = Vector{Int}(undef, n)
    sec_since_prev = Vector{Float64}(undef, n)
    is_three = Bool[df.points_attempted[i] == 3 for i in 1:n]
    is_clutch = Bool[df.period[i] >= 4 && df.sec_remaining_qtr[i] <= 180.0 && abs(df.score_margin[i]) <= 5 for i in 1:n]
    is_end_of_qtr = Bool[df.sec_remaining_qtr[i] <= 4.0 for i in 1:n]

    i = 1
    while i <= n
        pid = df.player_id[i]
        gid = df.game_id[i]
        j = i
        while j < n && df.player_id[j + 1] == pid && df.game_id[j + 1] == gid
            j += 1
        end

        len_g = j - i + 1
        cur_streak = 0
        last_m = -1
        for (k_pos, idx) in enumerate(i:j)
            shot_idx[idx] = k_pos
            n_shots_game[idx] = len_g
            prev_made[idx] = last_m
            streak_len[idx] = cur_streak
            streak_bucket[idx] = _streak_bucket_label(cur_streak)

            if k_pos == 1
                prev3_n[idx] = 0
                prev3_makes[idx] = 0
                sec_since_prev[idx] = NaN
            else
                w_start = max(i, idx - 3)
                prev3_n[idx] = idx - w_start
                prev3_makes[idx] = sum(df.made[w_start:(idx - 1)])
                dt = df.sec_remaining_game[idx - 1] - df.sec_remaining_game[idx]
                sec_since_prev[idx] = dt >= 0.0 ? dt : NaN
            end

            mk = df.made[idx]
            last_m = mk ? 1 : 0
            if mk
                cur_streak = cur_streak >= 0 ? cur_streak + 1 : 1
            else
                cur_streak = cur_streak <= 0 ? cur_streak - 1 : -1
            end
        end
        i = j + 1
    end

    pids = df.player_id
    gids = df.game_id
    mades = collect(Bool, df.made)
    lg_fg = n > 0 ? clamp(mean(mades), 0.25, 0.70) : 0.467
    fg2_m = mades[.!is_three]
    fg3_m = mades[is_three]
    lg_2p = isempty(fg2_m) ? 0.54 : clamp(mean(fg2_m), 0.30, 0.75)
    lg_3p = isempty(fg3_m) ? 0.36 : clamp(mean(fg3_m), 0.20, 0.55)

    logo_skill = _compute_logo_logit(pids, gids, mades, lg_fg, 30.0)
    logo_split = _compute_logo_split_logit(pids, gids, mades, is_three, lg_2p, lg_3p, 30.0)

    out = copy(df)
    out.shot_idx_in_game = shot_idx
    out.n_shots_game = n_shots_game
    out.prev_made = prev_made
    out.streak_len = streak_len
    out.streak_bucket = streak_bucket
    out.prev3_makes = prev3_makes
    out.prev3_n = prev3_n
    out.sec_since_prev = sec_since_prev
    out.is_three = is_three
    out.is_clutch = is_clutch
    out.is_end_of_qtr = is_end_of_qtr
    out.logo_skill_logit = logo_skill
    out.logo_split_logit = logo_split
    return out
end

"""
    build_ft_sequences(shots::AbstractDataFrame) -> DataFrame

Filter `shots` to free-throw attempts (`points_attempted == 1`), sort chronologically
within each `(player_id, game_id)`, and compute sequential FT state (`ft_idx_in_game`,
`n_ft_game`, `prev_ft_made`, `ft_streak_len`, `same_trip`, `is_pair_second`) plus
leave-one-game-out Empirical Bayes FT baseline `logo_ft_logit`.
"""
function build_ft_sequences(shots::AbstractDataFrame)::DataFrame
    df = filter(r -> r.points_attempted == 1, shots)
    sort!(df, [:player_id, :game_id, :play_order])
    n = nrow(df)

    ft_idx = Vector{Int}(undef, n)
    n_ft_game = Vector{Int}(undef, n)
    prev_ft_made = Vector{Int}(undef, n)
    ft_streak_len = Vector{Int}(undef, n)
    same_trip = Vector{Bool}(undef, n)
    is_pair_second = Vector{Bool}(undef, n)
    is_clutch = Bool[df.period[i] >= 4 && df.sec_remaining_qtr[i] <= 180.0 && abs(df.score_margin[i]) <= 5 for i in 1:n]

    i = 1
    while i <= n
        pid = df.player_id[i]
        gid = df.game_id[i]
        j = i
        while j < n && df.player_id[j + 1] == pid && df.game_id[j + 1] == gid
            j += 1
        end

        len_g = j - i + 1
        cur_streak = 0
        last_m = -1
        for (k_pos, idx) in enumerate(i:j)
            ft_idx[idx] = k_pos
            n_ft_game[idx] = len_g
            prev_ft_made[idx] = last_m
            ft_streak_len[idx] = cur_streak

            if k_pos == 1
                same_trip[idx] = false
                is_pair_second[idx] = false
            else
                same_clk = (df.period[idx] == df.period[idx - 1]) &&
                    (abs(df.sec_remaining_qtr[idx] - df.sec_remaining_qtr[idx - 1]) <= 1.0)
                same_trip[idx] = same_clk
                is_pair_second[idx] = same_clk &&
                    (df.ft_slot[idx - 1] == "1_of_2") &&
                    (df.ft_slot[idx] == "2_of_2")
            end

            mk = df.made[idx]
            last_m = mk ? 1 : 0
            if mk
                cur_streak = cur_streak >= 0 ? cur_streak + 1 : 1
            else
                cur_streak = cur_streak <= 0 ? cur_streak - 1 : -1
            end
        end
        i = j + 1
    end

    pids = df.player_id
    gids = df.game_id
    mades = collect(Bool, df.made)
    lg_ft = n > 0 ? clamp(mean(mades), 0.50, 0.90) : 0.78
    logo_ft = _compute_logo_logit(pids, gids, mades, lg_ft, 25.0)

    out = copy(df)
    out.ft_idx_in_game = ft_idx
    out.n_ft_game = n_ft_game
    out.prev_ft_made = prev_ft_made
    out.ft_streak_len = ft_streak_len
    out.same_trip = same_trip
    out.is_pair_second = is_pair_second
    out.is_clutch = is_clutch
    out.logo_ft_logit = logo_ft
    return out
end
