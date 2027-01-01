<!--
SPDX-FileCopyrightText: © 2021 Michael Goerz <mail@michaelgoerz.net>

SPDX-License-Identifier: MIT OR CC0-1.0
-->

# Release Notes

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).


## [Unreleased]

* Fixed: With `for_gradient_optimization=true`, `QuantumControl.Interfaces.check_generator` checked the control derivatives (`get_control_deriv`) only for piecewise-constant propagation, ignoring the keyword arguments `for_pwc` and `for_time_continuous`. A control derivative that could not be evaluated at a time `t`, as required for time-continuous propagation of the gradient (e.g., with QuantumGradientGenerators and an ODE solver), passed the check
* Fixed: `propagate_trajectory` passed the keyword arguments `storage`, `observables`, `show_progress`, and `callback` of `propagate` on to `init_prop`, and `init_prop_trajectory` did the same for the corresponding properties of a trajectory (`prop_storage`, `prop_callback`, …). A propagation method that does not ignore unknown keyword arguments then failed. In particular, `propagate_trajectories` failed for every ODE solver of OrdinaryDiffEq, since it always passes `storage`. These arguments are now used only for the propagation itself


## [v0.12.0] — 2026-11-27

* Added: `get_parameter_deriv(object, block, i)` and `get_parameter_derivs(object, parameters)` in `QuantumControl.Controls` return the derivatives of a control, an amplitude, or a generator with respect to control parameters, identified by a parameter block and an index into it. The author of a `ParameterizedFunction` defines the two-argument method `get_parameter_deriv(control, i)`; amplitudes (via the chain rule) and the built-in `Generator` need no new methods. A derivative reads the parameter values when it is evaluated, so it stays valid while an optimizer mutates the parameters. [[#126], [#127]]
* Added: Parameter derivatives of any order for `CRABFunction`, `VariedFrequencyCRABFunction`, and `StaticParameter` [[#126], [#127]]
* Added: With `for_parameterization=true` and `for_gradient_optimization=true`, `QuantumControl.Interfaces.check_generator` verifies the parameter derivatives of the generator and of its controls against finite differences. The new keyword argument `for_hessian` also verifies second derivatives. [[#126], [#127]]
* Added: `QuantumControl.Controls.combine_parameters` (public, but not exported) from QuantumPropagators, for implementing `get_parameters` for a custom generator type that holds parameter blocks in its own fields [[#126], [#127]]
* Added: Documentation page "Controls and Derivatives" [[#126], [#127]]
* Changed: `QuantumControl.Interfaces.check_control` is now a separate function that extends `QuantumPropagators.Interfaces.check_control` with the keyword arguments `for_gradient_optimization` and `for_hessian`. With `for_parameterization=true` and `for_gradient_optimization=true` (the defaults), it verifies the parameter derivatives of the control against finite differences. Previously, it was identical to the function in QuantumPropagators. A `ParameterizedFunction` without `get_parameter_deriv` now fails this check unless it is called with `for_gradient_optimization=false`. To adapt, define the two-argument method `get_parameter_deriv(control, i)` for the type, or pass `for_gradient_optimization=false` if the control is not meant for gradient-based optimization of its parameters. [[#126], [#127]]
* Changed: `get_parameters` (re-exported from QuantumPropagators 0.10) always returns a flat `ArrayPartition` of the parameter blocks of an object, for a control, a generator, trajectories, or a `ControlProblem`. This is a breaking change. Previously, it returned the block itself for an object with a single block, and `Float64[]` for an object without parameters. For trajectories and a `ControlProblem`, it uses `combine_parameters`, so that every block appears only once. To adapt: code that indexes into the result, iterates over it, or writes to it with `copyto!` needs no change. Code that accesses the values by name (e.g., `get_parameters(problem).A` for a `ComponentVector`) or compares the result with a block must go through the block instead: the `parameters` field of the control that holds it, or an element of the tuple `get_parameters(problem).x` of all blocks. [[#126], [#127]]
* Changed: Requires QuantumPropagators 0.10 [[#126], [#127]]


## [v0.11.7] — 2026-11-26

* Added: `QuantumControl.remove_atexit_save_optimization(hook)` removes the callback registered by `set_atexit_save_optimization`. Optimization methods should call it in a `finally` block instead of using `popfirst!(Base.atexit_hooks)`, so that the callback is removed even if the optimization throws an exception or another `atexit` hook was registered in the meantime. Otherwise, a callback left over from a failed optimization in an interactive session overwrites the output file of `@optimize_or_load` when Julia exits. [[#125]]
* Changed: `set_atexit_save_optimization` returns the registered callback, for use with `remove_atexit_save_optimization` [[#125]]


## [v0.11.6] — 2026-11-23

* Added: `optimize` warns if a keyword argument with the `prop_` prefix (e.g., `prop_method`) overrides a trajectory property with a more specific prefix (e.g., `fw_prop_method`). Keyword arguments take precedence over trajectory properties regardless of prefix; the `optimize` docstring now documents this.
* Fixed: A `callback = nothing` stored in a `ControlProblem` is no longer passed to the optimization method when `optimize` is called with `print_iters = false`. Likewise, `optimize(problem; callback = nothing, print_iters = false)` now disables a callback stored in `problem`.


## [v0.11.5] — 2026-09-16

* Added: Experimental `QuantumControl.DummyOptimization` module with `dummy_control_problem` and the `:dummymethod` optimization method, for testing. This replaces `QuantumControlTestUtils.DummyOptimization`. The module is not part of the public API and is not covered by semantic versioning.


## [v0.11.4] — 2026-06-16

* Added: `J_a_avg_zero`, a running cost that penalizes a non-zero average pulse value [[#109]]
* Added: A derivative for `GuidedAmplitude` [[#107]]
* Added: Support for state-dependent running costs [[#103]]
* Added: Support for optimization gradients with respect to trajectories [[#101]]
* Added: `check_state_kwargs` and `check_generator_kwargs` keyword arguments to `optimize` [[#100]]
* Changed: `J_a_fluence` now also works on non-uniform time grids [[#108]]
* Changed: `J_b` is now evaluated using the trapezoidal rule [[#105]]
* Fixed: Compatibility with Zygote 0.7
* Fixed: Properly declare minimum supported Julia version as 1.10
* Updated: Require `QuantumPropagators v0.9`
* Fixed: Properly declare the minimum supported versions of the `ChainRulesCore`, `FileIO`, `FiniteDifferences`, `JLD2`, and `Zygote` dependencies
* Added: The project now follows the [REUSE specification](https://reuse.software/) for copyright and licensing information, with SPDX headers on all files


## [v0.11.3] — 2025-09-30

* Changed: `make_chi` now introspects `J_T` to determine the default `via` argument [[#90]]


## [v0.11.2] — 2025-08-25

* Changed: Support for JLD2 0.6
* Changed: Documentation improvements


## [v0.11.1] — 2024-09-24

* Added: `AbstractOptimizationResult`, defining the general structure of an optimization result [[#78]]


## [v0.11.0] — 2024-09-04

* Removed: The dependency on `QuantumControlBase`; functionality is now provided directly
* Changed: `grad_J_a` now acts not-in-place


## [v0.10.0] — 2024-07-27

* Added: `QuantumControl.Interfaces.supports_inplace` is now exported
* Changed: The `chi` functions now act not-in-place
* Changed: Normalized the spelling of `PulseParametrization`
* Fixed: The constructor for `ParametrizedAmplitude`


## [v0.9.1] — 2024-04-22

* Added: `check_parameterized` is now exported
* Changed: Improved log messages


## [v0.9.0] — 2024-01-23

* Removed: Krotov and GRAPE are no longer bundled as sub-packages; they are now separate dependencies
* Changed: Renamed "objective" to "trajectory" (`Objective` → `Trajectory`)
* Changed: Automatic-differentiation gradients were moved into an extension module


## [v0.8.3] — 2024-01-17

* Added: Support for the `JULIA_CAPTURE_COLOR` environment variable
* Changed: `@optimize_or_load` now captures output


## [v0.8.2] — 2024-01-08

* Changed: Documentation improvements


## [v0.8.1] — 2023-10-18

* Added: `check_amplitude` is now exported
* Changed: The minimum supported Julia version is now 1.9


## [v0.8.0] — 2023-05-16

* Added: `Interfaces` module with interface-checking routines
* Fixed: Instantiation of `ParametrizedAmplitude` without a shape


## [v0.7.0] — 2023-04-04

* Removed: The dependency on `DrWatson


## [v0.6.2] — 2023-03-19

* Added: `save_optimization` function in the workflows submodule
* Changed: Unpinned Zygote


## [v0.6.1] — 2023-03-15

* Added: References to the documentation
* Changed: Improved error handling in `run_or_load`


## [v0.6.0] — 2023-02-16

* Changed: Major restructuring of the package


## [v0.5.0] — 2022-12-01

* Added: `Controls`, `Amplitudes`, and `PulseParametrizations` submodules
* Changed: Adapted to the new `Generator`/`Operator` structure and the generalized `evaluate`/`substitute` from QuantumPropagators


## [v0.4.0] — 2022-10-02

* Revised: Documentation improvements


## [v0.3.1] — 2022-09-26

* Revised: Documentation updates


## [v0.3.0] — 2022-09-08

* Removed: `get_control_parameters` (temporarily)
* Changed: Adapted to the new QuantumPropagators propagation interface


## [v0.2.0] — 2022-03-23

* Added: Re-export of the `WeylChamber` submodule


## [v0.1.0] — 2022-02-15

Initial public release.

[Unreleased]: https://github.com/JuliaQuantumControl/QuantumControl.jl/compare/v0.12.0..HEAD
[v0.12.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.12.0
[v0.11.7]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.7
[v0.11.6]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.6
[v0.11.5]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.5
[v0.11.4]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.4
[v0.11.3]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.3
[v0.11.2]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.2
[v0.11.1]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.1
[v0.11.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.11.0
[v0.10.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.10.0
[v0.9.1]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.9.1
[v0.9.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.9.0
[v0.8.3]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.8.3
[v0.8.2]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.8.2
[v0.8.1]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.8.1
[v0.8.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.8.0
[v0.7.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.7.0
[v0.6.2]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.6.2
[v0.6.1]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.6.1
[v0.6.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.6.0
[v0.5.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.5.0
[v0.4.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.4.0
[v0.3.1]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.3.1
[v0.3.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.3.0
[v0.2.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.2.0
[v0.1.0]: https://github.com/JuliaQuantumControl/QuantumControl.jl/releases/tag/v0.1.0
[#78]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/78
[#90]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/90
[#100]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/100
[#101]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/101
[#103]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/103
[#105]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/105
[#107]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/107
[#108]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/108
[#109]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/109
[#125]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/125
[#126]: https://github.com/JuliaQuantumControl/QuantumControl.jl/issues/126
[#127]: https://github.com/JuliaQuantumControl/QuantumControl.jl/pull/127
