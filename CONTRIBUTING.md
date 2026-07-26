# Contributing to DiskMap Pro

Thank you for your interest in contributing.

This is a portfolio project maintained by a single author, so activity is
sporadic. That said, contributions are welcome.

---

## Reporting bugs

Please open an issue and include:

- Your Windows version (10 or 11, 32-bit or 64-bit)
- Delphi version, if building from source
- Steps to reproduce
- What you expected versus what actually happened
- Screenshots if the issue is UI-related

Duplicate issues will be closed as duplicates; please search first.

---

## Suggesting features

Open an issue tagged `enhancement`. Please review the roadmap in [README.md](README.md)
first — some features are deliberately out of scope for this version.

Good suggestions include:

- The problem you're trying to solve
- How the feature would help
- Rough thoughts on how it might work

---

## Pull requests

1. Fork the repository.
2. Create a feature branch: `feature/short-description` or `fix/short-description`.
3. Follow the existing code style:
   - 2-space indentation
   - Delphi naming conventions (`T` prefix for types, `F` prefix for private fields)
   - Comments explain **why**, not what
   - No commented-out code
4. Verify the build compiles cleanly (no warnings).
5. Update [CHANGELOG.md](CHANGELOG.md) under an "Unreleased" heading.
6. Open a pull request against `main`.

---

## Code review criteria

The project follows a documented architecture in [CODE_REVIEW.md](CODE_REVIEW.md).
Contributions that respect the layering will be reviewed favorably:

- No engine imports a form
- No model imports an engine
- Weak references are held in `TList<T>`, owning references in `TObjectList<T>` with `OwnsObjects := True`
- Every `.Create` is either immediately owned by a parent object or protected by `try / finally`
- No UI thread manipulation of scan-thread state beyond the documented `TScanContext` channel

If your change touches threading, the [threading audit section of CODE_REVIEW.md](CODE_REVIEW.md#4-threading-audit)
is required reading.

---

## License

By contributing, you agree that your contributions will be licensed under the
MIT License. See [LICENSE](LICENSE).
