# SPDX-License-Identifier: MPL-2.0
# End-to-end tests: build a position, play it, evaluate it, and export it.

using Test
using HackenbushGames

@testset "E2E Pipeline Tests" begin

    # Does `player`, moving first, win under normal play?
    other(player) = player == :left ? :right : :left
    wins(g, player) = any(o -> !wins(o, other(player)), moves(g, player))

    @testset "Red-Blue game: value predicts the winner" begin
        for (colors, winner) in ((
                [Blue, Red, Blue] => :left,
                [Red, Blue] => :right,
            ))
            g = simple_stalk(colors)
            value = game_value(g)
            @test value == stalk_value(colors)
            @test (value > 0) == (winner == :left)
            @test wins(g, winner)
            @test !wins(g, other(winner))
        end

        # A position plus its colour-swapped copy is worth zero.
        swap(e) = Edge(e.u, e.v, e.color == Blue ? Red : e.color == Red ? Blue : Green)
        g = HackenbushGraph([Edge(0, 1, Blue), Edge(1, 2, Red), Edge(1, 3, Blue)], [0])
        total = game_sum(g, HackenbushGraph(map(swap, g.edges), g.ground))
        @test game_value(total) == 0
        @test !wins(total, :left) && !wins(total, :right)
    end

    @testset "Green game: Grundy number predicts the winner" begin
        # Three stalks play as nim heaps.
        for heaps in ((1, 2, 3), (1, 2, 2), (2, 2, 0))
            stalks = [simple_stalk(fill(Green, h)) for h in heaps]
            g = reduce(game_sum, stalks)
            @test green_grundy(g) == nim_sum(collect(heaps))
            @test wins(g, :left) == (green_grundy(g) != 0)
        end
        # Two equal branches on a stem cancel (colon principle).
        tree = HackenbushGraph([Edge(0, 1, Green), Edge(1, 2, Green), Edge(1, 3, Green)], [0])
        @test green_grundy(tree) == 1
    end

    @testset "Cut, prune, export" begin
        g = HackenbushGraph([Edge(0, 1, Blue), Edge(1, 2, Red), Edge(0, 3, Green)], [0])
        after = cut_edge(g, 1)
        @test after.edges == [Edge(0, 3, Green)]     # the red edge falls too
        @test length(moves(g, :left)) == 2           # blue and green
        @test length(moves(g, :right)) == 2          # red and green
        @test game_value(g) === nothing              # a lone green edge is not a number

        @test count("--", to_graphviz(g)) == 3
        @test occursin("color=red", to_graphviz(g))
        @test occursin("2: 1 - 2 [R]", to_ascii(g))
        @test count("--", to_graphviz(after)) == 1
    end
end
