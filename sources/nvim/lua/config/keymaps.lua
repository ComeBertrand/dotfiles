-- ============================================================================
-- NEOVIM KEY MAPPINGS
-- ============================================================================
-- Key mappings migrated from Vim config
-- Note: LSP and plugin-specific mappings are defined in their respective configs

local map = vim.keymap.set
local opts = { noremap = true, silent = true }

-- ============================================================================
-- WINDOW NAVIGATION (Ctrl+h/j/k/l, Normal + Terminal Mode, zellij-aware)
-- ============================================================================
-- Move to the nvim split in that direction. At the edge of nvim, hand focus
-- to the neighbouring zellij pane when running inside zellij; outside zellij
-- (or with nothing there) the key is a silent no-op.
local nav_dirs = { h = "left", j = "down", k = "up", l = "right" }

local function has_split(key)
  return vim.fn.winnr(key) ~= vim.fn.winnr()
end

local function zellij_move_focus(key)
  if vim.env.ZELLIJ then
    -- Async, errors ignored: at a zellij edge this is a no-op anyway
    pcall(vim.system, { "zellij", "action", "move-focus", nav_dirs[key] })
  end
end

for key, dir in pairs(nav_dirs) do
  local lhs = "<C-" .. key .. ">"
  local map_opts = vim.tbl_extend("force", opts, { desc = "Navigate " .. dir })

  map("n", lhs, function()
    if has_split(key) then
      vim.cmd.wincmd(key)
    else
      zellij_move_focus(key)
    end
  end, map_opts)

  -- Terminal mode: when leaving the terminal (to a split or a zellij pane),
  -- leave insert mode and flag it so the WinEnter autocmd restores it on
  -- return. With nowhere to go (edge, outside zellij), stay in insert mode.
  map("t", lhs, function()
    if has_split(key) then
      vim.b.terminal_insert = true
      vim.cmd("stopinsert")
      vim.cmd.wincmd(key)
    elseif vim.env.ZELLIJ then
      vim.b.terminal_insert = true
      vim.cmd("stopinsert")
      zellij_move_focus(key)
    end
  end, map_opts)
end

-- ============================================================================
-- WINDOW RESIZING (Normal Mode)
-- ============================================================================
map("n", "<leader>wh", "<C-w>_", opts)           -- Maximize height
map("n", "<leader>wv", "<C-w>|", opts)           -- Maximize width
map("n", "<leader>we", "<C-w>=", opts)           -- Equalize sizes
map("n", "<leader>wl", "20<C-w><", opts)         -- Decrease width
map("n", "<leader>wr", "20<C-w>>", opts)         -- Increase width


-- ============================================================================
-- WINDOW RESIZING (Terminal Mode)
-- ============================================================================
map("t", "<leader>wh", "<C-\\><C-n><C-w>_", opts)
map("t", "<leader>wv", "<C-\\><C-n><C-w>|", opts)
map("t", "<leader>we", "<C-\\><C-n><C-w>=", opts)
map("t", "<leader>wl", "<C-\\><C-n>20<C-w><", opts)
map("t", "<leader>wr", "<C-\\><C-n>20<C-w>>", opts)

-- ============================================================================
-- TERMINAL
-- ============================================================================
map("n", "<leader>th", ":split | terminal<CR>", opts)   -- Horizontal terminal
map("n", "<leader>tv", ":vsplit | terminal<CR>", opts)  -- Vertical terminal
map("t", "<C-[>", function()
  local win = vim.api.nvim_get_current_win()
  local config = vim.api.nvim_win_get_config(win)
  if config.relative ~= "" then
    -- Floating window (yazi, etc.): close it
    vim.api.nvim_win_close(win, true)
  else
    -- Regular terminal: exit insert mode
    vim.b.terminal_insert = false
    vim.cmd("stopinsert")
  end
end, opts)
map("t", "<C-v>", '<C-\\><C-n>"+pi', opts)              -- Paste in terminal

-- ============================================================================
-- ZELLIJ INTEGRATION
-- ============================================================================
-- \z - Toggle fullscreen for current zellij pane (works from nvim without
--      leaving locked mode). Uses defer_fn to let zellij finish resizing
--      before forcing a full terminal redraw.
map("n", "<leader>z", function()
  vim.fn.system("zellij action toggle-fullscreen")
  vim.defer_fn(function()
    vim.cmd("wincmd =")
    vim.cmd("mode")
    vim.cmd("redraw!")
  end, 50)
end, opts)

-- ============================================================================
-- SEARCH
-- ============================================================================
map("n", "<leader><space>", ":nohlsearch<CR>", opts)  -- Clear highlighting

-- ============================================================================
-- CLIPBOARD
-- ============================================================================
map("n", "<leader>cp", function()
  local path = vim.fn.fnamemodify(vim.fn.expand("%"), ":.")
  vim.fn.setreg("+", path)
  vim.notify(path, vim.log.levels.INFO)
end, { noremap = true, silent = true, desc = "Copy relative file path" })

-- ============================================================================
-- EDITING
-- ============================================================================
-- Replace word under cursor with register 0 (last yanked text)
map("n", "S", 'diw"0P', opts)

-- ============================================================================
-- QUICK REFERENCE (LSP mappings in plugins/init.lua)
-- ============================================================================
--
-- NAVIGATION (defined here)
--   Ctrl+H/J/K/L    Move between splits
--   \wh/wv/we       Window sizing
--   \z              Toggle zellij fullscreen
--   \th/\tv         Open terminal
--   jk              Exit terminal mode
--
-- LSP (defined in plugins/init.lua)
--   \b              Go to definition
--   \r              Find references
--   \R              Rename symbol
--   \a              Code actions
--   K               Hover documentation
--   ]d / [d         Next/previous diagnostic
--
-- TELESCOPE (defined in plugins/init.lua)
--   \f              Find files
--   ;               Find buffers
--   \g              Live grep
--
-- GIT (defined in plugins/init.lua)
--   ]h / [h         Next/previous hunk
--   \hs             Stage hunk
--   \hu             Undo hunk
--   \hp             Preview hunk
--
-- TESTS (defined in plugins/init.lua)
--   \tn             Run nearest test
--   \tf             Run test file
--   \ts             Run test suite
--   \tl             Run last test
