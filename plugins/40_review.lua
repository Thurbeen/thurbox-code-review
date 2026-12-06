local chrome = require("lib.chrome")
local hover = require("lib.hover")
local panels = require("lib.panels")
local mod_settings = require("lib.settings")
local theme = require("lib.theme")
local ui = require("lib.ui")
local widgets = require("lib.widgets")
local review = require("thurbox-code-review.lib.review")

local NAME = "review"
local AGENT = "agent"
local OPEN = "review.open"
local TOGGLE_PANEL = "sessions.toggle_panel"
local COLLAPSE_TOGGLE_MIN_WIDTH = 5
local COLLAPSE_HINT_MIN_WIDTH = 40

local function shortcut_for(action)
  local registry = thurbox and thurbox.registry
  local first
  for _, binding in ipairs((registry and registry.keys) or {}) do
    if binding.action == action and binding.key then
      if string.match(binding.key, "^f%d+$") then
        return ui.short_chord(binding.key)
      end
      first = first or binding.key
    end
  end
  return first and ui.short_chord(first)
end

local function chip_specs()
  local specs = {
    { name = "Agent", role = "action:terminal.agent" },
  }
  if mod_settings.feature("shell_pane", true) ~= false then
    specs[#specs + 1] =
      { name = "Shell", key = shortcut_for("shell.open"), role = "action:terminal.shell" }
  end
  specs[#specs + 1] = { name = "Review", key = shortcut_for(OPEN), active = true }
  return specs
end

local function chip_text(spec)
  return " " .. (spec.key and (spec.name .. " · " .. spec.key) or spec.name) .. " "
end

local function chips_width(specs)
  local total = #specs - 1
  for _, spec in ipairs(specs) do
    total = total + widgets.len(chip_text(spec))
  end
  return total
end

local function fit_chips(specs, usable)
  if chips_width(specs) <= usable then
    return specs
  end
  for _, spec in ipairs(specs) do
    spec.key = nil
  end
  for index, spec in ipairs(specs) do
    if chips_width(specs) <= usable then
      break
    end
    if spec.name == "Shell" then
      table.remove(specs, index)
    end
  end
  return specs
end

local function chip_style(spec)
  if spec.active then
    return { fg = theme.role("selection_fg"), bg = theme.role("selection_bg"), bold = true }
  end
  return hover.style(
    spec.role,
    { fg = theme.role("inverted_fg"), bg = theme.role("accent_bright"), bold = true },
    { fg = theme.role("text_muted") }
  )
end

local function panel_toggle(width)
  if width < COLLAPSE_TOGGLE_MIN_WIDTH then
    return nil
  end
  local chevron = panels.shown("sessions") and "◀" or "▶"
  local key = width >= COLLAPSE_HINT_MIN_WIDTH and shortcut_for(TOGGLE_PANEL) or nil
  return " " .. chevron .. " ", key and (key .. " ")
end

local function tab_strip(width, border, rule)
  local runs, cursor = {}, 1
  local chevron, hint = panel_toggle(width)
  if chevron then
    local role = "action:" .. TOGGLE_PANEL
    local band = hover.role(role) and theme.role("selection_bg") or nil
    runs[#runs + 1] = { text = chevron, style = { fg = theme.accent, bg = band }, role = role }
    cursor = 1 + widgets.len(chevron)
    if hint then
      runs[#runs + 1] = { text = hint, style = { fg = theme.muted, bg = band }, role = role }
      cursor = cursor + widgets.len(hint)
    end
  end
  local x = chevron and cursor + 1 or 1
  local specs = fit_chips(chip_specs(), math.max(0, (width - 1) - x))
  for index, spec in ipairs(specs) do
    local text = chip_text(spec)
    x = x + (index > 1 and 1 or 0)
    if x + widgets.len(text) > width - 1 then
      break
    end
    runs[#runs + 1] = { text = string.rep(rule, x - cursor), style = border }
    runs[#runs + 1] = { text = text, style = chip_style(spec), role = spec.role }
    cursor = x + widgets.len(text)
    x = cursor
  end
  return runs, cursor
end

local function failed_body(message, width, level, border)
  return {
    type = "text",
    text = {
      { { text = "the review could not be drawn", style = { fg = theme.bad, bold = true } } },
      {
        { text = widgets.keep_left(message, math.max(0, width - 2)), style = { fg = theme.muted } },
      },
    },
    frame = {
      title = { { text = chrome.label("Review", level), style = chrome.title_style(level) } },
      title_align = "right",
      border_type = chrome.border_type(level),
      border_style = border,
    },
  }
end

local function enter()
  command("focus", { text = NAME })
end

local function back()
  command("focus", { text = NAME, toggle = true })
end

local function show_agent()
  command("action", { text = "terminal.agent" })
  command("focus", { text = AGENT })
end

local pane = {
  name = NAME,
  slot = "center",
  slot_mode = "switch",
  order = 40,
  focusable = true,
  pure = false,

  keys = {
    {
      key = "f7",
      action = OPEN,
      desc = "review this session's changes; in the review, back to where you were",
      scope = "global",
      group = "Panels",
    },
    { key = "pageup", action = "review.page_up", desc = "scroll a page up" },
    { key = "pagedown", action = "review.page_down", desc = "scroll a page down" },
  },

  commands = {
    { action = OPEN, desc = "review this session's changes, or leave the review" },
  },

  pills = { { action = OPEN, label = "Review", priority = 20 } },

  settings = review.SETTINGS,
  capabilities = review.CAPABILITIES,

  render = function(ctx)
    local width = ctx.width or 0
    local level = chrome.level(ctx.focused)
    local border = chrome.border_style(level)
    local strip, reserved = tab_strip(width, border, chrome.rule(level))
    local ok, body = pcall(
      review.render,
      ctx,
      { level = level, border = border, strip = strip, reserved = reserved }
    )
    if ok then
      return body
    end
    return failed_body(tostring(body), width, level, border)
  end,

  on_key = function(key)
    return review.on_key(key)
  end,

  on_click = function(hit)
    return review.on_click(hit)
  end,

  on_scroll = function(wheel)
    return review.on_scroll(wheel)
  end,

  on_action = function(action)
    if action == OPEN then
      if thurbox.focus == NAME then
        back()
      else
        enter()
      end
      return true
    end
    if thurbox.focus ~= NAME then
      if action == "review.close" then
        return true
      end
      enter()
    end
    return review.on_action(action, function()
      if action == "review.send" then
        show_agent()
      else
        back()
      end
    end)
  end,
}

for _, binding in ipairs(review.KEYS) do
  pane.keys[#pane.keys + 1] = binding
end

return pane
