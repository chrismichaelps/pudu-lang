-- The Pudu language server, started by `vim.lsp.enable("pudu")`.
-- Its root is the nearest directory holding `pudu.toml`, else the repository root.
return {
  cmd = { "pudu", "lsp" },
  filetypes = { "pudu" },
  root_markers = { "pudu.toml", ".git" },
}
