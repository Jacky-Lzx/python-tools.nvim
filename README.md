# python-tools.nvim

Select project Python environments and share the active interpreter with LSP,
tasks and debugging.

## Features

- Resolve each project's `.venv`, `venv`, `env` or inherited environment.
- Discover virtualenv, Poetry, pyenv and Conda environments without subprocesses.
- Persist project selections and preserve virtualenv interpreter symlinks.
- Provide child-process environments without changing Neovim's global environment.
- Use optional selection-tools.nvim or fall back to `vim.ui.select`.

## Requirements

Neovim **0.11+**. No required plugin dependencies. The plugin discovers existing
environments; installing Python, packages and debug adapters stays with your tool
manager.

## Installation

With lazy.nvim:

```lua
{
  "Jacky-Lzx/python-tools.nvim",
  main = "python_tools",
  ft = "python",
  opts = {},
}
```

Or put this repository on `runtimepath`, then call:

```lua
require("python_tools").setup({})
```

## Usage

After setup, use:

```vim
:PythonEnv
:PythonEnv /path/to/project/.venv
:PythonEnv system
:PythonEnv!
```

The picker selects an environment for the originating project. `system` uses
Python from PATH; `!` clears the override and resumes automatic resolution.

Consumers resolve the current selection when they run:

```lua
local python = require("python_tools")
local executable = python.current({ buf = 0 })
local environment = python.environment({ buf = 0 })
local info = python.info({ buf = 0 })
```

`current()` returns `nil` when no environment is selected or detected, allowing
the caller's system fallback. LSP, tasks and DAP connect through these APIs and
the `PythonEnvironmentChanged` User event. Debugpy's host interpreter remains
separate from the project interpreter.

## Documentation

- [Complete reference](doc/python-tools.txt) — `:help python-tools`.
- Existing workspace-tools selections remain readable from the legacy store.
  New selections use `stdpath('state')/python-tools`; see the reference for
  precedence and reset behavior.

## Development

```sh
python3 tests/run.py default
python3 tests/run.py integration
```

See [the test workflow](tests/README.md) for fixture requirements and retained
failure evidence. Tests never install dependencies automatically.

[License](LICENSE).
