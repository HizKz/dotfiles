vim.g.mapleader = " "
vim.g.maplocalleader = " "
local lazyroot = vim.fn.stdpath("data") .. "/dotfiles-lazy"
local lazypath = lazyroot .. "/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local output = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath })
  if vim.v.shell_error ~= 0 then error("lazy.nvim bootstrap failed: " .. output) end
end
vim.opt.rtp:prepend(lazypath)
require("lazy").setup("plugins", { root = lazyroot, defaults = { lazy = false }, checker = { enabled = false } })
require("config.migrated")
