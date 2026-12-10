--------------------------------------------------------------------------------
---                               SCRATCHPAD                                 ---
--------------------------------------------------------------------------------

---@class Config.Scratchpad
---@field class string         regex matched against the window's class
---@field bind Util.Bind.Keys  keybind to toggle scratchpad
---@field cmd? string          omit to only adopt a window you start yourself
---@field size? number         fraction of the monitor, 0.0-1.0 (default 0.8)
---@field workspace? string    defaults to `"special:" .. name`

local M = {}

local b = UTIL.bind

---@type table<string, Config.Scratchpad>
local DEFAULTS = {
    scratch = {
        class = 'com.scratch',
        bind = { mods = { b.SPR }, keys = { 'Q', 'S' } },
        cmd = 'scratch',
        size = 0.8,
    },
}

---@class Scratchpad
---@field toggle fun()
---@field setup fun()

---@param name string
---@param spec Config.Scratchpad
---@return Scratchpad
local function new(name, spec)
    local dbg = UTIL.dbg
    local class = assert(spec.class, ("scratchpad %s: 'class' is required"):format(name))
    local bind = assert(spec.bind, ("scratchpad %s: 'bind' is required"):format(name))
    local cmd = spec.cmd
    local workspace = spec.workspace or ('special:' .. name)
    local size = spec.size or 0.8
    local tag = 'scratch-' .. name

    local S = {}

    ---@param w HL.Window
    ---@return boolean
    local function hasTag(w)
        local tags = w.tags
        if type(tags) == 'table' then
            for _, t in ipairs(tags) do
                if t == tag or t == tag .. '*' then
                    return true
                end
            end
            return false
        end
        return tags == tag or tags == tag .. '*'
    end

    ---@return HL.Window|nil
    local function findWindow()
        for _, w in ipairs(hl.get_windows({})) do
            if hasTag(w) then
                return w
            end
        end
        return nil
    end

    ---@param w HL.Window
    local function isStashed(w)
        return w.workspace.name == workspace
    end

    --- By name, not userdata identity: identity would depend on Hyprland
    --- handing back the same object.
    ---@param w HL.Window
    local function isOnActiveWorkspace(w)
        local active = hl.get_active_workspace()
        return active ~= nil and w.workspace.name == active.name
    end

    ---@param w HL.Window
    local function stash(w)
        dbg.debug(('scratchpad %s: stashing %s(%s)'):format(name, w.title, w.stable_id))
        hl.dispatch(hl.dsp.window.move({ workspace = workspace, follow = false, window = w }))
    end

    ---@param w HL.Window
    local function unstash(w)
        local active = hl.get_active_workspace()
        if active == nil then
            dbg.error(('scratchpad %s: no active workspace'):format(name))
            return
        end
        dbg.debug(('scratchpad %s: summoning %s(%s) to %s'):format(name, w.title, w.stable_id, active.name))
        hl.dispatch(hl.dsp.window.move({ workspace = active.name, follow = true, window = w }))
    end

    function S.toggle()
        local w = findWindow()
        if w == nil then
            if cmd == nil then
                dbg.info(('scratchpad %s: no window and no cmd configured, nothing to do'):format(name))
                return
            end
            dbg.warn(('scratchpad %s: no window, launching %q'):format(name, cmd))
            hl.exec_cmd(cmd)
            return
        end

        if isStashed(w) or not isOnActiveWorkspace(w) then
            unstash(w)
            hl.dispatch(hl.dsp.window.alter_zorder({ mode = 'top', window = w }))
            hl.dispatch(hl.dsp.focus({ window = w }))
        else
            stash(w)
        end
    end

    function S.setup()
        hl.window_rule({
            name = 'scratchpad-tag-' .. name,
            match = { class = class },
            tag = '+' .. tag,
        })

        hl.window_rule({
            name = 'scratchpad-' .. name,
            match = { tag = tag },
            center = true,
            float = true,
            size = { ('monitor_w * %s'):format(size), ('monitor_h * %s'):format(size) },
            workspace = workspace .. ' silent',
        })

        if cmd ~= nil then
            hl.on('hyprland.start', function()
                hl.exec_cmd(cmd)
            end)
        end

        b.keys(bind, S.toggle, 'Toggle scratchpad ' .. name)
    end

    return S
end

function M.setup()
    for name, spec in pairs(UTIL.config.section('scratchpads', DEFAULTS)) do
        new(name, spec).setup()
    end
end

return M
