# Configure Lopix Composite

Use these instructions for a compositor you start yourself. If a desktop
session manages the compositor, change its settings through the desktop.
Only one compositor can own a screen at a time.

## Choose a backend

| Option | Use it when |
| --- | --- |
| `--backend xrender` | You want the default, including on software displays. |
| `--backend auto` | You want XRender to take over if GLX setup, resizing or a pixmap import fails. |
| `--backend glx` | You want to test GLX and see failures as a nonzero exit. |

Every backend requires Composite 0.3 or newer, DAMAGE, RENDER 0.10 or
newer and XFIXES 2 or newer. GLX also needs `GLX_EXT_texture_from_pixmap`.
The GLX backend needs compatible RGB and RGBA pixmap configurations. In
automatic mode the compositor logs a fallback and redraws the whole scene
through XRender. Check the final `backend` field in `--stats` after shutdown.
Use XRender first when diagnosing missing effects.

## Try a profile

In a shell connected to an unused test screen, run the following from
the build directory's parent. Keep this shell open for the reload step.

```sh
profile_dir=$(mktemp -d /tmp/lopix-profile.XXXXXXXX)
printf '%s\n' 'v1 slate' > "$profile_dir/profile"
build/lopix-composite --profile "$profile_dir/profile" --stats &
pid=$!
```

Wait for `ready` and run `build/lopix-composite --query`. Look for
`profile=slate`, `revision=1` and `reload=sighup`. Exposed areas use a
blue-gray backdrop. `v1 basic` uses black. If you start without `--profile`,
the compositor uses basic and disables reloading.

To add a shadow and a short fade, replace the file in one step and signal
the process you started. Run this only while it is still active.

```sh
printf '%s\n' 'v2 backdrop=slate shadow=12 shadow_alpha=100 fade_ms=140 move_ms=180' > "$profile_dir/next"
mv "$profile_dir/next" "$profile_dir/profile"
kill -HUP "$pid"
```

Query again after the compositor processes the signal. Look for
`version=2` and a higher revision. Open a new window to see the fade.
A rejected reload keeps the last working profile. An unchanged profile
keeps its revision.

### Profile options

Use one ASCII line in a regular file with an absolute path. A final
newline is optional. Keep a v2 file within 128 bytes, including the newline.
Start with `v2`, separate entries with spaces and include `backdrop`.
Write each key once. Use whole numbers without leading zeros.

| Key | Accepted values | Effect |
| --- | --- | --- |
| `backdrop` | `basic` or `slate` | Color behind the windows |
| `shadow`, `shadow_alpha` | 0–24 and 0–255 | Both must be positive for a shadow |
| `fade_ms`, `move_ms` | 0–1000 each | Duration in milliseconds |
| `reduced_motion` | 0 or 1 | Set to 1 to stop fades and movements |
| `blur` | 0–16 | Radius for windows requesting background blur |
| `power` | `normal` or `low` | Low power limits the blur radius |

Omitted numbers default to zero and power defaults to normal. Each load
replaces the whole profile. To stop your test and remove its temporary
profile, run in the same shell

```sh
kill -TERM "$pid"
wait "$pid"
rm "$profile_dir/profile"
rmdir "$profile_dir"
```

## Diagnose startup

- **Cannot open display** — Check `DISPLAY` and `XAUTHORITY` in the
  current terminal. `--display :N` overrides the display for one command.
- **No compatible compositor owner** — The query found no supported
  settings record. A different manager can still own the screen.
- **Cannot acquire compositor selection or manual redirection** — Use
  a different test display. Lopix leaves an existing manager in place.
- **Profile rejected** — Check the path, file size and spelling. Use a
  regular file. The compositor rejects a symbolic link at the end of the path.

The exit status is 0 on success, 1 for a failed query, setup or runtime
error, 2 for invalid arguments and 3 when ownership or redirection fails.
For a running instance, `SIGUSR1` prints counters without stopping it.
