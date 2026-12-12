module BasketballMakieExt

using Basketball
using Basketball.Shooting
using Basketball.Possession
using Basketball.HotHand
using Basketball.Accuracy
using Basketball.NationalTeam
using Basketball.Gravity
using Basketball.Kuminga
using DataFrames
using LogExpFunctions
using Makie
using MixedModels
using Statistics

const PALETTE = (
    cobalt = Makie.RGBf(0.00, 0.45, 0.70),
    vermilion = Makie.RGBf(0.84, 0.37, 0.00),
    teal = Makie.RGBf(0.00, 0.62, 0.45),
    mauve = Makie.RGBf(0.80, 0.47, 0.65),
    amber = Makie.RGBf(0.90, 0.62, 0.00),
    slate = Makie.RGBf(0.18, 0.24, 0.31),
    muted = Makie.RGBf(0.55, 0.60, 0.66),
    grid = Makie.RGBf(0.90, 0.92, 0.94),
)

const PALETTE_LIST = [
    PALETTE.cobalt,
    PALETTE.vermilion,
    PALETTE.teal,
    PALETTE.mauve,
    PALETTE.amber,
    PALETTE.slate,
]

function basketball_theme()
    return Theme(
        backgroundcolor = :white,
        fontsize = 13,
        Axis = (
            backgroundcolor = :white,
            topspinevisible = false,
            rightspinevisible = false,
            leftspinecolor = PALETTE.muted,
            bottomspinecolor = PALETTE.muted,
            xgridcolor = PALETTE.grid,
            ygridcolor = PALETTE.grid,
            xgridwidth = 1,
            ygridwidth = 1,
            xtickcolor = PALETTE.muted,
            ytickcolor = PALETTE.muted,
            titlealign = :left,
            titlesize = 15,
            subtitlecolor = PALETTE.muted,
            subtitlesize = 12,
            xlabelsize = 13,
            ylabelsize = 13,
        ),
        Legend = (
            framevisible = false,
            labelsize = 11,
            titlesize = 12,
            padding = (4, 4, 4, 4),
        ),
    )
end

include("shooting_plots.jl")
include("possession_plots.jl")
include("hothand_plots.jl")
include("accuracy_plots.jl")
include("nationalteam_plots.jl")
include("gravity_plots.jl")
include("kuminga_plots.jl")

end # module BasketballMakieExt
