-- ==========================================
-- 1. BASIC EDITOR, MOUSE & COLOR CODING
-- ==========================================
vim.opt.mouse = "a"              -- Enable full mouse clicking, scrolling, and resizing
vim.opt.termguicolors = true     -- Enable rich 24-bit colors
vim.cmd.colorscheme("habamax")   -- Clean built-in dark theme (or try "slate", "lunaperche")

vim.opt.number = true            -- Line numbers
vim.opt.relativenumber = true    -- Relative line numbers for fast jumping
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.signcolumn = "yes"       -- Prevents screen jitter when LSP icons appear
vim.opt.clipboard = "unnamedplus"-- Share clipboard with Windows (y copies, p pastes)
vim.opt.ignorecase = true        -- Case-insensitive search...
vim.opt.smartcase = true         -- ...unless you type a capital letter

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevelstart = 99   -- open files with everything expanded, like VS Code
vim.opt.foldcolumn = "1"      -- thin gutter column showing fold markers
vim.opt.foldtext = ""         -- folded line keeps its syntax highlighting (0.10+)

vim.g.mapleader = " "            -- Set Spacebar as your main shortcut key
vim.g.c_syntax_for_h = 1         -- Treat .h files as C
vim.env.CC = "clang"

-- ==========================================
-- 2. PROJECT NAVIGATION (FILE TREE)
-- ==========================================
-- Built-in File Explorer (Netrw) styled like a sidebar tree
vim.g.netrw_banner = 0           -- Hide the noisy top banner
vim.g.netrw_liststyle = 3        -- Tree view (click folders to expand)
vim.g.netrw_winsize = 25         -- Sidebar takes 25% of screen width

-- Press Space + e to toggle the project file sidebar (click files to open)
vim.keymap.set("n", "<leader>e", ":Lexplore<CR>", { silent = true })

-- ==========================================
-- 3. PLUGINS (FUZZY FILE FINDER & CODEBASE SEARCH)
-- ==========================================
-- Bootstrap the lazy.nvim plugin manager (downloads itself on first launch)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local b = require("telescope.builtin")
      vim.keymap.set("n", "<leader>ff", b.find_files, { desc = "Find files" })
      vim.keymap.set("n", "<leader>fg", b.live_grep, { desc = "Grep codebase" })
      vim.keymap.set("n", "<leader>fw", b.grep_string, { desc = "Grep word under cursor" })
      vim.keymap.set("n", "<leader>fb", b.buffers, { desc = "Open buffers" })
      vim.keymap.set("n", "<leader>fr", b.oldfiles, { desc = "Recent files" })
      vim.keymap.set("n", "<leader>fu", b.lsp_references, { desc = "Usages (preview)" })
    end,
  },
    {
    "karb94/neoscroll.nvim",
    opts = { mappings = { "<C-b>", "<C-f>", "zt", "zz", "zb" } },
  },
  {
    "lewis6991/gitsigns.nvim",
    opts = { current_line_blame = true },
    keys = {
      { "<leader>gb", "<cmd>Gitsigns blame_line<CR>", desc = "Blame this line" },
      { "<leader>gB", "<cmd>Gitsigns blame<CR>", desc = "Blame whole file" },
    },
    lazy = false,
  },
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("tokyonight-night")
    end,
  },
  {
  "Isrothy/neominimap.nvim",
  version = "v3.x.x",
  lazy = false, -- the plugin lazy-loads itself
  keys = {
    { "<leader>nm", "<cmd>Neominimap Toggle<cr>", desc = "Toggle minimap" },
  },
  init = function()
    vim.opt.wrap = false
    vim.opt.sidescrolloff = 36 -- keeps text from sliding under the float

    vim.g.neominimap = {
      auto_enable = true,
      layout = "float", -- top-right overlay, like VS Code
      click = {
        enabled = true,          -- off by default
        auto_switch_focus = true, -- cursor returns to your code after the click
      },
    }
  end,
  },
  {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
  ft = { "markdown" },
  opts = {},
  }
})

-- ==========================================
-- 4. LSP (CODE INTELLIGENCE & AUTOCOMPLETE)
-- ==========================================
vim.lsp.config("clangd", {
  cmd = { "clangd", "--background-index" },
  filetypes = { "c", "h" },
  root_markers = { "compile_commands.json", "compile_flags.txt", ".git" },
})
vim.lsp.enable("clangd")

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    local opts = { buffer = args.buf }

    -- Automatic popup autocomplete menu as you type
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = true })
    end

    -- Navigation & Code Inspection Shortcuts
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)       -- Jump to definition
    vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)       -- Find all references
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)             -- Hover info/docs
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)   -- Rename variable everywhere
    vim.keymap.set("n", "<leader>cf", function()                  -- Format file
      vim.lsp.buf.format({ async = true })
    end, opts)
  end,
})

require("telescope").setup({
defaults = {
  path_display = { "filename_first" },
  layout_strategy = "vertical",
  layout_config = { width = 0.95, height = 0.95 },
},
})


function _G.CopyPath(_, _, button)
  local text = vim.fn.expand(button == "r" and "%:p" or "%:.")
  vim.fn.setreg("+", text)
  print("Copied: " .. text)
end

vim.opt.statusline = "%<%f %@v:lua.CopyPath@[copy path]%X %h%w%m%r%=%-14.(%l,%c%V%) %P"


vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if vim.fn.argc() == 0 then
      vim.schedule(function()
        require("telescope.builtin").find_files()
      end)
    end
  end,
})


-- True hold-to-scroll for Ctrl-d / Ctrl-u (Windows only: reads the real key state)
-- True hold-to-scroll for Ctrl-d / Ctrl-u (Windows only: reads the real key state)
do
  local ffi = require("ffi")
  pcall(ffi.cdef, "short GetAsyncKeyState(int vKey);")
  local user32 = ffi.load("user32")
  local uv = vim.uv or vim.loop
  local timer = uv.new_timer()
  local gen = 0
  local active = false

  local START = 30   -- lines/sec the moment you press
  local MAX   = 220  -- lines/sec at full speed
  local RAMP  = 0.35 -- seconds to reach full speed

  local VK_D, VK_U = 0x44, 0x55

  local function held(vk)
    return bit.band(user32.GetAsyncKeyState(vk), 0x8000) ~= 0
  end

  -- move(n) scrolls n lines; it runs for as long as the key is held
  local function start(move, vk)
    if active then return end          -- ignore key repeats while scrolling
    active = true
    gen = gen + 1
    local id, t0, done = gen, uv.hrtime(), 1
    move(1)                            -- a tap always moves 1 line
    timer:start(8, 8, vim.schedule_wrap(function()
      if id ~= gen or not active then return end
      if not held(vk) then
        timer:stop()
        active = false
        return
      end
      local t = (uv.hrtime() - t0) / 1e9
      local tr = math.min(t, RAMP)
      local dist = START * t + (MAX - START) * (tr * tr / (2 * RAMP) + (t - tr))
      local want = 1 + math.floor(dist)
      if want > done then
        move(want - done)
        done = want
      end
    end))
  end

  -- Normal editing: scroll the view, leave the cursor alone
  local function view(key)
    return function(n) pcall(vim.cmd, "normal! " .. n .. key) end
  end
  vim.keymap.set({ "n", "x" }, "<C-d>", function() start(view("\5"), VK_D) end, { desc = "Scroll down while held" })
  vim.keymap.set({ "n", "x" }, "<C-u>", function() start(view("\25"), VK_U) end, { desc = "Scroll up while held" })

  -- Telescope: scroll the preview pane
  local function preview(buf, dir)
    return function(n)
      pcall(function()
        local picker = require("telescope.actions.state").get_current_picker(buf)
        picker.previewer:scroll_fn(n * dir)
      end)
    end
  end
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "TelescopePrompt",
    callback = function(args)
      local buf = args.buf
      vim.schedule(function()          -- run after Telescope sets its own keys
        if not vim.api.nvim_buf_is_valid(buf) then return end
        vim.keymap.set({ "i", "n" }, "<C-d>", function() start(preview(buf, 1), VK_D) end, { buffer = buf })
        vim.keymap.set({ "i", "n" }, "<C-u>", function() start(preview(buf, -1), VK_U) end, { buffer = buf })
      end)
    end,
  })
end
