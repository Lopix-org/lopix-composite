# Contributing to Lopix Composite

Keep scene management, scheduling and rendering separate. Base protocol work on specifications and public headers. Verify a backend change with an independent observer and the software fallback.

Use the compiler and prerequisites in the [build guide](README.md). Run
the relevant tests in a disposable environment. Keep your own X11 session,
session bus, files and hardware separate from integration tests.

```sh
make check
make test
```

Keep each change focused. Explain the behavior that changed, how to
reproduce it, which checks passed and what remains untested. For a UI
change, include a screenshot made with sample data.
