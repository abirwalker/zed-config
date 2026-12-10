# Zed Configuration Backup

Personal configuration for the [Zed](https://zed.dev) code editor (plus a [Neovim](#neovim) backup under `nvim/`). Includes Vim keybindings, a one-key code runner for C, C++, Java, Python, Rust, Go, JS/TS, Bash and MySQL, boilerplate generators, and language server settings.

Works on both Windows and Ubuntu / Debian environments.

---

## Installation

### Ubuntu / Debian (Uni Lab)

1. Install build dependencies if they are not already installed:
   ```bash
   sudo apt update && sudo apt install -y build-essential openjdk-21-jdk python3 git
   ```

2. Clone this repository and run the installer:
   ```bash
   git clone https://github.com/abirwalker/zed-config.git
   cd zed-config
   chmod +x ./install.sh
   ./install.sh
   ```

The script backs up any existing `~/.config/zed` and `~/.config/nvim` directories and installs the Linux-specific Zed settings/tasks alongside the Neovim configuration. Use `./install.sh --zed-only` or `./install.sh --nvim-only` to install just one.

### Windows

Clone the repository and run the PowerShell installer:
```powershell
git clone https://github.com/abirwalker/zed-config.git
cd zed-config
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The script creates a backup of `%APPDATA%\Zed` before installing configuration files.

To set up the minimal lightweight MySQL lab environment (no XAMPP):
```powershell
powershell -ExecutionPolicy Bypass -File .\setup-mysql.ps1
```

---

## Keybindings

### Normal Mode (Vim)

| Shortcut | Command | Function |
| :--- | :--- | :--- |
| `Space r` | `task::Spawn` | Run the active file, whatever the language (see [Code Runner](#code-runner)) |
| `Space b` | `editor::InsertSnippet` | Insert boilerplate for the file type, cursor inside `main` (see [Templates](#templates-space-b)) |
| `Space t` | `task::Spawn` | Open tasks modal |
| `Space d` | `debugger::Start` | Open DAP debug session |
| `Space .` | `editor::ToggleCodeActions` | Show code actions (quick-fix / auto-import) |

### Global and Insert Mode

| Shortcut | Context | Function |
| :--- | :--- | :--- |
| `j k` | Insert Mode | Return to normal mode |
| `Ctrl+F5` | Global | Run the active file (works in insert mode too) |
| `Shift+F5` / `F4` | Global | Start debugger |
| `F5` | Global | Open tasks modal |
| `Ctrl+b` | Global | Toggle project panel |
| `Ctrl+Shift+f` | Global | Search in project |
| `Ctrl+s` | Global | Save current buffer |

---

## Code Runner

`Space r` (or `Ctrl+F5`) saves all buffers and runs the active file with
`scripts/run.ps1` on Windows or `scripts/run.sh` on Linux. The runner picks the
toolchain from the file extension:

| Extension | Runs with |
| :--- | :--- |
| `.cpp` `.cc` `.cxx` | `g++ -std=c++23 -O2 -Wall` (C++20 on Linux) |
| `.c` | `gcc -std=c17 -O2 -Wall` |
| `.java` | `java File.java` (source launcher, falls back to `javac` on old JDKs) |
| `.py` | `python -u`, or the nearest `.venv` / `venv` interpreter |
| `.rs` | `cargo run` inside a crate (`src/main.rs`, `src/bin/*`, `examples/*`), else `rustc` |
| `.go` | `go run` |
| `.js` `.ts` | `node`, or `bun` / `deno` for TypeScript when installed |
| `.sh` `.bash` | Git Bash on Windows, `bash` on Linux |
| `.sql` | MySQL (`scripts/run-mysql.ps1` on Windows: starts the server, picks the database from `USE` or `.sqls.yml`) |
| `.ps1` | Windows PowerShell |
| `.html` `.pdf` `.svg` | Opens in the default app |

It also:

- runs the program from the file's own folder, so relative paths like `input.txt` work
- feeds `<name>.in` to the program as stdin if it sits next to the source (e.g. `a.cpp` + `a.in`)
- only recompiles C/C++/Rust when needed: it compares the binary's timestamp
  with the source and, from the same folder or one level below, the headers
  (C/C++) or other `.rs` files (`mod foo;`). Delete the `.exe` to force a
  rebuild, e.g. after changing compiler flags.
- prints the exit code and run time when the program finishes

On Windows the binary goes next to the source (`a.cpp` -> `a.exe`, ignored by
`.gitignore`). It deliberately avoids `%TEMP%` and `AppData`: antivirus tools
like AVG scan new `.exe` files there for up to 20+ seconds before they start.
On Linux binaries go to `~/.cache/zed-run`.

---

## Snippets

Each language's `Boilerplate` snippet is what `Space b` inserts; its prefix
(`java`, `cpp`, `c`, `main`, `shebang`) + `Tab` inserts the same thing.
Inside a snippet, `Tab` / `Shift+Tab` move between stops, even when an edit
prediction is showing.

### Java

- `input` + `Tab`: `Scanner input = new Scanner(System.in);` (`Space .` adds the import)

### SQL

- `cdb` + `Tab`: create a database and switch to it. `ct` + `Tab`: table template.

### Bash

- `if`, `ifelse`, `for`, `forin`, `while`, `case`, `func`, `echo`, `printf`.
- `.sh` files are formatted on save with `shfmt` and linted by `bash-language-server` + `shellcheck` (Windows: `winget install mvdan.shfmt koalaman.shellcheck`).

---

## Templates (`Space b`)

In Vim normal mode, `Space b` inserts the template at the cursor (meant for
an empty file), switches to insert mode and puts the cursor at `|`, already
indented. `u` undoes it.

### C++ (`.cpp` `.cc` `.cxx`)

```cpp
#include <bits/stdc++.h>
using namespace std;

int main() {
    ios_base::sync_with_stdio(false);
    cin.tie(NULL);

    |

    return 0;
}
```

### C (`.c`)

```c
#include <stdio.h>

int main(void) {
    |

    return 0;
}
```

### Java (`.java`)

The class is named after the file (for example, `Calculator.java`). Zed
snippets can't read the file name, so `Space b` copies it and pastes it into
the class-name stop, which **overwrites your clipboard**.

```java
public class Calculator {
    public static void main(String[] args) {
        |
    }
}
```

### Python (`.py`)

```python
def main():
    |


if __name__ == "__main__":
    main()
```

### Rust (`.rs`)

```rust
fn main() {
    |
}
```

### Bash (`.sh` `.bash`)

```bash
#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

|
```

---

## Neovim

A standalone Neovim configuration is included in `nvim/` (installed to `~/.config/nvim` by `./install.sh` on Linux/Termux/macOS).

- **Theme**: [Catppuccin Mocha](https://github.com/catppuccin/nvim) (`termguicolors`, dark background)
- **Plugin Manager**: [lazy.nvim](https://github.com/folke/lazy.nvim) (auto-bootstrapped on first launch, pinned via `nvim/lazy-lock.json`)
- **Plugins**:
  - `nvim-lualine/lualine.nvim` + `nvim-tree/nvim-web-devicons`: statusline with Nerd Font mode icons
  - `lukas-reineke/indent-blankline.nvim`: indent & scope guides
  - `folke/which-key.nvim`: keybinding popup
  - `goolord/alpha-nvim`: startup dashboard with random ASCII/Braille banners (`nvim/lua/banners.lua`)
  - `sphamba/smear-cursor.nvim`: animated cursor trail & particles
- **Options & Keymaps** (`leader = Space`):
  - Relative line numbers, 4-space tab/indent expansion, `unnamedplus` clipboard, persistent undo
  - `Space w`: save file (`:write`)
  - `Space q`: quit (`:quit`)
  - `Esc`: clear search highlight (`:nohlsearch`)

---

## File Structure

```text
zed-config/
├── install.ps1          # Windows installer
├── install.sh           # Linux installer (Zed + Neovim)
├── setup-mysql.ps1      # Portable MySQL 8.4 setup (Windows)
├── keymap.json          # Keybindings and Vim mappings
├── debug.json           # DAP debugger presets
├── nvim/                # Neovim configuration
│   ├── init.lua         # Core options, lazy.nvim plugins, keymaps
│   ├── lazy-lock.json   # Pinned plugin versions
│   └── lua/
│       └── banners.lua  # Random startup dashboard banners
├── scripts/
│   ├── run.ps1          # Code runner (Windows)
│   ├── run.sh           # Code runner (Linux)
│   └── run-mysql.ps1    # .sql runner used by run.ps1
├── clangd/
│   └── config.yaml      # clangd: use MSYS2 g++/gcc (installed to %LOCALAPPDATA%\clangd)
├── snippets/
│   ├── java.json
│   ├── cpp.json
│   ├── c.json
│   ├── python.json
│   ├── rust.json
│   ├── sql.json
│   └── shell script.json  # Bash snippets (also installed as bash.json)
├── linux/               # Linux-specific task and editor settings
│   ├── settings.json
│   └── tasks.json
├── settings.json        # Windows editor settings
├── tasks.json           # Windows tasks
└── README.md
```
