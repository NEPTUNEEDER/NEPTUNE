# CONTRIBUTING TO NEPTUNE

NEPTUNE is an independent native compatibility runtime.

the objective is not to produce impressive demonstrations or accumulate features. the objective is correct execution on real hardware.

we build what the machine needs. nothing more.

## Engineering Philosophy

- correctness before performance
- performance before convenience
- evidence before claims
- simplicity before abstraction
- native execution before unnecessary emulation
- machine state before assumptions
- measured results before speculation

complexity is a cost. every layer must justify its existence.

## Before Writing Code

understand the existing system before changing it.

read the source. inspect the binary. trace execution. identify the actual failure. understand the hardware boundary.

do not introduce another abstraction just because the existing problem is difficult.

solve the problem. do not build a framework around it.

## Contribution Standards

all contributions must:

- solve a defined technical problem
- preserve existing working behavior
- respect subsystem boundaries and ABI contracts
- handle failure states explicitly
- avoid unnecessary dependencies
- remain readable and maintainable
- include reproducible verification

do not hide incomplete implementations behind successful return values.

do not introduce dummy implementations that pretend to work.

do not mark unsupported behavior as implemented.

## Low-Level Engineering

NEPTUNE operates close to the machine.

contributors working on CPU execution, memory, GPU translation, shaders, binary formats or native system interfaces must understand the underlying behavior of those systems.

inspect the bytes.

inspect the registers.

inspect the memory.

inspect the execution path.

the machine does not care about architectural diagrams.

## Performance

optimization without measurement is speculation.

performance changes must include:

- baseline measurements
- measurements after the change
- hardware and driver information
- identical test conditions
- correctness verification

do not sacrifice correctness for a benchmark.

do not claim performance improvements without reproducible measurements.

## Verification

compilation is not correctness.

a passing unit test is not hardware compatibility.

a rendered frame is not gameplay.

a successful boot is not stability.

report what was actually observed.

distinguish between:

- static verification
- isolated subsystem testing
- simulated execution
- native execution
- physical hardware verification
- actual gameplay verification

unverified behavior must remain unverified until evidence proves otherwise.

## Bug Reports

provide enough information to reproduce the failure.

include the NEPTUNE revision, hardware configuration, operating system, driver version, reproduction steps, relevant logs and observed behavior.

memory addresses, register dumps, stack traces and binary offsets are valuable when available.

a precise failure report is more useful than a thousand lines of speculation.

## Pull Requests

keep changes focused.

explain:

- what was broken
- why it was broken
- what changed
- how the change was verified
- what remains unverified

do not mix unrelated refactoring with functional changes.

do not submit generated code that you cannot explain or maintain.

the contributor is responsible for every submitted line regardless of how it was produced.

## Clean Engineering

NEPTUNE does not accept contributions containing unauthorized proprietary source code, copyrighted game assets, leaked SDKs, private encryption keys or unlawfully obtained material.

use independently developed implementations, lawful research and properly attributed dependencies.

preserve technical provenance.

## Things We Do Not Need

- feature inflation
- abstraction for the sake of abstraction
- unnecessary compatibility layers
- dependency accumulation
- cosmetic refactoring
- fabricated benchmarks
- fake completion reports
- unsupported compatibility claims

a smaller working system is worth more than a larger broken one.

## The Standard

NEPTUNE is built by people who want to understand the machine rather than hide it.

you do not need to know everything.

you need to understand what you change and prove that it works.

we compete through engineering. not through claims.

**THE OUTSIDER. THE RECONSTRUCTOR. THE MACHINE.**
