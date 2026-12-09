@testset "Data Layer & Parquet I/O" begin
    @testset "Position & Era Normalization" begin
        @test normalize_position("PG-SG") == "PG"
        @test normalize_position("F-C") == "F-C"
        @test normalize_position("Guard") == "G"
        @test normalize_position(missing) == "UNK"

        @test position_to_group("PG") == "Guard"
        @test position_to_group("G-F") == "Guard"
        @test position_to_group("SF") == "Forward"
        @test position_to_group("PF") == "Forward"
        @test position_to_group("F-C") == "Forward"
        @test position_to_group("C") == "Center"
        @test position_to_group("UNK") == "Unknown"

        @test season_string(2025) == "2024-25"
        @test season_string(2000) == "1999-00"
        @test season_era(1998) == "ISO Era (1995-2004)"
        @test season_era(2024) == "Modern 3PT (2015+)"
    end

    @testset "Parquet Round-Trip & Schema Validation" begin
        rng = MersenneTwister(42)
        df = simulate_shooting_careers(; n_players = 40, max_seasons = 6, rng = rng)
        # Introduce a missing age value to test nullable Int Parquet round-trip
        df.age[3] = missing

        @test validate_seasons(df)
        for col in canonical_schema()
            @test hasproperty(df, col)
        end

        mktempdir() do tmpdir
            p = joinpath(tmpdir, "seasons.parquet")
            save_seasons(p, df)
            @test isfile(p)
            df2 = load_seasons(p)
            @test nrow(df2) == nrow(df)
            @test ismissing(df2.age[3])
            @test df2.player_id == df.player_id
            @test df2.ftm == df.ftm
            @test df2.fta == df.fta
            @test df2.rookie_observed == df.rookie_observed
        end
    end

    @testset "Basketball-Reference CSV Import & Multi-Team Deduplication" begin
        csv_content = """
        player_id,player,season,lg,age,pos,tm,g,mp,fg,fga,x3p,x3pa,ft,fta,pts
        p01,Alex Shooter*,2018,NBA,20,PG,BOS,70,2100,300,650,90,250,140,180,830
        p01,Alex Shooter,2019,NBA,21,PG,TOT,75,2400,360,760,115,300,170,210,1005
        p01,Alex Shooter,2019,NBA,21,PG,BOS,40,1250,190,400,60,160,90,110,530
        p01,Alex Shooter,2019,NBA,21,PG,MIA,35,1150,170,360,55,140,80,100,475
        p01,Alex Shooter,2021,NBA,23,PG,MIA,68,2200,350,720,125,310,165,200,990
        p02,Ben Traded,2018,NBA,22,C,NYK,30,600,80,150,0,2,40,65,200
        p02,Ben Traded,2018,NBA,22,C,LAL,25,500,70,130,1,3,35,55,176
        p03,Old ABA,1975,ABA,24,SF,KEN,80,2800,500,1000,10,40,200,250,1210
        """
        mktempdir() do tmpdir
            csv_path = joinpath(tmpdir, "bref.csv")
            pq_path = joinpath(tmpdir, "bref.parquet")
            write(csv_path, csv_content)

            df = import_bref_csv(csv_path; parquet_out = pq_path)
            @test isfile(pq_path)
            # ABA player filtered out; p01 has 3 seasons (2018, 2019 TOT, 2021); p02 summed to 1 season
            @test nrow(df) == 4

            p01 = filter(r -> r.player_id == "p01", df)
            @test nrow(p01) == 3
            @test p01.player_name[1] == "Alex Shooter" # Hall-of-Fame asterisk stripped
            # 2019 kept TOT row (210 FTA), NOT double-counted
            row_2019 = filter(r -> r.season == 2019, p01)[1, :]
            @test row_2019.fta == 210
            @test row_2019.ftm == 170
            # Missed 2020 injury year: in 2021 experience = 4, seasons_played = 3!
            row_2021 = filter(r -> r.season == 2021, p01)[1, :]
            @test row_2021.experience == 4
            @test row_2021.seasons_played == 3
            @test row_2021.career_length == 3

            # p02 had no TOT row -> splits summed cleanly
            p02 = filter(r -> r.player_id == "p02", df)[1, :]
            @test p02.fta == 120
            @test p02.ftm == 75
            @test p02.games == 55
        end
    end

    @testset "Left-Censoring Veteran Guard" begin
        df = DataFrame(
            player_id = ["vet1", "vet1", "rook1", "rook1"],
            player_name = ["Veteran", "Veteran", "Rookie", "Rookie"],
            season = [1997, 1998, 1998, 1999],
            age = [33, 34, 20, 21],
            rookie_season = [1985, 1985, 1998, 1998],
            position = ["SG", "SG", "PG", "PG"],
            games = [82, 82, 70, 78],
            minutes = [3100.0, 3180.0, 2100.0, 2600.0],
            fgm = [900, 880, 300, 400],
            fga = [1850, 1890, 700, 880],
            fg3m = [110, 30, 80, 110],
            fg3a = [295, 125, 230, 290],
            ftm = [480, 560, 150, 220],
            fta = [575, 710, 200, 275],
            points = [2390, 2350, 830, 1130],
        )
        enrich_career_columns!(df; min_observed_season = 1997)
        vet = filter(r -> r.player_id == "vet1", df)
        rook = filter(r -> r.player_id == "rook1", df)
        @test vet.experience == [13, 14]
        @test all(.!vet.rookie_observed)
        @test vet.entry_age[1] == 21
        @test rook.experience == [1, 2]
        @test all(rook.rookie_observed)
        @test rook.entry_age[1] == 20
    end

    @testset "Tracking Data Simulation & Parquet Round-Trip" begin
        rng = MersenneTwister(123)
        bundle = simulate_possession_seasons(; n_teams = 18, n_seasons = 3, players_per_team = 8, rng = rng)
        @test validate_tracking_data(bundle)
        @test nrow(bundle.team_stats) == 18 * 3 + 16 * 3
        @test any(==("Regular Season"), bundle.team_stats.season_type)
        @test any(==("Playoffs"), bundle.team_stats.season_type)

        mktempdir() do tmpdir
            save_tracking_data(tmpdir, bundle)
            loaded = load_tracking_data(tmpdir)
            @test validate_tracking_data(loaded)
            @test nrow(loaded.player_tracking) == nrow(bundle.player_tracking)
            @test nrow(loaded.player_advanced) == nrow(bundle.player_advanced)
            @test nrow(loaded.team_stats) == nrow(bundle.team_stats)
            @test loaded.team_stats.off_rating == bundle.team_stats.off_rating
        end
    end

    @testset "Play-by-Play Shot Simulation & Parquet Round-Trip" begin
        rng = MersenneTwister(321)
        shots = simulate_hothand_season(; n_players = 12, n_games_per_player = 10, rng = rng)
        @test validate_pbp_shots(shots)
        @test any(==("Stephen Curry"), shots.player_name)
        @test any(==("Giannis Antetokounmpo"), shots.player_name)
        @test any(==(1), shots.points_attempted)
        @test any(==(2), shots.points_attempted)
        @test any(==(3), shots.points_attempted)

        mktempdir() do tmpdir
            pq = joinpath(tmpdir, "pbp_shots.parquet")
            save_pbp_shots(pq, shots)
            @test isfile(pq)
            loaded = load_pbp_shots(pq)
            @test validate_pbp_shots(loaded)
            @test nrow(loaded) == nrow(shots)
            @test loaded.made == shots.made
            @test loaded.points_attempted == shots.points_attempted
            @test loaded.player_name == shots.player_name
        end
    end
end
