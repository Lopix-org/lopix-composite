# Lopix Composite

Lopix Composite draws X11 windows together on one screen. Use it for
transparency, shadows, blur and window animations on x86-64 Linux.
It runs independently of the window manager. Lopix Desktop normally
starts it for you.

## Install

On Arch Linux, CachyOS, Debian 13, Ubuntu 24.04 and 26.04,
Fedora 44 and 45, and OpenMandriva Rock and ROME:

```sh
curl -fsSL https://lopix.org/install.sh | sh -s -- composite
```

This installs only the compositor, for any X11 session on any X11 server.
Turn off other compositors first.

## Check a running desktop

```sh
lopix-composite --query
```

A compatible compositor reports its profile, revision and capabilities.
This command only reads the current screen's settings. If the query fails,
another compositor may still be running.

## Build and try it

Use GNU Make and FicshScript 26.3.4.2. If necessary, set `FICSHC` to the
compiler executable. Install Xlib, Xlib-XCB, XCB, Xext, Xrender, Xdamage,
Xcomposite, Xfixes, Xrandr and OpenGL client libraries.

```sh
make
build/lopix-composite --version
```

Choose an **isolated X11 display** with no compositor, such as a nested
Lopix Server. Set `DISPLAY` and `XAUTHORITY` in a separate terminal to
the values reported by that server. Then run

```sh
build/lopix-composite --backend xrender --stats
```

Wait for `ready`. Open an X11 application on the same display. The default
profile draws translucent windows over a black background. Press Ctrl+C
in the compositor terminal to release the screen and print statistics.

The [configuration guide](docs/guide.md) explains how to enable effects,
reduce motion, reload a profile and diagnose startup errors.

## Test

```sh
make check
make test
```

`make check` checks the source with the compiler. The display tests use
Bubblewrap. Set `LOPIX_SERVER` to a built Lopix Server executable.
Install Xvfb and xauth for additional coverage. See the [manifest](manifest.toml)
for test tools and [Contributing](CONTRIBUTING.md) for change guidelines.

## License

Copyright © 2026 Gavin X. The [MIT License](LICENSE) covers the original
code, documentation and reusable artwork. See [NOTICE](NOTICE) for the
terms covering official logos and wordmarks.
