-- Disable built-in netrw so it doesn't show up when opening a directory
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Configure Atom One Dark Colorscheme (fallback when Matugen colors are absent)
require("onedark").setup({
  style = "dark", -- Authentic Atom One Dark style
  transparent = true, -- Transparent glassmorphism matching Kitty background
  term_colors = true,
  ending_tildes = false,
  cmp_itemkind_reverse = false,
  code_style = {
    comments = "italic",
    keywords = "italic",
    functions = "italic",
    conditionals = "italic",
    strings = "none",
    variables = "none",
  },
  lualine = {
    transparent = true,
  },
})

local uv = vim.uv or vim.loop
local matugen_dir = vim.fn.stdpath("config") .. "/colors"
local matugen_path = matugen_dir .. "/matugen.lua"

local function apply_transparency()
  for _, group in ipairs({
    "Normal",
    "NormalNC",
    "NormalFloat",
    "FloatBorder",
    "SignColumn",
    "EndOfBuffer",
    "StatusLine",
    "StatusLineNC",
  }) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok and type(hl) == "table" then
      hl.bg = "NONE"
      hl.ctermbg = "NONE"
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end

local function apply_colorscheme()
  if uv.fs_stat(matugen_path) then
    _G.matugen_colors = nil
    local ok = pcall(vim.cmd, "colorscheme matugen")
    if not ok then
      require("onedark").load()
    end
  else
    require("onedark").load()
  end
  apply_transparency()
end

apply_colorscheme()

-- Configure Smooth Animated Cursor (smear-cursor.nvim)
-- This completely solves Kitty cursor trail limitations in Neovim!
require("smear_cursor").setup({
  stiffness = 0.8,              -- 0.1 (loose) to 1.0 (stiff)
  trailing_stiffness = 0.5,
  distance_stop_animating = 0.5,
  hide_target_hack = false,
})

-- Configure Smooth Scrolling (neoscroll.nvim)
require("neoscroll").setup({
  mappings = { "<C-u>", "<C-d>", "<C-b>", "<C-f>", "<C-y>", "<C-e>", "zt", "zz", "zb" },
  hide_cursor = true,          -- Hide cursor while scrolling
  stop_eof = true,             -- Stop at <EOF> when scrolling downwards
  respect_scrolloff = false,   -- Stop scrolling when the cursor reaches the scrolloff margin
  cursor_scrolls_alone = true, -- The cursor will keep on scrolling even if the window cannot scroll further
  easing_function = "quadratic", -- "linear", "quadratic", "cubic", "quartic", "quintic", "circular", "sine"
})

-- Configure Beautiful UI Prompts (dressing.nvim)
require("dressing").setup({
  input = {
    enabled = true,
    default_prompt = "➤ ",
    border = "rounded",
    relative = "editor",
    prefer_width = 40,
  },
  select = {
    enabled = true,
    backend = { "telescope", "builtin" },
  },
})

-- Configure Indent Guides (indent-blankline.nvim)
require("ibl").setup({
  indent = { char = "│" },
  scope = { enabled = true, show_start = false, show_end = false },
})

-- Configure LSP Progress Spinner (fidget.nvim)
require("fidget").setup({})

-- Configure Statusline & Telescope (Matugen wallpaper colors with Atom One Dark fallback)
local one_dark = {
  bg       = "#21252b",
  fg       = "#abb2bf",
  red      = "#e06c75",
  green    = "#98c379",
  yellow   = "#e5c07b",
  blue     = "#61afef",
  purple   = "#c678dd",
  cyan     = "#56b6c2",
  orange   = "#d19a66",
  dark_bg  = "#1e2227",
  gray     = "#3e4451",
  subtext  = "#5c6370",
}

local function get_active_palette()
  local m = vim.g.colors_name == "matugen" and _G.matugen_colors or nil
  if type(m) == "table" then
    return {
      bg = "NONE",
      fg = m.fg,
      red = m.error,
      green = m.tertiary,
      yellow = m.secondary,
      blue = m.primary,
      purple = m.secondary,
      cyan = m.tertiary,
      orange = m.primary,
      dark_bg = m.bg,
      gray = m.surface_high,
      subtext = m.muted,
      outline = m.outline,
    }
  end
  return one_dark
end

local function build_lualine_theme(p)
  local inactive_bg = p.bg == "NONE" and "NONE" or p.dark_bg
  return {
    normal = {
      a = { bg = p.blue, fg = p.dark_bg, gui = "bold" },
      b = { bg = p.gray, fg = p.fg },
      c = { bg = p.bg, fg = p.subtext },
    },
    insert = {
      a = { bg = p.green, fg = p.dark_bg, gui = "bold" },
    },
    visual = {
      a = { bg = p.purple, fg = p.dark_bg, gui = "bold" },
    },
    replace = {
      a = { bg = p.red, fg = p.dark_bg, gui = "bold" },
    },
    command = {
      a = { bg = p.yellow, fg = p.dark_bg, gui = "bold" },
    },
    inactive = {
      a = { bg = inactive_bg, fg = p.subtext },
      b = { bg = inactive_bg, fg = p.subtext },
      c = { bg = inactive_bg, fg = p.subtext },
    },
  }
end

local function apply_telescope_highlights(p)
  vim.api.nvim_set_hl(0, "TelescopeNormal", { fg = p.fg, bg = "NONE" })
  vim.api.nvim_set_hl(0, "TelescopeBorder", { fg = p.outline or p.gray, bg = "NONE" })
  vim.api.nvim_set_hl(0, "TelescopePromptBorder", { fg = p.blue, bg = "NONE" })
  vim.api.nvim_set_hl(0, "TelescopePromptTitle", { fg = p.dark_bg, bg = p.blue, bold = true })
  vim.api.nvim_set_hl(0, "TelescopeResultsTitle", { fg = p.dark_bg, bg = p.purple, bold = true })
  vim.api.nvim_set_hl(0, "TelescopePreviewTitle", { fg = p.dark_bg, bg = p.green, bold = true })
  vim.api.nvim_set_hl(0, "TelescopePromptPrefix", { fg = p.cyan, bold = true })
  vim.api.nvim_set_hl(0, "TelescopeSelection", { bg = p.gray, fg = p.fg, bold = true })
  vim.api.nvim_set_hl(0, "TelescopeSelectionCaret", { fg = p.blue, bold = true })
end

local function configure_statusline_and_telescope()
  local p = get_active_palette()
  require("lualine").setup({
    options = {
      theme = build_lualine_theme(p),
      globalstatus = true,
      component_separators = { left = "│", right = "│" },
      section_separators = { left = "", right = "" },
      disabled_filetypes = {
        statusline = { "dashboard", "alpha", "starter" },
      },
    },
    sections = {
      lualine_a = { { "mode", icon = "" } },
      lualine_b = {
        { "branch", icon = "", color = { fg = p.purple, gui = "bold" } },
        {
          "diff",
          diff_color = {
            added = { fg = p.green },
            modified = { fg = p.yellow },
            removed = { fg = p.red },
          },
        },
        {
          "diagnostics",
          sources = { "nvim_diagnostic" },
          symbols = { error = " ", warn = " ", info = " ", hint = "󰌵 " },
          diagnostics_color = {
            error = { fg = p.red },
            warn = { fg = p.yellow },
            info = { fg = p.blue },
            hint = { fg = p.cyan },
          },
        },
      },
      lualine_c = { { "filename", path = 1, color = { fg = p.fg, gui = "bold" } } },
      lualine_x = {
        {
          function()
            local clients = vim.lsp.get_clients({ bufnr = 0 })
            if #clients == 0 then return "" end
            local names = {}
            for _, c in ipairs(clients) do table.insert(names, c.name) end
            return " " .. table.concat(names, ", ")
          end,
          color = { fg = p.cyan, gui = "bold" },
        },
        { "filetype", color = { fg = p.orange } },
      },
      lualine_y = { { "progress", color = { fg = p.yellow } } },
      lualine_z = { { "location", icon = "", color = { bg = p.blue, fg = p.dark_bg, gui = "bold" } } },
    },
  })

  apply_telescope_highlights(p)
end

configure_statusline_and_telescope()



-- Configure Git Gutter Indicators (gitsigns.nvim)
require("gitsigns").setup({
  signs = {
    add          = { text = "▎" },
    change       = { text = "▎" },
    delete       = { text = "" },
    topdelete    = { text = "" },
    changedelete = { text = "░" },
    untracked    = { text = "▎" },
  },
  on_attach = function(bufnr)
    local gs = package.loaded.gitsigns

    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Navigation
    map("n", "]c", function()
      if vim.wo.diff then return "]c" end
      vim.schedule(function() gs.next_hunk() end)
      return "<Ignore>"
    end, { expr = true, desc = "Next Git Hunk" })

    map("n", "[c", function()
      if vim.wo.diff then return "[c" end
      vim.schedule(function() gs.prev_hunk() end)
      return "<Ignore>"
    end, { expr = true, desc = "Prev Git Hunk" })

    -- Actions
    map("n", "<leader>hs", gs.stage_hunk, { desc = "Stage Hunk" })
    map("n", "<leader>hr", gs.reset_hunk, { desc = "Reset Hunk" })
    map("v", "<leader>hs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, { desc = "Stage Hunk (Visual)" })
    map("v", "<leader>hr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, { desc = "Reset Hunk (Visual)" })
    map("n", "<leader>hS", gs.stage_buffer, { desc = "Stage Buffer" })
    map("n", "<leader>hu", gs.undo_stage_hunk, { desc = "Undo Stage Hunk" })
    map("n", "<leader>hR", gs.reset_buffer, { desc = "Reset Buffer" })
    map("n", "<leader>hp", gs.preview_hunk, { desc = "Preview Hunk Inline" })
    map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, { desc = "Blame Line" })
    map("n", "<leader>tb", gs.toggle_current_line_blame, { desc = "Toggle Git Blame Line" })
    map("n", "<leader>hd", gs.diffthis, { desc = "Diff Against Index" })
    map("n", "<leader>hD", function() gs.diffthis("~") end, { desc = "Diff Against Last Commit" })
    map("n", "<leader>td", gs.toggle_deleted, { desc = "Toggle Git Deleted Lines" })

    -- Text object
    map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", { desc = "Select Git Hunk" })
  end,
})

-- Configure Tabline/Bufferline (bufferline.nvim)
require("bufferline").setup({
  options = {
    diagnostics = "nvim_lsp",
    always_show_bufferline = true,
    show_buffer_close_icons = true,
    show_close_icon = true,
  },
})

-- Buffer Navigation Keymaps
vim.keymap.set("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
vim.keymap.set("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
vim.keymap.set("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "Delete Buffer" })

local function watch_matugen()
  if _G.matugen_nvim_watcher then
    pcall(function() _G.matugen_nvim_watcher:stop() end)
    pcall(function() _G.matugen_nvim_watcher:close() end)
    _G.matugen_nvim_watcher = nil
  end
  if not uv.fs_stat(matugen_dir) then
    return
  end
  local watcher = uv.new_fs_event()
  if not watcher then
    return
  end
  local debounce_timer = nil
  watcher:start(matugen_dir, {}, vim.schedule_wrap(function(err, filename)
    if err or (filename and filename ~= "matugen.lua") then
      return
    end
    if debounce_timer then
      debounce_timer:stop()
      debounce_timer:close()
    end
    debounce_timer = uv.new_timer()
    if not debounce_timer then
      return
    end
    debounce_timer:start(50, 0, vim.schedule_wrap(function()
      if debounce_timer then
        debounce_timer:stop()
        debounce_timer:close()
        debounce_timer = nil
      end
      if uv.fs_stat(matugen_path) then
        apply_colorscheme()
      end
    end))
  end))
  _G.matugen_nvim_watcher = watcher
end

local theme_group = vim.api.nvim_create_augroup("MatugenThemeSync", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
  group = theme_group,
  callback = function()
    apply_transparency()
    configure_statusline_and_telescope()
  end,
})
vim.api.nvim_create_autocmd("VimLeavePre", {
  group = theme_group,
  callback = function()
    if _G.matugen_nvim_watcher then
      pcall(function() _G.matugen_nvim_watcher:stop() end)
      pcall(function() _G.matugen_nvim_watcher:close() end)
      _G.matugen_nvim_watcher = nil
    end
  end,
})

watch_matugen()


