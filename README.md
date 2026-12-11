# ag-translate

A Claude Code skill that translates algebraic geometry / commutative algebra code between **Julia's OSCAR package**, **Macaulay2** and **SageMath** — OSCAR ↔ Macaulay2 and SageMath ↔ OSCAR, in either direction.

## How it works

See `ag-translate/SKILL.md` for the full workflow. In short: segment the source into blocks → translate each block using the glossary first, live introspection second → propose verification checkpoints per block → run both languages and compare → repair on mismatch (up to 3 attempts) → write output with clearly delimited blocks + a manifest, so a later re-run can re-translate only new/changed material instead of redoing the whole file.

## Installing in Claude Code

```
unzip ag-translate.skill -d ~/.claude/skills/     # if you have the packaged .skill file
# or, from this repo:
cp -r ag-translate ~/.claude/skills/ag-translate
```

(Use a project-local `.claude/skills/` instead of `~/.claude/skills/` if you only want it available in one project.) Then just ask Claude Code to translate a file — the skill's description is written to trigger without needing to invoke it by name.

**Requirements:** the skill shells out to your local executables to run the verification loop — only the systems in the pair you use need to be installed:

- `julia` with OSCAR.jl (`scripts/run_julia.sh`),
- `M2` (`scripts/run_m2.sh`),
- SageMath (`scripts/run_sage.sh` finds `sage` on `PATH`, via `$AG_SAGE`, or in a conda env named `sage`). One way to get it: `mamba create -n sage -c conda-forge sage`,
- `python3` (standard library only) for the manifest, compare and lint scripts.

## Status
An early, solo-built prototype.
Contributions are welcome — see below.

## Contributing

The most valuable contribution right now is glossary entries: if you translate something in a different area of algebraic geometry and find a gap or a wrong entry, add it to the matching glossary (or split off a new reference file for a new area, e.g. `references/groebner_glossary.md`, and point to it from `SKILL.md`) with a PR. Flag whether it's confirmed against a real install or just from documentation — the confidence tags (`MATCH`/`IDIOM`/`GAP`/`TRAP`/`VERIFY`/`CONFIRMED`) are there so future users know how much to trust each row. For a Sage↔OSCAR row, add the paired check to `ag-translate/evals/glossary_checks/` and cite its id in the row (`✔ group:id`); a trap goes in `traps.{sage,jl}` and in the `# TRAPS:` header of `traps.sage`.

## License

MIT — see `LICENSE`.
