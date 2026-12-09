return {
  {
    "LazyVim/LazyVim",
    priority = 1000,
    opts = {
      colorscheme = "matugen",
    },
    init = function()
      local path = vim.fn.stdpath("config") .. "/colors/matugen.lua"
      local uv = vim.uv or vim.loop
      local watcher = uv.new_fs_event()

      local function reload()
        if vim.fn.filereadable(path) == 1 then
          vim.cmd("colorscheme matugen")
        end
      end

      vim.defer_fn(reload, 0)
      if watcher then
        watcher:start(path, {}, vim.schedule_wrap(function()
          reload()
        end))
        _G.matugen_nvim_watcher = watcher
      end
    end,
  },
}
