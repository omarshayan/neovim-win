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

vim.api.nvim_create_autocmd("FileType", {
  pattern = "lua",
  callback = function()
    vim.bo.tabstop = 2
    vim.bo.shiftwidth = 2
  end,
})

-- ==========================================
-- 2. PROJECT NAVIGATION (FILE TREE)
-- ==========================================
-- Built-in File Explorer (Netrw) styled like a sidebar tree
vim.g.netrw_banner = 0           -- Hide the noisy top banner
vim.g.netrw_liststyle = 3        -- Tree view (click folders to expand)
vim.g.netrw_winsize = 25         -- Sidebar takes 25% of screen width

-- Press Space + e to toggle the project file sidebar (click files to open)
vim.keymap.set("n", "<leader>e", ":Lexplore<CR>", { silent = true })

-- Press Space + d to see what a squiggly underline is complaining about
vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "Show problem on this line" })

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
      vim.keymap.set("n", "<leader>fs", b.lsp_document_symbols, { desc = "Symbols in this file" })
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
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function()
          local hl = function(name, val) vim.api.nvim_set_hl(0, name, val) end
          hl("GitSignsAdd", { fg = "#9ece6a" })    -- green
          hl("GitSignsChange", { fg = "#7aa2f7" }) -- blue
          hl("GitSignsDelete", { fg = "#f7768e" }) -- red

          -- hints and info: purple, so they don't look like git green
          local purple = "#bb9af7"
          for _, level in ipairs({ "Hint", "Info" }) do
            hl("Diagnostic" .. level, { fg = purple })
            hl("DiagnosticVirtualText" .. level, { fg = purple })
            hl("DiagnosticUnderline" .. level, { undercurl = true, sp = purple })
          end
        end,
      })
      vim.cmd.colorscheme("tokyonight-night")
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = { "markdown" },
    opts = {},
  },
  {
    "dlyongemallo/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose" },
    opts = function()
      local a = require("diffview.actions")

      local function is_list(w)
        return vim.bo[vim.api.nvim_win_get_buf(w)].filetype == "DiffviewFiles"
      end
      -- the diff pane: the current window, unless we're in the file list
      local function diff_win()
        local cur = vim.api.nvim_get_current_win()
        if not is_list(cur) then return cur end
        local found
        for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          local floating = vim.api.nvim_win_get_config(w).relative ~= ""
          if not is_list(w) and not floating then found = w end
        end
        return found
      end
      local function in_diff(cmd)
        local w = diff_win()
        if not w then return end
        vim.api.nvim_win_call(w, function() pcall(vim.cmd, cmd) end)
      end
      local function scroll(key, vk)
        return function()
          _G.HoldScroll(function(n) in_diff("normal! " .. n .. key) end, vk)
        end
      end
      local function jump(key)
        return function() in_diff("normal " .. key) end
      end
      local function to_diff()
        local w = diff_win()
        if w then vim.api.nvim_set_current_win(w) end
      end

      local shared = {
        { "n", "<C-n>", a.select_next_entry, { desc = "Next file" } },
        { "n", "<C-p>", a.select_prev_entry, { desc = "Previous file" } },
        { "n", "<C-j>", jump("]c"), { desc = "Next change" } },
        { "n", "<C-k>", jump("[c"), { desc = "Previous change" } },
      }
      local view_keys = vim.list_extend({
        { "n", "<C-l>", a.focus_files, { desc = "Go to file list" } },
      }, shared)
      local list_keys = vim.list_extend({
        { "n", "<C-l>", to_diff, { desc = "Go to diff" } },
        { "n", "<C-d>", scroll("\5", 0x44), { desc = "Scroll diff down" } },
        { "n", "<C-u>", scroll("\25", 0x55), { desc = "Scroll diff up" } },
      }, shared)

      return {
        view = {
          default = { layout = "diff1_inline" },
          inline = { style = "unified" },
        },
        file_panel = {
          win_config = { position = "bottom", height = 10 },
        },
        keymaps = { view = view_keys, file_panel = list_keys },
      }
    end,
    keys = {
      {
        "<leader>gd",
        function()
          if require("diffview.lib").get_current_view() then
            vim.cmd("DiffviewClose")
          else
            local f = vim.fn.fnameescape(vim.fn.expand("%:."))
            vim.cmd("DiffviewOpen -- " .. f)
          end
        end,
        desc = "Diff this file",
      },
      {
        "<leader>gD",
        function()
          if require("diffview.lib").get_current_view() then
            vim.cmd("DiffviewClose")
          else
            vim.cmd("DiffviewOpen")
          end
        end,
        desc = "Diff everything",
      },
    },
  },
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
  local function start(move0, vk)
    if active then return end          -- ignore key repeats while scrolling
    local function move(n)
      move0(n)
      -- keep the code map in step while the key is held
      if _G.CodeMapRefresh then _G.CodeMapRefresh() end
    end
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
  _G.HoldScroll = start
end

-- ==========================================
-- 5. PROJECT PROFILES (scope search + clangd to one Keil project)
-- ==========================================
local function repo_root()
  return vim.fs.normalize(vim.fs.root(0, ".git") or vim.fn.getcwd())
end

local function read_compile_db()
  local f = io.open(repo_root() .. "/compile_commands.json", "r")
  if not f then return nil end
  local ok, db = pcall(vim.json.decode, f:read("*a"))
  f:close()
  if not ok or type(db) ~= "table" then return nil end
  return db
end

local function is_abs(p)
  return p:match("^%a:[/\\]") or p:match("^/")
end

-- Folders the active project compiles from or includes
local function project_dirs()
  local root, db = repo_root(), read_compile_db()
  if not db then return nil end

  local seen = {}
  local function add(dir, base)
    if not dir or dir == "" then return end
    if not is_abs(dir) then dir = (base or root) .. "/" .. dir end
    dir = vim.fs.normalize(dir)
    if vim.startswith(dir:lower() .. "/", root:lower() .. "/") then
      seen[dir:lower()] = dir
    end
  end

  for _, e in ipairs(db) do
    add(vim.fs.dirname(e.file), e.directory)
    local args = e.arguments or vim.split(e.command or "", "%s+")
    for i, a in ipairs(args) do
      local inc = a:match("^%-I(.+)")
      if a == "-I" then inc = args[i + 1] end
      if inc then add((inc:gsub('"', "")), e.directory) end
    end
  end

  local keys = vim.tbl_keys(seen)
  table.sort(keys)
  local kept, out = {}, {}
  for _, k in ipairs(keys) do
    local covered = false
    for _, p in ipairs(kept) do
      if vim.startswith(k, p .. "/") then covered = true break end
    end
    if not covered then
      kept[#kept + 1] = k
      out[#out + 1] = seen[k]
    end
  end
  return #out > 0 and out or nil
end

-- ripgrep ignore file: hide every .c/.cpp except the ones the active project compiles
local function project_ignore_file()
  local root, db = repo_root(), read_compile_db()
  if not db then return nil end

  local lines = { "*.c", "*.cpp" }
  for _, e in ipairs(db) do
    local p = e.file
    if not is_abs(p) then p = (e.directory or root) .. "/" .. p end
    p = vim.fs.normalize(p)
    if vim.startswith(p:lower(), root:lower() .. "/") then
      lines[#lines + 1] = "!/" .. p:sub(#root + 2)
    end
  end
  local path = vim.fn.stdpath("cache") .. "/keil_project.rgignore"
  vim.fn.writefile(lines, path)
  return path
end

local function scoped(picker)
  return function()
    local opts = { cwd = repo_root(), search_dirs = project_dirs() }
    local ig = project_ignore_file()
    if ig then
      local extra = { "--ignore-file", ig, "--ignore-file-case-insensitive" }
      if picker == "find_files" then
        opts.find_command = { "rg", "--files", "--color", "never", unpack(extra) }
      else
        opts.additional_args = extra
      end
    end
    require("telescope.builtin")[picker](opts)
  end
end
local function whole_repo(picker)
  return function() require("telescope.builtin")[picker]() end
end

vim.keymap.set("n", "<leader>ff", scoped("find_files"), { desc = "Find files (project)" })
vim.keymap.set("n", "<leader>fg", scoped("live_grep"), { desc = "Grep (project)" })
vim.keymap.set("n", "<leader>fw", scoped("grep_string"), { desc = "Grep word (project)" })
vim.keymap.set("n", "<leader>fF", whole_repo("find_files"), { desc = "Find files (whole repo)" })
vim.keymap.set("n", "<leader>fG", whole_repo("live_grep"), { desc = "Grep (whole repo)" })

-- :Project [name] -> regenerate compile_commands.json for that Keil project, restart clangd
local function switch_project(choice)
  local root = repo_root()
  local name = vim.fn.fnamemodify(choice, ":t:r")
  vim.notify("Switching to " .. name .. "...")
  vim.system(
    { "py", "-3.12", "-m", "uv2compdb", choice, "-p", "-o", root .. "/compile_commands.json" },
    { cwd = root },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        vim.notify("uv2compdb failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
        return
      end
      vim.lsp.enable("clangd", false)
      vim.defer_fn(function() vim.lsp.enable("clangd") end, 500)
      vim.notify("Active project: " .. name)
    end)
  )
end

local function keil_projects()
  return vim.fn.glob(repo_root() .. "/**/*.uvprojx", false, true)
end

vim.api.nvim_create_user_command("Project", function(opts)
  local projects = keil_projects()
  if #projects == 0 then
    vim.notify("No .uvprojx files found", vim.log.levels.WARN)
    return
  end
  if opts.args ~= "" then
    for _, p in ipairs(projects) do
      if vim.fn.fnamemodify(p, ":t:r"):lower() == opts.args:lower() then
        return switch_project(p)
      end
    end
    vim.notify("No project named " .. opts.args, vim.log.levels.ERROR)
    return
  end
  vim.ui.select(projects, {
    prompt = "Keil project:",
    format_item = function(p) return vim.fn.fnamemodify(p, ":t:r") end,
  }, function(choice) if choice then switch_project(choice) end end)
end, {
  nargs = "?",
  complete = function()
    return vim.tbl_map(function(p) return vim.fn.fnamemodify(p, ":t:r") end, keil_projects())
  end,
})

-- Open project grep when nvim starts without a file
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    if vim.fn.argc() == 0 then
      vim.schedule(scoped("live_grep"))
    end
  end,
})

-- ==========================================
-- 6. CODE MAP (zoomed-out view of the file on the right edge)
-- ==========================================
-- Text is drawn as dots: one row of the map is 4 lines of the file and every
-- line gets its own row of dots, so the shape of the code is exact. A cell's
-- dots take the color that text has in the editor (syntax colors plus what
-- clangd reports); when several things share a cell the most important one
-- wins (a function name always does). Backgrounds carry everything else:
--   * the lighter band is what's on screen, and its dots are brighter
--   * an error / warning / hint colors the background of its row
--   * a git change colors the background of its rows, and the left edge
--     marks the exact lines
--   * function / type names are written at the line where they start; the
--     one you're inside stays pinned at the top when its name scrolls away
--   * the right edge marks the cursor line (white) and search matches
-- The map only ever moves in whole rows, so it looks the same from one line
-- of scrolling to the next. Click to jump, drag to scroll, Space n m toggles.
do
  local api, fn = vim.api, vim.fn

  local cfg = {
    width = 24,          -- columns the map takes
    lines_per_dot = 1,   -- vertical zoom: 1 = a map row is 4 lines, 2 = 8 lines
    chars_per_dot = 3,   -- horizontal zoom: one dot = 3 characters of a line
    min_text_cols = 120, -- hide the map when fewer code columns than this would stay uncovered
    labels = true,       -- write function / type names on the map
    dim = 0.6,           -- brightness of dots away from the screen (1 = same as the editor)
    dim_on_screen = 1.0, -- brightness of the dots for code that's on screen
  }

  local ns = api.nvim_create_namespace("codemap")
  local state = { enabled = true, win = nil, buf = nil, src = nil, off = 0, total = 0, height = 0, per_row = 4 }
  local colors = {}
  local cache = {} -- per buffer: { tick, lines = {}, labels = {} }
  local marks = {} -- per buffer: { git = {}, diag = {} }, rebuilt when they change

  -- ---------- colors ----------
  local function blend(a, b, t) -- t = how much of a
    local function ch(shift)
      local x, y = bit.band(bit.rshift(a, shift), 255), bit.band(bit.rshift(b, shift), 255)
      return math.floor(x * t + y * (1 - t) + 0.5)
    end
    return ch(16) * 65536 + ch(8) * 256 + ch(0)
  end

  local function hl_of(name)
    local ok, h = pcall(api.nvim_get_hl, 0, { name = name, link = false })
    return ok and h or {}
  end
  local function fg_of(name)
    return hl_of(name).fg
  end

  -- one highlight group per color; a cell stacks a text group and a background group
  local made = {}
  local function fg_group(c)
    local name = made[c]
    if not name then
      name = string.format("CodeMapF%06x", c)
      api.nvim_set_hl(0, name, { fg = c })
      made[c] = name
    end
    return name
  end
  local function bg_group(c)
    local name = made[-c - 1]
    if not name then
      name = string.format("CodeMapB%06x", c)
      api.nvim_set_hl(0, name, { bg = c })
      made[-c - 1] = name
    end
    return name
  end

  local style_cache = {}
  local function load_colors()
    made, style_cache = {}, {}
    local normal = hl_of("Normal")
    local bg, fg = normal.bg or 0x1a1b26, normal.fg or 0xc0caf5
    colors = {
      bg = bg,
      fg = fg,
      func = fg_of("Function") or 0x7aa2f7,
      type = fg_of("Type") or 0x2ac3de,
      macro = fg_of("Macro") or fg_of("PreProc") or 0xbb9af7,
      search = hl_of("IncSearch").bg or hl_of("Search").bg or 0xff9e64,
      git = {
        add = fg_of("GitSignsAdd") or 0x9ece6a,
        change = fg_of("GitSignsChange") or 0x7aa2f7,
        delete = fg_of("GitSignsDelete") or 0xf7768e,
      },
      diag = {
        fg_of("DiagnosticError") or 0xdb4b4b,
        fg_of("DiagnosticWarn") or 0xe0af68,
        fg_of("DiagnosticInfo") or 0xbb9af7,
        fg_of("DiagnosticHint") or 0xbb9af7,
      },
    }
    api.nvim_set_hl(0, "CodeMapBold", { bold = true })
  end

  -- How much each kind of text matters when several share one dot (higher wins).
  local RANK = { func_def = 9, func = 8, literal = 7, type = 6, keyword = 5, member = 4, variable = 3, comment = 2, other = 1 }

  -- classic syntax groups (what colors a C file when no parser is highlighting it)
  local SYNTAX_KIND = {
    Function = "func",
    Number = "literal", Float = "literal", Constant = "literal", String = "literal",
    Character = "literal", Boolean = "literal",
    Type = "type", StorageClass = "type", Structure = "type", Typedef = "type",
    Statement = "keyword", Keyword = "keyword", Conditional = "keyword", Repeat = "keyword",
    Label = "keyword", Exception = "keyword", PreProc = "keyword", Include = "keyword",
    Define = "keyword", Macro = "keyword", PreCondit = "keyword",
    Identifier = "variable", Comment = "comment", SpecialComment = "comment", Todo = "comment",
  }
  local function syntax_style(id)
    local s = style_cache[id]
    if s then return s[1], s[2] end
    local final = fn.synIDtrans(id)
    local name, first = fn.synIDattr(final, "name"), fn.synIDattr(id, "name"):lower()
    local kind = SYNTAX_KIND[name]
    if not kind then
      kind = first:find("comment") and "comment"
        or (first:find("number") or first:find("float") or first:find("string") or first:find("constant")) and "literal"
        or first:find("func") and "func"
        or (first:find("type") or first:find("struct")) and "type"
        or "other"
    end
    local color = fg_of(name) or colors.fg
    style_cache[id] = { RANK[kind], color }
    return RANK[kind], color
  end

  -- tree-sitter captures (files where a parser does the highlighting, e.g. Lua)
  local function capture_style(name, lang)
    local key = "ts:" .. name .. "." .. lang
    local s = style_cache[key]
    if s then return s[1], s[2] end
    local color = fg_of("@" .. name .. "." .. lang)
    local part = name
    while not color and part do
      color = fg_of("@" .. part)
      part = part:match("^(.*)%.[^.]+$")
    end
    local kind = (name == "function" or name == "function.method") and "func_def"
      or (name:find("^function") or name == "constructor") and "func"
      or (name:find("^number") or name:find("^constant") or name:find("^string") or name:find("^boolean") or name:find("^character")) and "literal"
      or name:find("^type") and "type"
      or name:find("^keyword") and "keyword"
      or (name:find("^variable%.") or name:find("^property") or name:find("^label")) and "member"
      or name:find("^variable") and "variable"
      or name:find("^comment") and "comment"
      or "other"
    style_cache[key] = { RANK[kind], color or colors.fg }
    return RANK[kind], color or colors.fg
  end

  -- what the language server (clangd) says a word is; it has the last word on
  -- color in the editor, so it does here too. Returns nil color when the theme
  -- doesn't recolor that kind of word.
  local SEMANTIC_KIND = {
    ["function"] = "func", method = "func", macro = "literal", enumMember = "literal",
    number = "literal", string = "literal",
    type = "type", class = "type", struct = "type", enum = "type", interface = "type",
    typeParameter = "type", namespace = "type", concept = "type",
    keyword = "keyword", modifier = "keyword", operator = "other",
    parameter = "member", property = "member", variable = "variable", comment = "comment",
  }
  local function semantic_style(token, ft)
    local mods = {}
    for m, on in pairs(token.modifiers or {}) do
      if on then mods[#mods + 1] = m end
    end
    table.sort(mods)
    local key = "lsp:" .. token.type .. ":" .. table.concat(mods, ",") .. ":" .. ft
    local s = style_cache[key]
    if s then return s[1], s[2] end
    local function pick(prefix)
      return fg_of(prefix .. "." .. ft) or fg_of(prefix)
    end
    local color
    for _, m in ipairs(mods) do
      color = color or pick("@lsp.typemod." .. token.type .. "." .. m)
    end
    for _, m in ipairs(mods) do
      color = color or pick("@lsp.mod." .. m)
    end
    color = color or pick("@lsp.type." .. token.type)
    local kind = SEMANTIC_KIND[token.type] or "other"
    if kind == "func" and (token.modifiers.declaration or token.modifiers.definition) then kind = "func_def" end
    style_cache[key] = { RANK[kind], color or false }
    return RANK[kind], color or false
  end

  local function semantic_tokens(buf)
    local lists = {}
    local ok = pcall(function()
      local highlighter = vim.lsp.semantic_tokens.__STHighlighter.active[buf]
      for _, client in pairs(highlighter.client_state) do
        local list = client.current_result and client.current_result.highlights
        if list then lists[#lists + 1] = list end
      end
    end)
    return ok and lists or {}
  end

  -- ---------- reading the file ----------
  local function buf_cache(buf)
    local tick = api.nvim_buf_get_changedtick(buf)
    local c = cache[buf]
    if not c or c.tick ~= tick then
      c = { tick = tick, lines = {}, labels = nil }
      cache[buf] = c
    end
    return c
  end

  local function ts_root(buf)
    local ok, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
    if not ok or not parser then return end
    local ok2, trees = pcall(parser.parse, parser)
    if not ok2 or not trees or not trees[1] then return end
    local okq, query = pcall(vim.treesitter.query.get, parser:lang(), "highlights")
    return trees[1]:root(), okq and query or nil, parser:lang()
  end

  -- Fill in the dots for lines first..last (1-based) that aren't cached yet.
  local function ensure_lines(buf, c, first, last)
    local need_first, need_last
    for l = first, last do
      if not c.lines[l] then
        need_first = need_first or l
        need_last = l
      end
    end
    if not need_first then return end

    local ncols = (cfg.width - 2) * 2 -- dot columns
    local cpd = cfg.chars_per_dot
    local max_chars = ncols * cpd
    local tabstop = vim.bo[buf].tabstop
    local raw = api.nvim_buf_get_lines(buf, need_first - 1, need_last, false)

    for i, line in ipairs(raw) do
      local entry = { px = {}, rank = {} }
      local shown = line
      if line:find("\t", 1, true) then
        -- screen column of every byte, for lines indented with tabs
        local at, col = {}, 0
        for b = 1, math.min(#line, max_chars) do
          at[b] = col
          col = line:byte(b) == 9 and col + tabstop - col % tabstop or col + 1
        end
        entry.at = at
        shown = line:gsub("\t", string.rep(" ", tabstop))
      end
      for col = 1, ncols do
        if shown:sub((col - 1) * cpd + 1, col * cpd):find("%S") then
          entry.px[col], entry.rank[col] = colors.fg, 0
        else
          entry.px[col], entry.rank[col] = false, -1
        end
      end
      c.lines[need_first + i - 1] = entry
    end

    -- color the dots covering bytes from0..to0 (0-based) of a line
    local function paint(entry, from0, to0, rank, color, or_equal, force)
      if from0 >= max_chars then return end
      to0 = math.min(to0, max_chars - 1)
      if entry.at then
        from0, to0 = entry.at[from0 + 1] or from0, entry.at[to0 + 1] or to0
      end
      for col = math.floor(from0 / cpd) + 1, math.min(ncols, math.floor(to0 / cpd) + 1) do
        local have = entry.rank[col]
        if have >= 0 and (force or rank > have or (or_equal and rank == have)) then
          entry.px[col], entry.rank[col] = color, rank
        end
      end
    end

    local ts_active = vim.treesitter.highlighter and vim.treesitter.highlighter.active[buf]
    if ts_active then
      local root, query, lang = ts_root(buf)
      if root and query then
        for id, node in query:iter_captures(root, buf, need_first - 1, need_last) do
          local name = query.captures[id]
          if name ~= "spell" and name ~= "nospell" and name:sub(1, 1) ~= "_" then
            local rank, color = capture_style(name, lang)
            local sr, sc, er, ec = node:range()
            for row = math.max(sr, need_first - 1), math.min(er, need_last - 1) do
              local entry = c.lines[row + 1]
              if entry then
                paint(entry, row == sr and sc or 0, row == er and ec - 1 or max_chars, rank, color)
              end
            end
          end
        end
      end
    elseif vim.bo[buf].syntax ~= "" then
      -- ask the editor what color each word has
      api.nvim_buf_call(buf, function()
        for i, line in ipairs(raw) do
          local lnum = need_first + i - 1
          local entry = c.lines[lnum]
          local pos, len = 1, math.min(#line, max_chars)
          while pos <= len do
            local s = line:find("%S", pos)
            if not s or s > len then break end
            local e = select(2, line:find("^[%w_]+", s)) or s
            local id = fn.synID(lnum, s, 1)
            if id ~= 0 then
              local rank, color = syntax_style(id)
              paint(entry, s - 1, e - 1, rank, color)
            end
            pos = e + 1
          end
        end
      end)
    end

    -- the language server's coloring goes on top, as it does in the editor
    local ft = vim.bo[buf].filetype
    for _, list in ipairs(semantic_tokens(buf)) do
      -- tokens are sorted by line: find the first one at or after need_first
      local lo, hi = 1, #list + 1
      while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if (list[mid].end_line or list[mid].line) < need_first - 1 then lo = mid + 1 else hi = mid end
      end
      for i = lo, #list do
        local t = list[i]
        if t.line > need_last - 1 then break end
        local entry = c.lines[t.line + 1]
        if entry and t.type then
          local rank, color = semantic_style(t, ft)
          if color then
            local to = (t.end_line or t.line) == t.line and t.end_col - 1 or max_chars
            -- code the server greys out (inactive #if branches) is grey all the way through
            paint(entry, t.start_col, to, rank, color, true, t.type == "comment")
          end
        end
      end
    end
  end

  local FUNCS = {
    function_definition = "func", function_declaration = "func", method_definition = "func",
    function_item = "func", method_declaration = "func", preproc_function_def = "macro",
  }
  local TYPES = {
    type_definition = true, struct_specifier = true, enum_specifier = true,
    union_specifier = true, class_specifier = true,
  }

  local function node_name(node, buf)
    local n = node
    for _ = 1, 8 do
      local d = n:field("declarator")[1] or n:field("name")[1]
      if not d then break end
      n = d
      if n:type():find("identifier") then break end
    end
    if n == node then return end
    local ok, text = pcall(vim.treesitter.get_node_text, n, buf)
    if ok and text then return (text:match("^[^\n(]*")) end
  end

  -- { [line] = { name, color, last_line } } for everything that starts on a line
  local function labels_for(buf, c)
    if c.labels then return c.labels end
    c.labels = {}
    local root = ts_root(buf)
    if not root then return c.labels end
    local function walk(node, depth)
      for child in node:iter_children() do
        if child:named() then
          local kind = child:type()
          local sr, _, er = child:range()
          if FUNCS[kind] then
            if FUNCS[kind] == "func" or er - sr >= 3 then
              local name = node_name(child, buf)
              if name and name ~= "" then
                c.labels[sr + 1] = { name, FUNCS[kind] == "func" and colors.func or colors.macro, er + 1 }
              end
            end
          elseif TYPES[kind] then
            if er - sr >= 3 then
              local name = node_name(child, buf)
              if name and name ~= "" then c.labels[sr + 1] = { name, colors.type, er + 1 } end
            end
          elseif depth < 4 and er > sr then
            walk(child, depth + 1)
          end
        end
      end
    end
    walk(root, 0)
    return c.labels
  end

  local function git_lines(buf)
    local out = {}
    local ok, gs = pcall(require, "gitsigns")
    if not ok then return out end
    local ok2, hunks = pcall(gs.get_hunks, buf)
    for _, h in ipairs(ok2 and hunks or {}) do
      if h.type == "delete" or h.added.count == 0 then
        out[math.max(1, h.added.start)] = "delete"
      else
        for l = h.added.start, h.added.start + h.added.count - 1 do
          out[l] = h.type == "add" and "add" or "change"
        end
      end
    end
    return out
  end

  local function diag_lines(buf)
    local out = {}
    for _, d in ipairs(vim.diagnostic.get(buf)) do
      local l = d.lnum + 1
      if not out[l] or d.severity < out[l] then out[l] = d.severity end
    end
    return out
  end

  -- lines matching the current search, while its highlighting is on
  local function search_lines(buf, c)
    local pattern = vim.v.hlsearch == 1 and fn.getreg("/") or ""
    if pattern == "" then return {} end
    if c.search_pattern ~= pattern then
      c.search_pattern, c.search = pattern, {}
      local ok, found = pcall(fn.matchbufline, buf, pattern, 1, "$")
      for _, m in ipairs(ok and found or {}) do c.search[m.lnum] = true end
    end
    return c.search
  end

  -- ---------- drawing ----------
  local function close()
    if state.win and api.nvim_win_is_valid(state.win) then
      pcall(api.nvim_win_close, state.win, true)
    end
    state.win, state.src = nil, nil
  end

  local function wanted(win)
    if not state.enabled or not api.nvim_win_is_valid(win) then return false end
    local buf = api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype ~= "" or vim.bo[buf].filetype == "netrw" then return false end
    local info = fn.getwininfo(win)[1]
    return info ~= nil and info.width - info.textoff - cfg.width >= cfg.min_text_cols
  end

  local TINT = { 0.45, 0.35, 0.18, 0.18 } -- how strongly error / warning / info / hint color a row

  -- braille: a cell is 2 dots wide and 4 tall; DOTS[row][side] is that dot's bit
  local DOTS = { { 0x01, 0x08 }, { 0x02, 0x10 }, { 0x04, 0x20 }, { 0x40, 0x80 } }
  local braille_cache = {}
  local function braille(bits)
    if bits == 0 then return " " end
    local ch = braille_cache[bits]
    if not ch then
      ch = fn.nr2char(0x2800 + bits)
      braille_cache[bits] = ch
    end
    return ch
  end

  local function fit(name, cells)
    if fn.strdisplaywidth(name) > cells then name = fn.strcharpart(name, 0, cells - 1) .. "…" end
    return name .. string.rep(" ", cells - fn.strdisplaywidth(name))
  end

  local function draw()
    local cur = api.nvim_get_current_win()
    if api.nvim_win_get_config(cur).relative ~= "" then
      return close() -- a popup (Telescope etc.) has focus: hide until it's gone
    end
    local src = cur
    if not wanted(src) then
      -- focus is somewhere the map doesn't belong (file list, sidebar): keep it
      -- on the code window in this tab instead
      src = nil
      local best = 0
      for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
        if api.nvim_win_get_config(w).relative == "" and wanted(w) then
          local size = api.nvim_win_get_width(w) * api.nvim_win_get_height(w)
          if w == state.src then size = size * 4 end -- prefer the one it's already on
          if size > best then src, best = w, size end
        end
      end
      if not src then return close() end
    end

    local buf = api.nvim_win_get_buf(src)
    local height = api.nvim_win_get_height(src)
    local width = cfg.width

    -- the map's own window
    if not (state.buf and api.nvim_buf_is_valid(state.buf)) then
      state.buf = api.nvim_create_buf(false, true)
      vim.bo[state.buf].bufhidden = "hide"
    end
    local wincfg = {
      relative = "win", win = src, anchor = "NW", row = 0,
      col = api.nvim_win_get_width(src) - width, width = width, height = height,
      style = "minimal", focusable = false, zindex = 20,
    }
    if state.win and api.nvim_win_is_valid(state.win) and state.src == src then
      api.nvim_win_set_config(state.win, wincfg)
    else
      close()
      wincfg.noautocmd = true
      state.win = api.nvim_open_win(state.buf, false, wincfg)
      vim.wo[state.win].winhighlight = "Normal:Normal"
      vim.wo[state.win].winblend = 0
    end
    state.src = src
    if api.nvim_buf_line_count(state.buf) ~= height then
      local blank = {}
      for i = 1, height do blank[i] = "" end
      api.nvim_buf_set_lines(state.buf, 0, -1, false, blank)
    end

    -- which part of the file the map shows, in whole rows of `per_row` lines
    local n = cfg.lines_per_dot
    local per_row = 4 * n
    local total = api.nvim_buf_line_count(buf)
    local top = fn.line("w0", src)
    local bot = math.max(top, fn.line("w$", src))
    local cursor = api.nvim_win_get_cursor(src)[1]
    local total_rows = math.ceil(total / per_row)
    local off = 0
    if total_rows > height then
      local frac = math.min(1, (top - 1) / math.max(1, total - height))
      off = math.floor(frac * (total_rows - height) + 0.5)
    end
    state.off, state.total, state.height, state.per_row = off, total, height, per_row

    -- the band for what's on screen: its size depends only on how many lines
    -- are showing, so it doesn't grow or shrink as you scroll
    local band_first = math.floor((top - 1) / per_row)
    local band_last = band_first + math.max(1, math.floor((bot - top + 1) / per_row + 0.5)) - 1

    local first_line = off * per_row + 1
    local last_line = math.min(total, (off + height) * per_row)
    local c = buf_cache(buf)
    ensure_lines(buf, c, first_line, last_line)
    local labels = cfg.labels and labels_for(buf, c) or {}
    local mk = marks[buf]
    if not mk then
      mk = { git = git_lines(buf), diag = diag_lines(buf) }
      marks[buf] = mk
    end
    local git, diag = mk.git, mk.diag
    local search = search_lines(buf, c)
    local ncells = width - 2

    -- the function / type the cursor is inside, if its name is above the map
    local pinned
    if cfg.labels then
      local start
      for l, label in pairs(labels) do
        if l <= cursor and cursor <= label[3] and (not start or l > start) then start = l end
      end
      if start and start < first_line then pinned = labels[start] end
    end

    local band_bg = blend(colors.fg, colors.bg, 0.12)
    local rail_bg = blend(colors.fg, colors.bg, 0.4)

    api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
    for row = 0, height - 1 do
      local map_row = off + row
      local l1 = map_row * per_row + 1
      local l2 = math.min(total, l1 + per_row - 1)
      local on_screen = map_row >= band_first and map_row <= band_last
      local brightness = on_screen and cfg.dim_on_screen or cfg.dim
      local chunks = {}
      local function add(text, fg, bg, bold)
        local last = chunks[#chunks]
        local key = (fg or -1) * 16777216 + bg
        if last and last.key == key and not bold then
          last[1] = last[1] .. text
        else
          local group = { bg_group(bg) }
          if fg then group[#group + 1] = fg_group(fg) end
          if bold then group[#group + 1] = "CodeMapBold" end
          chunks[#chunks + 1] = { text, group, key = key }
        end
      end

      -- a name that starts on one of this row's lines
      local label, label_line
      for l = l1, l2 do
        if labels[l] then label, label_line = labels[l], l break end
      end

      -- the row's background: band, then error / warning, then git, then hints.
      -- A row holding a name only answers for the lines from that name on.
      local worst, change
      for l = label_line or l1, l2 do
        if diag[l] and (not worst or diag[l] < worst) then worst = diag[l] end
        local g = git[l]
        if g and g ~= "delete" and (g == "change" or not change) then change = g end
      end
      local bg = on_screen and band_bg or colors.bg
      local plain = bg
      if worst and worst <= 2 then
        bg = blend(colors.diag[worst], bg, TINT[worst])
      elseif change then
        bg = blend(colors.git[change], bg, 0.3)
      elseif worst then
        bg = blend(colors.diag[worst], bg, TINT[worst])
      end

      -- left edge: a dot row for every line git says changed
      local git_bits, git_color = 0, nil
      for k = 0, 3 do
        for l = l1 + k * n, math.min(l2, l1 + k * n + n - 1) do
          if git[l] then
            git_bits = bit.bor(git_bits, DOTS[k + 1][1], DOTS[k + 1][2])
            git_color = git_color or colors.git[git[l]]
          end
        end
      end
      add(braille(git_bits), git_color, bg)

      if row == 0 and pinned and not label then
        local name = fit("↑ " .. pinned[1], ncells)
        add(name, pinned[2], blend(colors.fg, colors.bg, 0.22), true)
      elseif label then
        add(fit(label[1], ncells), label[2], bg, true)
      else
        for cell = 1, ncells do
          local bits, best, best_rank = 0, nil, -1
          for k = 0, 3 do
            for l = l1 + k * n, math.min(l2, l1 + k * n + n - 1) do
              local e = c.lines[l]
              if e then
                for side = 1, 2 do
                  local u = (cell - 1) * 2 + side
                  local r = e.rank[u]
                  if r >= 0 then
                    bits = bit.bor(bits, DOTS[k + 1][side])
                    if r > best_rank then best, best_rank = e.px[u], r end
                  end
                end
              end
            end
          end
          if bits == 0 then
            add(" ", nil, bg)
          else
            local color = blend(best, colors.bg, brightness)
            -- on a colored row, lift the dots toward white so they stay readable
            if bg ~= plain then color = blend(blend(best, colors.fg, 0.6), colors.bg, 0.9) end
            add(braille(bits), color, bg)
          end
        end
      end

      -- right edge: rail beside the band, with the cursor line and search matches
      local edge_bits, edge_color = 0, nil
      for k = 0, 3 do
        for l = l1 + k * n, math.min(l2, l1 + k * n + n - 1) do
          if l == cursor then
            edge_bits = bit.bor(edge_bits, DOTS[k + 1][1], DOTS[k + 1][2])
            edge_color = colors.fg
          elseif search[l] then
            edge_bits = bit.bor(edge_bits, DOTS[k + 1][1], DOTS[k + 1][2])
            edge_color = edge_color or colors.search
          end
        end
      end
      add(braille(edge_bits), edge_color, on_screen and rail_bg or bg)

      for _, chunk in ipairs(chunks) do chunk.key = nil end
      api.nvim_buf_set_extmark(state.buf, ns, row, 0, { virt_text = chunks, virt_text_pos = "overlay" })
    end
  end

  local pending = false
  local function refresh()
    if pending then return end
    pending = true
    vim.schedule(function()
      pending = false
      local ok, err = pcall(draw)
      if not ok then
        close()
        vim.notify_once("code map: " .. tostring(err), vim.log.levels.WARN)
      end
    end)
  end
  _G.CodeMapRefresh = refresh

  -- ---------- mouse ----------
  local function mouse(key, dragging)
    return function()
      local m = fn.getmousepos()
      local on_map = false
      if state.win and api.nvim_win_is_valid(state.win) and state.src and api.nvim_win_is_valid(state.src) then
        local pos = fn.win_screenpos(state.win)
        on_map = m.screenrow >= pos[1] and m.screenrow < pos[1] + state.height
          and m.screencol >= pos[2] and m.screencol < pos[2] + cfg.width
        m.winrow = m.screenrow - pos[1] + 1
      end
      if on_map then
        local row = math.max(1, m.winrow)
        if dragging then
          -- drag: the band follows the mouse from top to bottom of the file
          local frac = math.min(1, math.max(0, (row - 1) / math.max(1, state.height - 1)))
          local topline = math.floor(frac * math.max(0, state.total - state.height) + 1.5)
          api.nvim_win_call(state.src, function()
            fn.winrestview({ topline = topline, lnum = math.min(state.total, topline + math.floor(state.height / 2)) })
          end)
        else
          -- click: go to that spot
          local line = (state.off + row - 1) * state.per_row + math.floor(state.per_row / 2)
          line = math.max(1, math.min(state.total, line))
          api.nvim_win_call(state.src, function()
            api.nvim_win_set_cursor(state.src, { line, 0 })
            vim.cmd("normal! zz")
          end)
        end
        refresh()
        return
      end
      api.nvim_feedkeys(api.nvim_replace_termcodes(key, true, false, true), "n", false)
    end
  end
  vim.keymap.set("n", "<LeftMouse>", mouse("<LeftMouse>", false), { desc = "Click (code map aware)" })
  vim.keymap.set("n", "<LeftDrag>", mouse("<LeftDrag>", true), { desc = "Drag (code map aware)" })

  vim.keymap.set("n", "<leader>nm", function()
    state.enabled = not state.enabled
    refresh()
  end, { desc = "Toggle code map" })

  -- ---------- keeping it up to date ----------
  local group = api.nvim_create_augroup("codemap", {})
  api.nvim_create_autocmd({
    "WinScrolled", "CursorMoved", "CursorMovedI", "VimResized", "WinResized", "WinClosed", "CmdlineLeave",
  }, { group = group, callback = refresh })
  -- views that open in steps (the diff page) aren't laid out yet when these
  -- fire, so look again a moment later
  api.nvim_create_autocmd({ "WinEnter", "BufWinEnter", "BufEnter", "TabEnter", "WinNew" }, {
    group = group,
    callback = function()
      refresh()
      vim.defer_fn(refresh, 120)
      vim.defer_fn(refresh, 500)
    end,
  })
  local function marks_changed()
    marks = {}
    refresh()
  end
  api.nvim_create_autocmd({ "TextChanged", "InsertLeave", "DiagnosticChanged" },
    { group = group, callback = marks_changed })
  api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = marks_changed })
  -- while typing, wait for a pause before redoing the map
  local typing = vim.uv.new_timer()
  api.nvim_create_autocmd("TextChangedI", {
    group = group,
    callback = function()
      typing:stop()
      typing:start(150, 0, vim.schedule_wrap(marks_changed))
    end,
  })
  -- the language server's colors arrive a moment after a file opens or changes
  api.nvim_create_autocmd("LspRequest", {
    group = group,
    callback = function(args)
      local request = args.data and args.data.request
      if request and request.type == "complete" and tostring(request.method):find("semanticTokens") then
        vim.defer_fn(function()
          cache[args.buf] = nil
          refresh()
        end, 80)
      end
    end,
  })
  api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      load_colors()
      cache = {}
      refresh()
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(args) cache[args.buf], marks[args.buf] = nil, nil end,
  })
  load_colors()
  refresh()
end