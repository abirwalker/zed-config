-- ==============================================================================
-- Beautiful Neovim Configuration (Catppuccin Mocha + Lazy.nvim)
-- ==============================================================================

-- 1. General Options
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.autoindent = true
vim.opt.smartindent = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true
vim.opt.termguicolors = true
vim.opt.background = "dark"
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 8
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.undofile = true
vim.opt.showmode = false -- Lualine already shows the mode

-- 2. Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- 3. Plugins
require("lazy").setup({
  -- Theme: Catppuccin Mocha
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "mocha",
        transparent_background = false,
        integrations = {
          treesitter = true,
          native_lsp = { enabled = true },
          which_key = true,
          indent_blankline = { enabled = true },
        },
      })
      vim.cmd.colorscheme("catppuccin-mocha")
    end,
  },

  -- Icons
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Statusline: Lualine
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "catppuccin", "nvim-tree/nvim-web-devicons" },
    config = function()
      require("lualine").setup({
        options = {
          theme = "catppuccin-mocha",
          icons_enabled = true,
          component_separators = { left = "│", right = "│" },
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = {
            {
              "mode",
              fmt = function(str)
                local mode_icons = {
                  ["NORMAL"]   = " NORMAL",
                  ["INSERT"]   = "󰏫 INSERT",
                  ["VISUAL"]   = "󰈈 VISUAL",
                  ["V-LINE"]   = "󰈈 V-LINE",
                  ["V-BLOCK"]  = "󰈈 V-BLOCK",
                  ["COMMAND"]  = " COMMAND",
                  ["REPLACE"]  = "󰛔 REPLACE",
                  ["TERMINAL"] = " TERMINAL",
                }
                return mode_icons[str] or str
              end,
            },
          },
          lualine_b = { "branch", "diff" },
          lualine_c = { { "filename", path = 1 } },
          lualine_x = { "encoding", "fileformat", "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
      })
    end,
  },

  -- Indent Guides
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    opts = {
      indent = { char = "│" },
      scope = { enabled = true },
    },
  },

  -- Keybinding helper popup
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {},
  },

  -- Clean Minimalist Dashboard on Launch (with Random Fun Banners)
  {
    "goolord/alpha-nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local alpha = require("alpha")
      local dashboard = require("alpha.themes.dashboard")
      local banners = require("banners")
      dashboard.section.header.val = banners.get_random_banner()
      dashboard.section.buttons.val = {
        dashboard.button("n", "  New file", "<cmd>ene <BAR> startinsert<cr>"),
        dashboard.button("q", "  Quit", "<cmd>qa<cr>"),
      }
      alpha.setup(dashboard.opts)
    end,
  },

  -- Smooth Animated Cursor Trail & Particles Effect
  {
    "sphamba/smear-cursor.nvim",
    event = "VeryLazy",
    opts = {
      -- Prevent overlapping the target character (FIXES the hollow box landing artifact!)
      never_draw_over_target = true,
      hide_target_hack = false,

      -- Cursor Particles Effect (leaves sparkling particles behind the moving cursor!)
      particles_enabled = true,
      particle_max_num = 40,
      particle_spread = 0.5,
      particles_per_second = 150.0,
      particle_max_lifetime = 250.0,

      -- Use Nerd Font quadrant sub-blocks for clean rendering
      legacy_computing_symbols_support = true,

      -- Animation speed & stiffness
      stiffness = 0.8,
      trailing_stiffness = 0.5,
      distance_stop_animating = 0.1,

      -- Behavior
      smear_between_buffers = true,
      smear_between_neighbor_lines = true,
      scroll_buffer_space = true,
      cursor_color = "none",
    },
  },
}, {
  ui = {
    border = "rounded",
  },
})

-- 4. Key Mappings
local keymap = vim.keymap.set
keymap("n", "<leader>w", "<cmd>write<cr>", { desc = "Save file" })
keymap("n", "<leader>q", "<cmd>quit<cr>", { desc = "Quit file" })
keymap("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
