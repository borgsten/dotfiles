---@alias Util.Bind.Mod 'ALT'|'CONTROL'|'SHIFT'|'SUPER'

---@class Util.Bind.Keys
---@field mods Util.Bind.Mod[]
---@field keys string|string[]

---@class Util.Bind
---@field ALT 'ALT'
---@field CTRL 'CONTROL'
---@field SHFT 'SHIFT'
---@field SPR 'SUPER'
local M = {}

M.ALT = 'ALT'
M.CTRL = 'CONTROL'
M.SHFT = 'SHIFT'
M.SPR = 'SUPER'

-- Hyprland's modmask values
---@type table<Util.Bind.Mod, integer>
local MASK = { SHIFT = 1, CONTROL = 4, ALT = 8, SUPER = 64 }

---@type table<string, string>
local registered = {}

---@param mods Util.Bind.Mod[]
---@return integer
local function modmask(mods)
    local mask = 0
    for _, m in ipairs(mods) do
        mask = mask | assert(MASK[m], ('bind: unknown modifier %q'):format(m))
    end
    return mask
end

---@param keys Util.Bind.Keys
---@param action function|HL.Dispatcher
---@param desc string?
---@param opts HL.BindOptions?
function M.keys(keys, action, desc, opts)
    local o = {}
    for k, v in pairs(opts or {}) do
        o[k] = v
    end
    o.desc = desc

    local list = type(keys.keys) == 'string' and { keys.keys } or keys.keys --[[@as string[] ]]
    local mask = modmask(keys.mods)
    local parts = table.concat(keys.mods, ' + ')
    local prefix = parts ~= '' and parts .. ' + ' or ''

    for _, k in ipairs(list) do
        local combo = prefix .. k
        local id = mask .. ':' .. k:lower()
        local previous = registered[id]
        if previous ~= nil then
            local msg = ('Conflicting keybind %s: %q overrides %q'):format(combo, desc or '', previous)
            UTIL.dbg.warn(msg)
            UTIL.notif.osd(msg)
        end
        registered[id] = desc or ''
        hl.bind(combo, action, o)
    end
end

---@param mods Util.Bind.Mod|Util.Bind.Mod[]
---@param key string|string[]
---@param action function|HL.Dispatcher
---@param desc string?
---@param opts HL.BindOptions?
function M.bind(mods, key, action, desc, opts)
    if type(mods) == 'string' then
        mods = { mods }
    end
    M.keys({ mods = mods, keys = key }, action, desc, opts)
end

return M
