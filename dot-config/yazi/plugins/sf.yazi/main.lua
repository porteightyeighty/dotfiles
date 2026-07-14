-- sf.yazi: deploy/retrieve Salesforce metadata via the sf CLI.
-- Actions: deploy | retrieve | deploy-tracked | retrieve-tracked | org
-- Selection model: yazi's native marks (space/visual mode); falls back to hovered file.

local get_ctx = ya.sync(function()
	local tab = cx.active
	local paths = {}
	for _, url in pairs(tab.selected) do
		paths[#paths + 1] = tostring(url)
	end
	if #paths == 0 and tab.current.hovered then
		paths[1] = tostring(tab.current.hovered.url)
	end
	return { paths = paths, cwd = tostring(tab.current.cwd) }
end)

local function notify(content, level)
	ya.notify { title = "Salesforce", content = content, level = level or "info", timeout = 5 }
end

local function hide()
	return (ui.hide or ya.hide)()
end

local function target_org(cwd)
	local out = Command("sf")
		:arg({ "config", "get", "target-org", "--json" })
		:cwd(cwd)
		:stdout(Command.PIPED)
		:stderr(Command.NULL)
		:output()
	-- ponytail: pattern match over --json instead of a JSON parser; field is flat and stable
	local v = out and out.stdout:match('"value":%s*"([^"]*)"')
	return v and v ~= "" and v or nil
end

-- Run sf in the foreground (TUI hidden) so its own progress/error output is visible.
local function run(title, args, cwd)
	local permit = hide()
	local status = Command("sf")
		:arg(args)
		:cwd(cwd)
		:stdin(Command.INHERIT)
		:stdout(Command.INHERIT)
		:stderr(Command.INHERIT)
		:status()
	Command("sh")
		:arg({ "-c", 'printf "\\n-- press enter to return to yazi --"; read -r _' })
		:stdin(Command.INHERIT)
		:stdout(Command.INHERIT)
		:stderr(Command.INHERIT)
		:status()
	permit:drop()
	if not status then
		notify(title .. ": failed to run sf CLI", "error")
	elseif status.success then
		notify(title .. " succeeded")
	else
		notify(title .. " failed (exit " .. tostring(status.code) .. ")", "error")
	end
end

local function pick_org(cwd)
	local permit = hide()
	local out = Command("sh")
		:arg({
			"-c",
			"printf 'Fetching org list...\\n' >&2; "
				.. "sf org list --json 2>/dev/null"
				.. " | jq -r '[.result[][]? | .alias // .username] | unique | .[]'"
				.. " | fzf --prompt='target-org> '",
		})
		:cwd(cwd)
		:stdin(Command.INHERIT)
		:stdout(Command.PIPED)
		:stderr(Command.INHERIT)
		:output()
	permit:drop()
	local org = out and out.stdout:gsub("%s+$", "") or ""
	if org == "" then
		return notify("Org switch cancelled", "warn")
	end
	local status = Command("sf")
		:arg({ "config", "set", "target-org=" .. org })
		:cwd(cwd)
		:stdout(Command.NULL)
		:stderr(Command.NULL)
		:status()
	if status and status.success then
		notify("target-org set to " .. org)
	else
		notify("Failed to set target-org (not inside an sf project?)", "error")
	end
end

return {
	entry = function(_, job)
		local action = job.args[1]
		local ctx = get_ctx()

		if action == "org" then
			return pick_org(ctx.cwd)
		end

		local verb = (action == "deploy" or action == "deploy-tracked") and "deploy" or "retrieve"
		local tracked = action == "deploy-tracked" or action == "retrieve-tracked"
		local args = { "project", verb, "start" }

		local body
		if tracked then
			body = "All tracked " .. (verb == "deploy" and "local" or "remote") .. " changes"
		else
			if #ctx.paths == 0 then
				return notify("Nothing selected or hovered", "warn")
			end
			local lines = {}
			for i, p in ipairs(ctx.paths) do
				if i > 8 then
					lines[#lines + 1] = ("... and %d more"):format(#ctx.paths - 8)
					break
				end
				local rel = p
				if p:sub(1, #ctx.cwd + 1) == ctx.cwd .. "/" then
					rel = p:sub(#ctx.cwd + 2)
				end
				lines[#lines + 1] = rel
			end
			body = table.concat(lines, "\n")
			for _, p in ipairs(ctx.paths) do
				args[#args + 1] = "-d"
				args[#args + 1] = p
			end
		end

		local org = target_org(ctx.cwd) or "(none set)"
		local title = (verb == "deploy" and "Deploy to " or "Retrieve from ") .. org
		local ok = ya.confirm {
			pos = { "center", w = 65, h = 12 },
			title = title,
			body = body,
		}
		if ok then
			run(title, args, ctx.cwd)
		end
	end,
}
