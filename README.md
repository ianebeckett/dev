# My Dev Tools

Personal shell, editor, and tmux configuration with setup scripts. Ubuntu is the
primary target; macOS support is best-effort.

## Installation

First, set up a new SSH key for your device

The checkout must be at `$HOME/dev`. On Ubuntu, setup assumes Bash, Git, `sudo`,
`apt`, and `add-apt-repository` are available.

```bash
git clone git@github.com:ianebeckett/dev.git "$HOME/dev"
cd "$HOME/dev"
./setup
```

Setup installs the Freehand CLI (`freehand-ai`) with `uv` if `freehand` is not
already on `PATH`. Run `freehand login` separately to sign in.

On Linux, `runs/install_neovim` installs the latest upstream stable Neovim under
`/opt` and links `/usr/local/bin/nvim`; rerun it to update. Neovim is not part
of the APT package list. macOS continues to use Homebrew.
