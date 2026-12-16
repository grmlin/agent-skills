-- Rex actions for the `ticket` script: a worktree per GitHub issue, opened in a
-- window of its own with a coding agent running in it.
--
-- Install: link this file beside ~/.config/rex/init.lua and add
--   pcall(require, "tickets")
-- to init.lua, then run `rex config reload`. The actions appear in the command
-- palette; bind keys with rex.bind("…", "ticket_start") if you like.
--
--   Ticket: Start…         number, agent and an optional prompt, from anywhere in
--                          the repository; several numbers make one ticket of
--                          several issues
--   Ticket: Start Spike…   the same on a spike/<nr>-… branch
--   Ticket: Worktree…      inside a ticket's worktree: what can be done with this
--                          one. Elsewhere: pick one of the repository's first.
--
-- Everything is asked and answered in the palette. The only windows opened are
-- the ones an agent runs in. The git work lives in scripts/ticket, which must be
-- on PATH as `ticket`, unless an action is given its path as ticket=… (the
-- rex-ticket skill passes the plugin's own copy).

local TICKET = "ticket"
-- The script this run of an action uses: TICKET, or the one given as ticket=….
local ticket_bin = TICKET
local function use_ticket(args) ticket_bin = args.ticket or TICKET end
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

local function target_dir(ctx, args)
  local dir = args.dir or focused_dir(ctx)
  if not dir then
    error("no directory: focus a terminal inside the repository, or pass dir=…", 0)
  end
  return dir
end

-- Run from the palette, an action's commands get the PATH the Rex app was
-- started with — on a Mac the system's bare one, with neither `ticket` nor `gh`
-- on it. So ask the person's shell for theirs, once per loaded configuration.
local shell_path
local function env()
  if shell_path == nil then
    local r = rex.exec({ os.getenv("SHELL") or "/bin/sh", "-lic", "env" }, { timeout = 20 })
    shell_path = r and ("\n" .. r.stdout):match("\nPATH=([^\n]+)") or false
  end
  return shell_path and { PATH = shell_path } or nil
end

local function git(dir, ...)
  local r = rex.exec({ "git", "-C", dir, ... }, { timeout = 10, env = env() })
  return r and r.ok and (r.stdout:gsub("%s+$", "")) or nil
end

-- The main checkout of the repository dir belongs to, and its name as the
-- script uses it for folders and we for labels. Everything runs from the main
-- checkout: a worktree cannot be removed from inside itself.
local function repo_of(dir)
  local common = git(dir, "rev-parse", "--path-format=absolute", "--git-common-dir")
  if not common then error(dir .. " is not inside a git repository", 0) end
  local root = common:gsub("/[^/]*$", "")
  return root, root:match("[^/]+$") or "repo"
end

-- The ticket a directory is the worktree of, by its branch: kind and number.
local function ticket_here(dir)
  local branch = git(dir, "rev-parse", "--abbrev-ref", "HEAD") or ""
  local kind, nr = branch:match("^(%a+)/(%d+)%-")
  if kind == "ticket" or kind == "spike" then return { kind = kind, nr = nr, branch = branch } end
end

-- Runs the script. Returns its result and, for people, its last "ticket: …" line.
local function ticket(dir, argv)
  local cmd = { ticket_bin }
  for _, a in ipairs(argv) do cmd[#cmd + 1] = a end
  local r, err = rex.exec(cmd, { cwd = dir, timeout = 120, env = env() })
  if not r then error("cannot run `" .. ticket_bin .. "`: " .. tostring(err) .. " — is it on your shell's PATH?", 0) end
  local said
  for line in r.stderr:gmatch("[^\n]+") do said = line:match("^ticket: (.+)") or said end
  return r, said or r.stderr:gsub("%s+$", "")
end

local function with_kind(argv, kind)
  if kind == "spike" then argv[#argv + 1] = "--spike" end
  return argv
end

-- Ask with rex.ui. Returns the answer, or nil and why not: "stop" when the
-- person closed the prompt, "no prompts" when Rex cannot show one — always the
-- case when an action is run through `rex do` rather than from the app.
local function prompt(ask, opts)
  local answer, why = ask(opts)
  if answer ~= nil then return answer end
  if why == "cancelled" then return nil, "stop" end
  if why == "unsupported" or why == "no_client" then return nil, "no prompts" end
  error("no answer to \"" .. opts.title .. "\": " .. tostring(why), 0)
end

-- Something the person should read: shown in the palette until dismissed.
-- Without prompts it becomes the action's error or result.
local function tell(text, failed)
  local _, why = prompt(rex.ui.pick, { title = text, items = { { id = "ok", title = "OK" } } })
  if why == "no prompts" then
    if failed then error(text, 0) end
    return text
  end
end

local function pick_agent(args, title)
  if args.agent then return args.agent end
  return prompt(rex.ui.pick, { title = title, items = AGENTS })
end

-- An optional prompt for the agent: after the number when the ticket skill
-- starts, the next message when the agent resumes. Blank means none.
local function with_prompt(argv, text)
  text = text and tostring(text):match("^%s*(.-)%s*$")
  if text and text ~= "" then
    argv[#argv + 1] = "--prompt"
    argv[#argv + 1] = text
  end
  return argv
end

local function ask_prompt(args, title)
  if args.prompt ~= nil then return args.prompt end
  return prompt(rex.ui.input, { title = title, placeholder = "optional — e.g. --go, or what to keep in mind" })
end

-- The label of a ticket's agent windows: start gives it, remove closes by it.
local function label_of(t, repo)
  return "#" .. t.nr .. " " .. repo
end

-- A window running `ticket …` in dir. interactive: the shell reads its startup
-- files, so the agents are on PATH the way they are at the prompt. The window
-- closes when the agent ends, but stays when the command fails within a minute:
-- an agent that does not start must not vanish with its message.
local function agent_window(label, dir, argv)
  local cmd = { ticket_bin }
  for _, a in ipairs(argv) do cmd[#cmd + 1] = a end
  return {
    window_label = label,
    layout = rex.layout.block{
      flavor = TERMINAL .. ".shell",
      options = { cwd = dir, command = cmd, interactive = true, exit = { quick_exit_threshold_ms = 60000 } },
    },
  }
end

-- The ticket's numbers for the script: all that were typed, else its first. A
-- ticket of several issues started again by its first number gets the others
-- from the script, which keeps them with the branch.
local function numbers(t)
  local argv = {}
  for _, n in ipairs(t.nrs or { t.nr }) do argv[#argv + 1] = n end
  return argv
end

-- Creates or reuses the worktree first, so a refusal (closed issue, wrong
-- number, a spike in the way) is told in the palette and opens no window. The
-- window starts in the worktree: Rex knows a terminal by the directory its shell
-- started in, and "Ticket: Worktree…" finds the ticket by that.
local function open_agent(args, dir, repo, t, agent)
  local text, why = ask_prompt(args, label_of(t, repo) .. " · " .. agent .. ": prompt")
  if why == "stop" then return end
  local check = numbers(t)
  check[#check + 1] = "--print"
  local r, said = ticket(dir, with_kind(check, t.kind))
  if not r.ok then return tell(said, true) end
  local path = r.stdout:gsub("%s+$", "")
  local argv = with_prompt(with_kind(numbers(t), t.kind), text)
  argv[#argv + 1] = agent
  local spec = agent_window(label_of(t, repo), path, argv)
  if args.dry then return spec end
  return rex.session.new_window(spec)
end

local function start(ctx, args, kind)
  local dir, repo = repo_of(target_dir(ctx, args))
  local what = kind == "spike" and "Spike" or "Ticket"

  local nr, why = args.nr, nil
  if nr == nil then
    nr, why = prompt(rex.ui.input, {
      title = what .. " in " .. repo .. (kind == "spike" and ": issue number" or ": issue number(s)"),
      placeholder = kind == "spike" and "42" or "42 — or 42 43 44 for one ticket of several issues",
    })
    if why == "stop" then return end
    if why == "no prompts" then
      -- Run through `rex do` without a number: ask in the new window instead.
      local argv = with_prompt(with_kind({ "--ask" }, kind), args.prompt)
      local spec = agent_window(what:lower() .. " " .. repo, dir, argv)
      if args.dry then return spec end
      return rex.session.new_window(spec)
    end
  end
  -- One number, or several for one ticket: "42 43", "#42, #43". The script
  -- checks the rest (open issues, a spike of one number).
  local nrs = {}
  for word in tostring(nr):gmatch("[^%s,]+") do
    local n = word:match("^#?(%d+)$")
    if not n then return tell(word .. " is not an issue number", true) end
    nrs[#nrs + 1] = n
  end
  if #nrs == 0 then return tell("that is not an issue number", true) end

  local agent
  agent, why = pick_agent(args, what .. " #" .. table.concat(nrs, " #") .. " in " .. repo .. ": which agent?")
  if why == "stop" then return end
  return open_agent(args, dir, repo, { kind = kind, nr = nrs[1], nrs = nrs }, agent or AGENTS[1])
end

-- The repository's ticket worktrees, as `ticket ls --tsv` reports them.
local function worktrees(dir)
  local r, said = ticket(dir, { "ls", "--tsv" })
  if not r.ok then error(said, 0) end
  local rows = {}
  for line in r.stdout:gmatch("[^\n]+") do
    local branch, state, pr, path = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    local kind, nr = (branch or ""):match("^(%a+)/(%d+)%-")
    if nr then
      rows[#rows + 1] = { kind = kind, nr = nr, branch = branch, state = state, pr = pr, path = path }
    end
  end
  return rows
end

-- Closes the agent windows of a removed ticket: those of this session whose
-- label is exactly the ticket's. Returns how many.
local function close_windows(label)
  local view = rex.session.view{}
  local closed = 0
  for _, w in ipairs(view and view.windows or {}) do
    if w.label == label and rex.session.close_window{ window_id = w.window_id } then
      closed = closed + 1
    end
  end
  return closed
end

local function remove(args, dir, repo, t)
  local r, said = ticket(dir, with_kind({ "rm", t.nr }, t.kind))
  if r.code == 2 then
    -- Not merged, no pull request, or uncommitted changes: the person may overrule.
    local force = args.force
    if not force then
      local choice, why = prompt(rex.ui.pick, {
        title = said,
        items = {
          { id = "keep", title = "Keep it" },
          { id = "force", title = "Remove anyway", subtitle = "Deletes the worktree and the local branch " .. (t.branch or "") },
        },
      })
      if why == "no prompts" then error(said, 0) end
      force = choice == "force"
    end
    if not force then return end
    r, said = ticket(dir, with_kind({ "rm", t.nr, "--force" }, t.kind))
  end
  if not r.ok then return tell(said, true) end
  -- A closing agent window says it; otherwise say it.
  if close_windows(label_of(t, repo)) == 0 then return tell(said) end
  return said
end

local function manage(ctx, args)
  local here = target_dir(ctx, args)
  local dir, repo = repo_of(here)
  local rows = worktrees(dir)

  -- Which ticket: the one given, the one this terminal is in, or a pick.
  local t
  if args.nr then
    t = { kind = args.spike and "spike" or "ticket", nr = tostring(args.nr):gsub("^#", "") }
  else
    t = ticket_here(here)
  end
  if not t then
    if #rows == 0 then return tell("no ticket worktrees in " .. repo) end
    local items = {}
    for i, row in ipairs(rows) do
      items[i] = { id = tostring(i), title = row.branch, subtitle = row.path, detail = row.state .. " · " .. row.pr }
    end
    local i, why = prompt(rex.ui.pick, { title = "Ticket worktrees in " .. repo, items = items })
    if why == "stop" then return end
    if why == "no prompts" then error("which ticket? pass nr=… (and spike=true for a spike)", 0) end
    t = rows[tonumber(i)]
  end
  for _, row in ipairs(rows) do
    if row.kind == t.kind and row.nr == t.nr then t = row end
  end

  local what = args["do"]
  if not what then
    local why
    what, why = prompt(rex.ui.pick, {
      title = label_of(t, repo) .. (t.state and (" — " .. t.state .. ", " .. t.pr) or ""),
      items = {
        { id = "agent", title = "Start an agent here…", subtitle = "A new window in this worktree" },
        { id = "remove", title = "Remove this worktree", subtitle = "Asks first unless its pull request is merged and nothing is uncommitted" },
      },
    })
    if why == "stop" then return end
    if why == "no prompts" then error("what to do? pass do=agent or do=remove", 0) end
  end

  if what == "remove" then return remove(args, dir, repo, t) end
  local agent, why = pick_agent(args, label_of(t, repo) .. ": which agent?")
  if why == "stop" then return end
  return open_agent(args, dir, repo, t, agent or AGENTS[1])
end

rex.action{
  name = "ticket_start",
  title = "Ticket: Start…",
  description = "Create or reuse the worktree of a GitHub issue and start an agent in it, in a new window.",
  args = { nr = "any?", agent = "string?", prompt = "string?", dir = "string?", ticket = "string?", dry = "boolean?" },
  run = function(ctx, args)
    use_ticket(args)
    return start(ctx, args, "ticket")
  end,
}

rex.action{
  name = "ticket_spike",
  title = "Ticket: Start Spike…",
  description = "The same for a spike: a spike/<nr>-… branch and worktree.",
  args = { nr = "any?", agent = "string?", prompt = "string?", dir = "string?", ticket = "string?", dry = "boolean?" },
  run = function(ctx, args)
    use_ticket(args)
    return start(ctx, args, "spike")
  end,
}

rex.action{
  name = "ticket_worktree",
  title = "Ticket: Worktree…",
  description = "In a ticket's worktree: start another agent or remove it. Elsewhere: pick one of the repository's ticket worktrees first.",
  args = { nr = "any?", spike = "boolean?", ["do"] = "string?", agent = "string?", prompt = "string?", force = "boolean?", dir = "string?", ticket = "string?", dry = "boolean?" },
  run = function(ctx, args)
    use_ticket(args)
    return manage(ctx, args)
  end,
}
