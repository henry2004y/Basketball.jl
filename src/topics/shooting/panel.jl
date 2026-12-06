# Modeling panel preparation for shooting improvement analyses

"""
    metric_columns(metric::Symbol) -> Tuple{Symbol, Symbol}

Map a shooting metric symbol to its `(makes_col, attempts_col)` pair:
- `:ft` -> `(:ftm, :fta)`
- `:fg3` -> `(:fg3m, :fg3a)`
- `:fg2` -> `(:fg2m, :fg2a)`
- `:fg` -> `(:fgm, :fga)`
- `:three_par` -> `(:fg3a, :fga)` (three-point attempt rate as a binomial proportion)
"""
function metric_columns(metric::Symbol)::Tuple{Symbol, Symbol}
    if metric == :ft
        return (:ftm, :fta)
    elseif metric == :fg3
        return (:fg3m, :fg3a)
    elseif metric == :fg2
        return (:fg2m, :fg2a)
    elseif metric == :fg
        return (:fgm, :fga)
    elseif metric == :three_par
        return (:fg3a, :fga)
    else
        throw(
            ArgumentError(
                "Unknown metric :$metric. Expected one of :ft, :fg3, :fg2, :fg, :three_par.",
            ),
        )
    end
end

"""
    metric_label(metric::Symbol) -> String

Return a human-readable basketball label for a metric symbol.
"""
function metric_label(metric::Symbol)::String
    if metric == :ft
        return "FT%"
    elseif metric == :fg3
        return "3P%"
    elseif metric == :fg2
        return "2P%"
    elseif metric == :fg
        return "FG%"
    elseif metric == :three_par
        return "3PAr"
    else
        return String(metric)
    end
end

"""
    prepare_shooting_panel(df::AbstractDataFrame; kwargs...) -> DataFrame

Construct a modeling-ready longitudinal panel for Binomial GLMM estimation and diagnostics.

# Keywords
- `metric::Symbol = :ft`: Target binomial proportion (`:ft`, `:fg3`, `:fg2`, `:fg`, `:three_par`).
- `min_attempts::Int = 1`: Minimum attempts in a season to include that player-season row.
- `min_career_seasons::Int = 1`: Minimum qualifying seasons per player in the panel.
- `max_experience::Int = 15`: Cap NBA experience year to avoid extreme late-career sparsity.
- `complete_careers_only::Bool = false`: If `true`, retain only players whose rookie season
  was observed (`rookie_observed == true`).
- `season_range = nothing`: Optional `UnitRange{Int}` or collection of seasons to include.
- `require_age::Bool = false`: Drop rows missing `age` or `entry_age`.
- `require_position::Bool = false`: Drop rows with `position_group == "Unknown"`.
"""
function prepare_shooting_panel(
    df::AbstractDataFrame;
    metric::Symbol = :ft,
    min_attempts::Int = 1,
    min_career_seasons::Int = 1,
    max_experience::Int = 15,
    complete_careers_only::Bool = false,
    season_range = nothing,
    require_age::Bool = false,
    require_position::Bool = false,
)::DataFrame
    makes_col, att_col = metric_columns(metric)
    sub = DataFrame(df; copycols = true)

    filter!(sub) do r
        att = r[att_col]
        ok = (att >= min_attempts) && (1 <= r.experience <= max_experience)
        if complete_careers_only
            ok = ok && r.rookie_observed
        end
        if !isnothing(season_range)
            ok = ok && (r.season in season_range)
        end
        if require_age
            ok = ok && !ismissing(r.age) && !ismissing(r.entry_age)
        end
        if require_position
            ok = ok && (r.position_group != "Unknown")
        end
        ok
    end

    if min_career_seasons > 1 && nrow(sub) > 0
        counts = combine(groupby(sub, :player_id), nrow => :_n_obs)
        keep_ids = Set(counts.player_id[counts._n_obs .>= min_career_seasons])
        filter!(r -> r.player_id in keep_ids, sub)
    end

    sort!(sub, [:player_id, :season])
    n = nrow(sub)

    sub.makes = Int.(sub[!, makes_col])
    sub.attempts = Int.(sub[!, att_col])
    sub.attempts_f = Float64.(sub.attempts)
    sub.pct = sub.makes ./ sub.attempts_f

    sub.exp_c = Float64.(sub.experience .- 1)
    sub.log_exp = log.(Float64.(sub.experience))
    sub.exp_sq = sub.exp_c .^ 2
    sub.exp_factor = ["Y" * lpad(e, 2, '0') for e in sub.experience]

    sub.season_c = (Float64.(sub.season) .- 2010.0) ./ 10.0
    sub.season_id = string.(sub.season)
    sub.obs_id = ["obs_" * string(i) for i in 1:n]

    age_c = Vector{Union{Missing, Float64}}(undef, n)
    age_sq = Vector{Union{Missing, Float64}}(undef, n)
    entry_age_c = Vector{Union{Missing, Float64}}(undef, n)
    for i in 1:n
        a = sub.age[i]
        ea = sub.entry_age[i]
        if ismissing(a)
            age_c[i] = missing
            age_sq[i] = missing
        else
            ac = Float64(a) - 25.0
            age_c[i] = ac
            age_sq[i] = ac^2
        end
        entry_age_c[i] = ismissing(ea) ? missing : Float64(ea) - 21.0
    end
    sub.age_c = age_c
    sub.age_sq = age_sq
    sub.entry_age_c = entry_age_c

    sub.log_attempts = log1p.(sub.attempts_f)
    sub.three_par = [sub.fga[i] > 0 ? sub.fg3a[i] / Float64(sub.fga[i]) : 0.0 for i in 1:n]
    sub.attempts_per36 = [
        sub.minutes[i] > 0.0 ? sub.attempts_f[i] * 36.0 / sub.minutes[i] : 0.0 for i in 1:n
    ]

    return sub
end
