# SPDX-FileCopyrightText: © 2021 Michael Goerz <mail@michaelgoerz.net>
#
# SPDX-License-Identifier: MIT

using Test

using QuantumControl: Trajectory, propagate_trajectory, hamiltonian
using QuantumControl: init_prop_trajectory, propagate_trajectories
import QuantumPropagators
using QuantumPropagators: Cheby, ExpProp, propagate
using QuantumPropagators.Controls: substitute, get_controls
using QuantumControlTestUtils.RandomObjects: random_state_vector, random_dynamic_generator
using StableRNGs
using LinearAlgebra: norm
using IOCapture

using TestingUtilities: @Test  # better for string comparison

@testset "Trajectory instantiation" begin

    rng = StableRNG(3143161815)
    N = 10
    Ψ₀ = random_state_vector(N; rng)
    Ψtgt = random_state_vector(N; rng)
    tlist = [0.0, 1.0]
    H = hamiltonian(random_dynamic_generator(N, tlist)...)

    traj = Trajectory(Ψ₀, H)
    @test startswith(repr(traj), "Trajectory(ComplexF64[")
    repl_repr = repr("text/plain", traj; context = (:limit => true))
    @test contains(repl_repr, "initial_state: 10-element Vector{ComplexF64}")
    @test contains(repl_repr, "generator: Generator with 2 ops and 1 amplitudes")
    @test contains(repl_repr, "target_state: Nothing")
    @test summary(traj) ==
          "Trajectory with 10-element Vector{ComplexF64} initial state, Generator with 2 ops and 1 amplitudes, no target state"

    # with target state
    traj = Trajectory(Ψ₀, H; target_state = Ψtgt)
    @test startswith(repr(traj), "Trajectory(ComplexF64[")
    repl_repr = repr("text/plain", traj; context = (:limit => true))
    @test contains(repl_repr, "target_state: 10-element Vector{ComplexF64}")
    @test summary(traj) ==
          "Trajectory with 10-element Vector{ComplexF64} initial state, Generator with 2 ops and 1 amplitudes, 10-element Vector{ComplexF64} target state"

    # with weight
    traj = Trajectory(Ψ₀, H; weight = 0.3)
    @test startswith(repr(traj), "Trajectory(ComplexF64[")
    repl_repr = repr("text/plain", traj; context = (:limit => true))
    @test contains(repl_repr, "weight: 0.3")
    @test summary(traj) ==
          "Trajectory with 10-element Vector{ComplexF64} initial state, Generator with 2 ops and 1 amplitudes, no target state, weight=0.3"

    # with extra data
    traj = Trajectory(
        Ψ₀,
        H;
        weight = 0.3,
        note = "Note",
        prop_inplace = false,
        prop_method = Cheby,
        prop_specrange_method = :manual
    )
    @test startswith(repr(traj), "Trajectory(ComplexF64[")
    repl_repr = repr("text/plain", traj; context = (:limit => true))
    @test contains(repl_repr, r"prop_method: .*.Cheby")
    @test contains(repl_repr, "note: \"Note\"")
    @test contains(repl_repr, "prop_specrange_method: :manual")
    @test contains(repl_repr, "prop_inplace: false")
    @test summary(traj) ==
          "Trajectory with 10-element Vector{ComplexF64} initial state, Generator with 2 ops and 1 amplitudes, no target state, weight=0.3 and 4 extra kwargs"

    vec = [traj, traj]
    repl_repr = repr("text/plain", vec; context = (:limit => true))
    @test contains(repl_repr, "2-element Vector")
    @test contains(repl_repr, "Trajectory with 10-element Vector{ComplexF64} initial state")

end


@testset "Trajectory substitution" begin

    rng = StableRNG(3143161815)
    N = 10
    Ψ₀ = random_state_vector(N; rng)
    Ψtgt = random_state_vector(N; rng)
    tlist = [0.0, 1.0]
    ϵ1(t) = 0.0
    ϵ2(t) = 1.0
    H = hamiltonian(random_dynamic_generator(N, tlist; amplitudes = [ϵ1])...)

    traj = Trajectory(Ψ₀, H)
    @test get_controls([traj]) == (ϵ1,)
    traj2 = substitute(traj, IdDict(ϵ1 => ϵ2))
    @test get_controls([traj2]) == (ϵ2,)

    trajs = [traj, traj2]
    @test get_controls(trajs) == (ϵ1, ϵ2)
    trajs2 = substitute(trajs, IdDict(ϵ1 => ϵ2))
    @test get_controls(trajs2) == (ϵ2,)

end


@testset "Trajectory propagation" begin

    rng = StableRNG(3143161815)
    N = 10
    Ψ₀ = random_state_vector(N; rng)
    Ψtgt = random_state_vector(N; rng)
    tlist = [0.0, 0.5, 1.0]
    H = hamiltonian(random_dynamic_generator(N, tlist)...)

    traj = Trajectory(Ψ₀, H)
    captured = IOCapture.capture(rethrow = Union{}) do
        propagate_trajectory(traj, tlist)
    end
    @test captured.value isa UndefKeywordError
    @test contains(captured.output, "Cannot initialize propagation for trajectory")
    @test contains(captured.output, "keyword argument `method` not assigned")

    Ψout = propagate_trajectory(traj, tlist, method = Cheby)
    @test Ψout isa Vector{ComplexF64}
    @test abs(1.0 - norm(Ψout)) < 1e-12

    traj = Trajectory(Ψ₀, H; prop_method = Cheby)
    captured = IOCapture.capture(rethrow = Union{}, passthrough = false) do
        propagate_trajectory(traj, tlist; verbose = true)
    end
    Ψout2 = captured.value
    @test norm(Ψout2 - Ψout) < 1e-12
    @test contains(captured.output, "Info: Initializing propagator for trajectory")
    @test contains(captured.output, r":method => .*.Cheby")

end


# A propagation method that rejects every keyword argument that it does not
# know. This is what the ODE solvers of `OrdinaryDiffEq` do: `init_prop` can
# only take the arguments of its method, not those of `propagate`.
module StrictExpProp end

function QuantumPropagators.init_prop(
    state,
    generator,
    tlist,
    method::Val{:StrictExpProp};
    inplace = true,
    backward = false,
    verbose = false,
    piecewise = nothing,
    pwc = nothing,
    kwargs...
)
    if !isempty(kwargs)
        msg = "Unrecognized keyword arguments: $(collect(keys(kwargs)))"
        throw(ArgumentError(msg))
    end
    return QuantumPropagators.init_prop(
        state,
        generator,
        tlist,
        Val(:ExpProp);
        inplace,
        backward,
        verbose
    )
end


@testset "Arguments of `propagate` are not passed to `init_prop`" begin

    rng = StableRNG(3143161815)
    N = 10
    tlist = collect(range(0, 1; length = 6))
    H = hamiltonian(random_dynamic_generator(N, tlist)...)
    states = [random_state_vector(N; rng) for _ = 1:3]
    method = StrictExpProp
    norms(Ψ) = norm(Ψ)
    observables = (norms,)

    Ψ₀ = states[1]
    expected = propagate(Ψ₀, H, tlist; method = ExpProp)
    expected_storage = propagate(Ψ₀, H, tlist; method = ExpProp, storage = true)
    @test size(expected_storage) == (N, length(tlist))

    # The method itself rejects the arguments
    @test_throws ArgumentError QuantumPropagators.init_prop(
        Ψ₀,
        H,
        tlist;
        method,
        callback = nothing
    )

    # Explicit keyword arguments
    traj = Trajectory(Ψ₀, H)
    @test norm(propagate_trajectory(traj, tlist; method) - expected) < 1e-12
    storage = propagate_trajectory(traj, tlist; method, storage = true)
    @test norm(storage - expected_storage) < 1e-12
    calls = Int64[]
    callback = (propagator, observables) -> push!(calls, length(calls) + 1)
    data = propagate_trajectory(
        traj,
        tlist;
        method,
        storage = true,
        observables,
        show_progress = false,
        callback
    )
    @test data isa Vector{Float64}
    @test all(abs.(data .- 1) .< 1e-12)
    @test calls == 1:(length(tlist)-1)

    # Properties of the trajectory
    empty!(calls)
    traj = Trajectory(
        Ψ₀,
        H;
        prop_method = method,
        prop_storage = true,
        prop_observables = observables,
        prop_show_progress = false,
        prop_callback = callback
    )
    data = propagate_trajectory(traj, tlist)
    @test data isa Vector{Float64}
    @test all(abs.(data .- 1) .< 1e-12)
    @test calls == 1:(length(tlist)-1)
    # An explicit keyword argument overrides the property
    Ψ = propagate_trajectory(traj, tlist; storage = nothing, callback = nothing)
    @test norm(Ψ - expected) < 1e-12
    @test calls == 1:(length(tlist)-1)

    # `init_prop_trajectory` keeps the arguments for the caller
    kwargs_dict = Dict{Symbol,Any}()
    propagator = init_prop_trajectory(traj, tlist; _kwargs_dict = kwargs_dict)
    @test propagator isa QuantumPropagators.AbstractPropagator
    @test kwargs_dict[:callback] === callback
    @test kwargs_dict[:observables] === observables
    @test kwargs_dict[:storage] == true
    @test kwargs_dict[:show_progress] == false
    @test kwargs_dict[:method] === method

    # Several trajectories
    trajectories = [Trajectory(Ψ, H) for Ψ in states]
    expected = [propagate(Ψ, H, tlist; method = ExpProp) for Ψ in states]
    for use_threads in (false, true)
        result = propagate_trajectories(trajectories, tlist; method, use_threads)
        @test length(result) == 3
        @test all(norm(result[k] - expected[k]) < 1e-12 for k = 1:3)
        result =
            propagate_trajectories(trajectories, tlist; method, use_threads, storage = true)
        @test all(size(result[k]) == (N, length(tlist)) for k = 1:3)
        @test all(norm(result[k][:, end] - expected[k]) < 1e-12 for k = 1:3)
        storage = [zeros(ComplexF64, N, length(tlist)) for _ = 1:3]
        result = propagate_trajectories(trajectories, tlist; method, use_threads, storage)
        # With pre-allocated storage, the result is the final state
        @test all(norm(result[k] - expected[k]) < 1e-12 for k = 1:3)
        @test all(norm(storage[k][:, end] - expected[k]) < 1e-12 for k = 1:3)
    end

end
