# Contributing to DiskMap Pro

Thank you for your interest. This is a portfolio project maintained by a single author, so activity is sporadic — but contributions are welcome.

## Reporting bugs

Open an issue and include:

- Windows version
- Delphi version (if building from source)
- Steps to reproduce
- What you expected versus what happened
- Screenshots for UI issues

## Suggesting features

Open an issue tagged `enhancement`. Please review the roadmap in [README.md](README.md) first — some features are deliberately out of scope.

## Pull requests

1. Fork the repository
2. Create a branch: `feature/short-description` or `fix/short-description`
3. Follow the existing code style:
   - 2-space indentation
   - Delphi naming conventions (`T` prefix for types, `F` prefix for private fields)
   - Comments explain **why**, not what
4. Verify the build compiles without warnings
5. Update [CHANGELOG.md](CHANGELOG.md) under an "Unreleased" heading
6. Open a pull request against `main`

## Code review criteria

The project follows a documented architecture in [CODE_REVIEW.md](CODE_REVIEW.md). Contributions that respect the layering will be reviewed favorably:

- No engine imports a form
- No model imports an engine
- Owning references in `TObjectList<T>` with `OwnsObjects := True`; weak references in `TList<T>`
- Every `.Create` is immediately owned by a parent object, or protected by `try / finally`

Changes touching threading should review the [threading audit](CODE_REVIEW.md#4-threading-audit) first.

## License

Contributions are licensed under the MIT License. See [LICENSE](LICENSE).
