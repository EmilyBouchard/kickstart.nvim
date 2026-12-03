-- Toggleable bottom terminal. The terminal buffer is kept alive when hidden,
-- so the shell / REPL session survives toggling.
local term_buf = nil
local height = 15

-- On Windows, :terminal defaults to cmd.exe. Prefer PowerShell 7 (pwsh), else Windows PowerShell.
-- Elsewhere (nil) the normal 'shell' option is used.
local term_shell
if vim.fn.has 'win32' == 1 then
  term_shell = (vim.fn.executable 'pwsh' == 1 and 'pwsh' or 'powershell') .. ' -NoLogo'
end

local function term_win()
  if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_get_buf(win) == term_buf then return win end
    end
  end
end

local function toggle_terminal()
  local win = term_win()
  if win then
    vim.api.nvim_win_hide(win)
    return
  end

  vim.cmd('botright ' .. height .. 'split')
  if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
    vim.api.nvim_win_set_buf(0, term_buf)
  else
    vim.cmd('terminal' .. (term_shell and (' ' .. term_shell) or ''))
    term_buf = vim.api.nvim_get_current_buf()
    vim.bo[term_buf].bufhidden = 'hide'
  end
  vim.wo.winfixheight = true
  vim.cmd 'startinsert'
end

vim.keymap.set('n', '<leader>tt', toggle_terminal, { desc = '[T]oggle [T]erminal' })
-- Also usable from inside the terminal: leave Terminal mode, then toggle.
vim.keymap.set('t', '<C-\\><C-t>', function()
  vim.cmd 'stopinsert'
  toggle_terminal()
end, { desc = 'Toggle terminal' })
