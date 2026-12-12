using Test
using Aqua
using Basketball
using Basketball.Shooting
using Basketball.Possession
using Basketball.HotHand
using Basketball.Accuracy
using Basketball.NationalTeam
using Basketball.Gravity
using Basketball.Kuminga
using DataFrames
using Random
using Statistics

@testset "Basketball.jl" begin
    @testset "Aqua.jl Package Quality" begin
        Aqua.test_all(Basketball; ambiguities = false)
    end

    include("test_data.jl")
    include("test_shooting_diagnostics.jl")
    include("test_shooting_models.jl")
    include("test_shooting_plots.jl")
    include("test_possession_models.jl")
    include("test_possession_plots.jl")
    include("test_hothand_models.jl")
    include("test_hothand_plots.jl")
    include("test_accuracy_models.jl")
    include("test_accuracy_plots.jl")
    include("test_nationalteam_models.jl")
    include("test_nationalteam_plots.jl")
    include("test_gravity_models.jl")
    include("test_gravity_plots.jl")
    include("test_kuminga_models.jl")
    include("test_kuminga_plots.jl")
end
