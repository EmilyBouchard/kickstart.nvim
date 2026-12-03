-- Haskell specific keymaps (haskell-tools.nvim)
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'haskell', 'cabal' },
  callback = function(args)
    local ht = require 'haskell-tools'
    vim.keymap.set('n', '<leader>rr', ht.repl.toggle, { buffer = args.buf, desc = 'Haskell: toggle REPL (cabal repl)' })
  end,
})

-- Code lenses (evaluate `-- >>>` comments, add type signatures, explicit imports, ...)
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not (client and client:supports_method('textDocument/codeLens')) then return end
    vim.lsp.codelens.enable(true, { bufnr = args.buf })
    vim.keymap.set('n', '<leader>cl', vim.lsp.codelens.run, { buffer = args.buf, desc = 'LSP: run code [l]ens' })
  end,
})
