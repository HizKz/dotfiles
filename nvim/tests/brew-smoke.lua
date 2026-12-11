-- Run with the configured Neovim in an isolated HOME/XDG and non-Nix PATH.
local function check(value, message)
  if not value then error(message) end
end
for key, expected in pairs({ k = "h", t = "j", n = "k", s = "l" }) do
  check(vim.fn.maparg(key, "n") == expected, "unexpected mapping: " .. key)
end
check(vim.fn.maparg("<Space>e", "n") ~= "", "missing Oil mapping")
check(vim.fn.maparg("<Space>ff", "n") ~= "", "missing search mapping")
check(pcall(require, "oil"), "Oil unavailable")
check(pcall(require, "conform"), "Conform unavailable")
for _, executable in ipairs({ "fd", "rg", "gopls", "prettier", "vue-language-server", "typescript-language-server" }) do
  local path = vim.fn.exepath(executable)
  check(path ~= "" and not path:find("/nix/", 1, true) and not path:find("/.nix-profile/", 1, true),
    "missing or Nix-provided executable: " .. executable .. " " .. path)
end
for _, language in ipairs({ "lua", "go", "json" }) do
  local ok, result = pcall(vim.treesitter.language.add, language)
  check(ok and result ~= false, "missing parser: " .. language)
end
print("brew Neovim smoke: ok")
