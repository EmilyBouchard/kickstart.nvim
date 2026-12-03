-- Big warning banner while Caps Lock is on.
--   Windows: polls the key state via LuaJIT FFI (GetKeyState).
--   Linux:   reads the keyboard's Caps Lock LED from /sys/class/leds (works on X11 and Wayland,
--            no extra tools needed), falling back to `xset q` on X11 if no LED files exist.

---@return fun(): boolean? is_on Returns nil if no detection method is available.
local function make_detector()
  if vim.fn.has 'win32' == 1 then
    local ok, ffi = pcall(require, 'ffi')
    if not ok then return nil end
    ffi.cdef 'short GetKeyState(int nVirtKey);'
    return function()
      -- Low bit of GetKeyState is the toggle state.
      return bit.band(ffi.C.GetKeyState(0x14), 1) == 1
    end
  end

  if vim.fn.has 'linux' == 1 then
    local led_files = vim.fn.glob('/sys/class/leds/*::capslock/brightness', true, true)
    if #led_files > 0 then
      return function()
        for _, path in ipairs(led_files) do
          local f = io.open(path, 'r')
          if f then
            local value = f:read '*l'
            f:close()
            if value and tonumber(value) and tonumber(value) > 0 then return true end
          end
        end
        return false
      end
    end

    if vim.env.DISPLAY and vim.fn.executable 'xset' == 1 then
      -- Spawning a process each tick is heavier, so poll this one less often (see interval below).
      return function()
        local out = vim.fn.system { 'xset', 'q' }
        return out:match 'Caps Lock:%s+on' ~= nil
      end
    end
  end

  return nil
end

local is_on = make_detector()
if not is_on then return end

local text = '  CAPS LOCK ON  '
local buf, win

vim.api.nvim_set_hl(0, 'CapsLockWarning', { fg = '#ffffff', bg = '#d70000', bold = true })

local function show()
  if win and vim.api.nvim_win_is_valid(win) then return end
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { '', text, '' })
  end
  win = vim.api.nvim_open_win(buf, false, {
    relative = 'editor',
    width = #text,
    height = 3,
    row = 1,
    col = math.floor((vim.o.columns - #text) / 2),
    style = 'minimal',
    focusable = false,
    zindex = 250,
  })
  vim.wo[win].winhighlight = 'Normal:CapsLockWarning'
end

local function hide()
  if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  win = nil
end

local timer = assert(vim.uv.new_timer())
timer:start(
  0,
  100,
  vim.schedule_wrap(function()
    if is_on() then
      show()
    else
      hide()
    end
  end)
)

-- Re-center after a resize.
vim.api.nvim_create_autocmd('VimResized', { callback = hide })
