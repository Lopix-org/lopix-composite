# Lopix Composite

The compositor combines X11 windows and draws effects such as shadows and
transparency. Lopix Desktop normally manages it for your session.

Run `lopix-composite --query` in a terminal on the display you want to
inspect. A successful query shows the current profile, its revision and
whether live reloading is available. A failed query can also mean another
compositor owns the screen.

Use `lopix-composite --help` for startup options. If you manage your own
X11 session, start just one compositor per screen. XRender is the default
backend. For a GLX trial with XRender fallback, use `--backend auto`.
