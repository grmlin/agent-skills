-- Rex actions for the `ticket` script: a worktree per GitHub issue, opened in a
-- window of its own with a coding agent running in it.
--
-- Install: link this file beside ~/.config/rex/init.lua and add
--   pcall(require, "tickets")
-- to init.lua, then run `rex config reload`. The actions appear in the command
-- palette; bind keys with rex.bind("…", "ticket_start") if you like.
--
-- The git work lives in scripts/ticket, which must be on PATH as `ticket`; this
-- file only asks and opens windows.

local TICKET = "ticket"
local AGENTS = { "claude", "codex", "agy" }
local TERMINAL = "com.superlogical.terminal"

-- The directory of the focused terminal, as its shell last reported it.
local function focused_dir(ctx)
  local ok, r = pcall(rex.block.call, TERMINAL, "pwd", { block_id = ctx.block_id })
  local dir = ok and r and r.pwd
  if not dir or dir == "" then return nil end
  -- OSC 7 reports file://host/path, percent-encoded.
  dir = dir:gsub("^file://[^/]*", "")
  dir = dir:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
  return dir
end

-- The main checkout's name, for the window label. Falls back to the directory's.
local function repo_name(dir)
  local r = rex.exec({ "git", "-C", dir, "rev-parse", "--path-format=absolute", "--git-common-dir" }, { timeout = 10 })
  if r and not r.ok then error(dir .. " is not inside a git repository", 0) end
  local common = r and r.stdout:gsub("%s+$", "") or dir .. "/.git"
  return common:gsub("/[^/]*$", ""):match("[^/]+$") or "repo"
end

-- A window running `ticket …` in dir. interactive: the shell reads its startup
-- files, so ticket, gh and the agents are on PATH the way they are at the prompt.
-- keep_open: for output to read. Otherwise the window closes when the agent
-- ends, but stays when the command fails within a minute — `ticket` refusing a
-- closed issue or an agent that does not start must not vanish with its message.
local function window(label, dir, argv, keep_open)
  local options = { cwd = dir, command = argv, interactive = true }
  if keep_open then
    options.exit = { on_completion = false }
  else
    options.exit = { quick_exit_threshold_ms = 60000 }
  end
  return {
    window_label = label,
    layout = rex.layout.block{ flavor = TERMINAL .. ".shell", options = options },
  }
end

-- The label of a ticket's window: start gives it, remove closes the window by it.
local function ticket_label(nr, repo)
  return nr and ("#" .. nr .. " " .. repo)
end

local function target_dir(ctx, args)
  local dir = args.dir or focused_dir(ctx)
  if not dir then
    error("no directory: focus a terminal inside the repository, or pass dir=…", 0)
  end
  return dir
end

-- Ask with rex.ui. Returns the answer, or nil and what to do instead:
-- "stop" when the person closed the prompt, "terminal" when Rex cannot show one
-- — always the case when the action is run through `rex do` rather than from
-- the app — and `ticket --ask` asks in the new window instead.
local function prompt(ask, opts)
  local answer, why = ask(opts)
  if answer ~= nil then return answer end
  if why == "cancelled" then return nil, "stop" end
  if why == "unsupported" or why == "no_client" then return nil, "terminal" end
  error("no answer to \"" .. opts.title .. "\": " .. tostring(why), 0)
end

-- The issue number from args or a prompt, digits only. nil plus "stop" or "terminal".
local function number(args, title)
  local nr, instead = args.nr, nil
  if nr == nil then
    nr, instead = prompt(rex.ui.input, { title = title, placeholder = "42" })
    if nr == nil then return nil, instead end
  end
  nr = tostring(nr):gsub("^%s*#?", ""):match("^(%d+)%s*$")
  if not nr then error("that is not an issue number", 0) end
  return nr
end

local function start(ctx, args, spike)
  local dir = target_dir(ctx, args)
  local repo = repo_name(dir)
  local what = spike and "Spike" or "Ticket"
  local argv = { TICKET }

  local nr, instead = number(args, what .. " in " .. repo .. ": issue number")
  if instead == "stop" then return end
  local agent = args.agent
  if nr and not agent then
    agent, instead = prompt(rex.ui.pick, { title = what .. " #" .. nr .. ": which agent?", items = AGENTS })
    if instead == "stop" then return end
  end

  if instead == "terminal" then argv[#argv + 1] = "--ask" end
  if nr then argv[#argv + 1] = nr end
  if spike then argv[#argv + 1] = "--spike" end
  if agent then argv[#argv + 1] = agent end
  local spec = window(ticket_label(nr, repo) or (what:lower() .. " " .. repo), dir, argv, false)
  if args.dry then return spec end
  return rex.session.new_window(spec)
end

rex.action{
  name = "ticket_start",
  title = "Ticket: Start or Resume",
  description = "Create or reuse the worktree of a GitHub issue and start an agent in a new window.",
  args = { nr = "any?", agent = "string?", spike = "boolean?", dir = "string?", dry = "boolean?" },
  run = function(ctx, args) return start(ctx, args, args.spike) end,
}

rex.action{
  name = "ticket_spike",
  title = "Ticket: Start or Resume Spike",
  description = "The same for a spike: a spike/<nr>-… branch and worktree.",
  args = { nr = "any?", agent = "string?", dir = "string?", dry = "boolean?" },
  run = function(ctx, args) return start(ctx, args, true) end,
}

rex.action{
  name = "ticket_list",
  title = "Ticket: List Worktrees",
  description = "Show this repository's ticket worktrees with their pull request state.",
  args = { dir = "string?", dry = "boolean?" },
  run = function(ctx, args)
    local dir = target_dir(ctx, args)
    local spec = window("tickets " .. repo_name(dir), dir, { TICKET, "ls" }, true)
    if args.dry then return spec end
    return rex.session.new_window(spec)
  end,
}

rex.action{
  name = "ticket_remove",
  title = "Ticket: Remove Worktree",
  description = "Remove a ticket's worktree and local branch once its pull request is merged.",
  args = { nr = "any?", spike = "boolean?", force = "boolean?", dir = "string?", dry = "boolean?" },
  run = function(ctx, args)
    local dir = target_dir(ctx, args)
    local repo = repo_name(dir)
    local nr, instead = number(args, "Remove ticket worktree in " .. repo .. ": issue number")
    if instead == "stop" then return end
    -- Once the worktree is gone, the agent window on it is of no use: close it,
    -- leave the result on screen for a moment, then go. A refusal stays open.
    local argv = {
      "sh", "-c",
      'ticket rm "$@" || exit 1; [ -z "$0" ] || rex window close "$0" 2>/dev/null; sleep 3',
      ticket_label(nr, repo) or "",
      nr or "--ask",
    }
    if args.spike then argv[#argv + 1] = "--spike" end
    if args.force then argv[#argv + 1] = "--force" end
    local spec = window("rm " .. (nr and "#" .. nr .. " " or "") .. repo, dir, argv, false)
    if args.dry then return spec end
    return rex.session.new_window(spec)
  end,
}
