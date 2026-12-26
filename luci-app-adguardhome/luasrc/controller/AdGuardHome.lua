module("luci.controller.AdGuardHome", package.seeall)

local fs = require "nixio.fs"
local http = require "luci.http"
local uci = require "luci.model.uci".cursor()

-- 使用 pgrep 直接检测进程，比 procd status 更可靠 / Use pgrep directly for process detection, more reliable than procd status
-- procd 状态可能与实际进程不一致（进程崩溃后 procd 未及时更新），导致误报 / procd state can be inconsistent with actual process (e.g., after crash)
local function get_binname(binpath)
	return binpath:match("([^/]+)$")
end

-- 收集故障诊断信息 / Collect failure diagnostics
local function collect_diag(binpath, configpath)
	local lines = {}
	-- 二进制文件信息 / Binary file info
	if binpath then
		local stat = fs.stat(binpath)
		if stat then
			table.insert(lines, "binary: " .. binpath .. " (size=" .. stat.size .. ", type=" .. stat.type .. ")")
		else
			table.insert(lines, "binary MISSING: " .. binpath)
		end
	end
	-- 配置文件信息 / Config file info
	if configpath and configpath ~= "" then
		if fs.access(configpath) then
			table.insert(lines, "config: " .. configpath .. " exists")
		else
			table.insert(lines, "config MISSING: " .. configpath)
		end
	end
	-- 最近 3 行日志 / Last 3 log lines
	local logfile = uci:get("adguardhome", "config", "logfile") or "/tmp/AdGuardHome.log"
	if fs.access(logfile) then
		local f = io.open(logfile, "r")
		if f then
			local all = {}
			for line in f:lines() do table.insert(all, line) end
			f:close()
			local start = math.max(1, #all - 2)
			for i = start, #all do
				table.insert(lines, "log[" .. i .. "]: " .. all[i]:sub(1, 120))
			end
		end
	end
	-- 端口占用情况 / Port conflict check
	local httpport = uci:get("adguardhome", "config", "httpport") or "3000"
	-- [意图] OpenWrt 默认不带 ss；用 netstat 回退，避免故障诊断总是空。
	local port_check = luci.sys.exec(
		"(command -v ss >/dev/null 2>&1 && ss -tlnp || netstat -lnpt) 2>/dev/null | " ..
		"grep -E ':" .. httpport .. " ' | head -3")
	if port_check and port_check ~= "" then
		table.insert(lines, "port " .. httpport .. " in use: " .. port_check:gsub("\n", "; "):sub(1, 120))
	end
	return table.concat(lines, "\n")
end

local function service_running()
	local binpath = uci:get("adguardhome", "config", "binpath") or "/usr/bin/AdGuardHome"

	if not fs.access(binpath) then
		return false
	end

	-- 优先用 pgrep 检测进程是否存在 / Prefer pgrep to check if process exists
	local binname = get_binname(binpath)
	if binname and binname ~= "" then
		local pids = luci.sys.exec("pgrep '" .. binname .. "' 2>/dev/null")
		if pids and pids ~= "" then
			return true
		end
	end

	-- 回退到 init.d status（procd 方式）/ Fallback to init.d status (procd method)
	return luci.sys.call("/etc/init.d/adguardhome status >/dev/null 2>&1") == 0
end

function index()
	local function with_acl(node)
		node.acl_depends = { "luci-app-adguardhome" }
		return node
	end
	local node

	-- luci 23.05+ 已通过 menu.d JSON 注册菜单，无需重复注册
	if not nixio.fs.access("/usr/share/luci/menu.d/luci-app-adguardhome.json") then
		node = with_acl(entry({"admin", "services", "AdGuardHome"},
			alias("admin", "services", "AdGuardHome", "overview"),
			_("AdGuard Home"), 10))
		node.dependent = true

		node = with_acl(entry({"admin", "services", "AdGuardHome", "overview"},
			cbi("AdGuardHome/overview"), _("概览"), 1))
		node.leaf = true
		node = with_acl(entry({"admin", "services", "AdGuardHome", "base"},
			cbi("AdGuardHome/base"), _("基础设置"), 2))
		node.leaf = true
		node = with_acl(entry({"admin", "services", "AdGuardHome", "tools"},
			cbi("AdGuardHome/tools"), _("运维"), 3))
		node.leaf = true
		node = with_acl(entry({"admin", "services", "AdGuardHome", "log"},
			form("AdGuardHome/log"), _("日志"), 4))
		node.leaf = true
		node = with_acl(entry({"admin", "services", "AdGuardHome", "manual"},
			cbi("AdGuardHome/manual"), _("手动配置"), 5))
		node.leaf = true
	end

	-- API 路由在新旧版本均需注册
	with_acl(entry({"admin", "services", "AdGuardHome", "status"},
		call("act_status"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "toggle"},
		call("toggle_service"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "check"},
		call("check_update"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "doupdate"},
		call("do_update"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "getlog"},
		call("get_log"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "dodellog"},
		call("do_dellog"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "reloadconfig"},
		call("reload_config"), nil))
	with_acl(entry({"admin", "services", "AdGuardHome", "gettemplateconfig"},
		call("get_template_config"), nil))
end

local function gen_template_config()
	local dns_servers = ""
	local resolv_auto = "/tmp/resolv.conf.d/resolv.conf.auto"
	if fs.access(resolv_auto) then
		for line in io.lines(resolv_auto) do
			local ns = line:match("^[^#]*nameserver%s+([^%s]+)")
			if ns then
				dns_servers = dns_servers .. "  - " .. ns .. "\n"
			end
		end
	end

	local tmpl = "/usr/share/AdGuardHome/AdGuardHome_template.yaml"
	local f = io.open(tmpl, "r")
	if not f then return "" end

	local lines = {}
	for line in f:lines() do
		if line == "#bootstrap_dns" then
			table.insert(lines, dns_servers)
		elseif line == "#upstream_dns" then
			table.insert(lines, dns_servers)
		else
			table.insert(lines, line)
		end
	end
	f:close()
	return table.concat(lines, "\n")
end

function get_template_config()
	http.prepare_content("text/plain; charset=utf-8")
	http.write(gen_template_config())
end

function reload_config()
	fs.remove("/tmp/AdGuardHometmpconfig.yaml")
	http.prepare_content("application/json")
	http.write('{}')
end

function act_status()
	local result = {}
	result.running = service_running()

	-- [意图] redirect 状态以「UCI 配置的模式 + 服务实际在跑」为准。
	-- 旧实现读 /var/run/AdGredir 标志文件，但全仓没有任何代码写入它 → 恒为 false → 前端永远显示"未重定向"
	local mode = uci:get("adguardhome", "config", "redirect") or "none"
	result.redirect = result.running and (mode ~= "none")
	result.redirect_mode = mode

	http.prepare_content("application/json")
	http.write_json(result)
end

function toggle_service()
	local enabled = http.formvalue("enabled") == "1" and "1" or "0"
	-- [意图] 以服务实际运行状态为基准：UCI enabled 字段可能从未写入（首次使用），旧逻辑当 "0" 处理
	-- 会让"服务在跑 + 用户点关闭"被误判为状态未改变，开关静默失效
	local old_enabled = service_running() and "1" or "0"
	local result = {
		enabled = (enabled == "1")
	}

	-- 如果状态未改变，直接返回当前状态 / If state unchanged, return current status directly
	if enabled == old_enabled then
		result.running = service_running()
		result.pending = false
		result.success = true
		http.prepare_content("application/json")
		http.write_json(result)
		return
	end

	-- Preflight: when enabling, make sure the binary is actually present.
	-- Without this, init.d reload silently fails and the UI only sees an
	-- opaque "Operation failed" toast (issue #254).
	if enabled == "1" then
		local binpath = uci:get("adguardhome", "config", "binpath") or "/usr/bin/AdGuardHome"
		if not fs.access(binpath) then
			result.success = false
			result.enabled = (old_enabled == "1")
			result.running = false
			result.message = "找不到 AdGuardHome 二进制文件（" .. binpath ..
				"），请先在「运维」页面下载。"
			http.prepare_content("application/json")
			http.write_json(result)
			return
		end
	end

	-- 写入 UCI 配置 / Write UCI config
	local commit_ok = uci:set("adguardhome", "config", "enabled", enabled)
	if not uci:commit("adguardhome") then
		result.success = false
		result.enabled = (old_enabled == "1")
		result.running = service_running()
		result.message = "UCI 配置写入失败，请稍后重试 / UCI commit failed, please retry"
		http.prepare_content("application/json")
		http.write_json(result)
		return
	end

	local rc
	if enabled == "1" then
		-- 使用 restart 而非 reload/force_reload：restart 执行 stop+start，
		-- 可以正确清理 procd "active with no instances" 僵死状态。
		-- Use restart instead of reload/force_reload: restart does stop+start,
		-- properly clearing procd "active with no instances" stale state.
		-- 后台启动，避免阻塞 CGI 响应 / Background start to avoid blocking CGI response
		luci.sys.call("/etc/init.d/adguardhome restart >/dev/null 2>&1 &")
		-- 短暂等待后快速检测 / Brief wait then quick check
		luci.sys.call("sleep 1")
		result.running = service_running()
		if not result.running then
			-- 再等 2 秒 / Wait 2 more seconds
			luci.sys.call("sleep 2")
			result.running = service_running()
		end
		-- 如果服务尚未运行，标记为 pending（乐观等待），前端会继续轮询
		-- If service not yet running, mark as pending (optimistic wait), frontend will keep polling
		result.pending = not result.running
		-- 启动命令已发出，视为"乐观成功"；若服务最终未启动，前端轮询超时后会 revert
		-- Start command dispatched, treat as "optimistic success"; if service never starts, frontend poll timeout will revert
		result.success = true
		-- 如果快速检测未运行，附带诊断信息帮助 debug / Attach diagnostics if quick check shows not running
		if not result.running then
			local binpath = uci:get("adguardhome", "config", "binpath") or "/usr/bin/AdGuardHome"
			local configpath = uci:get("adguardhome", "config", "config_file") or "/etc/adguardhome/adguardhome.yaml"
			result.diag = collect_diag(binpath, configpath)
		end
	else
		-- 停止服务：只用 init.d stop（procd 管理），绝不直接 pkill！
		-- 原因：pkill 绕过 procd → procd 认为进程崩溃 → 自动 respawn → 进程复活 → 误报"停止失败"
		-- Stop: ONLY use init.d stop (procd-managed), NEVER pkill directly!
		-- Reason: pkill bypasses procd → procd thinks process crashed → auto-respawns → process revives → false "stop failed"
		rc = luci.sys.call("/etc/init.d/adguardhome stop >/dev/null 2>&1")

		-- 等待进程优雅退出，最多等 5 秒 / Wait for graceful shutdown, up to 5 seconds
		result.running = service_running()
		local stop_attempts = 0
		while result.running and stop_attempts < 5 do
			luci.sys.call("sleep 1")
			result.running = service_running()
			stop_attempts = stop_attempts + 1
		end

		-- 5 秒后仍运行 → 再试一次 init.d stop（procd 可能有延迟）/ Still running after 5s → retry init.d stop once more
		if result.running then
			luci.sys.call("/etc/init.d/adguardhome stop >/dev/null 2>&1")
			for _ = 1, 3 do
				luci.sys.call("sleep 1")
				result.running = service_running()
				if not result.running then break end
			end
		end

		result.pending = false
		result.success = not result.running

		-- 停止失败时附带诊断 / Attach diagnostics on stop failure
		if not result.success then
			local binpath = uci:get("adguardhome", "config", "binpath") or "/usr/bin/AdGuardHome"
			local configpath = uci:get("adguardhome", "config", "config_file") or "/etc/adguardhome/adguardhome.yaml"
			result.diag = collect_diag(binpath, configpath)
			-- 额外：检查 procd 的 respawn 状态 / Extra: check procd respawn state
			local procd_info = luci.sys.exec("ubus call service list '{\"name\":\"adguardhome\"}' 2>/dev/null")
			if procd_info and procd_info ~= "" then
				result.diag = result.diag .. "\nprocd: " .. procd_info:gsub("\n", " "):sub(1, 200)
			end
		end
	end

	-- 操作失败时回滚 UCI 配置 / Revert UCI config on failure
	if not result.success then
		uci:set("adguardhome", "config", "enabled", old_enabled)
		uci:commit("adguardhome")
		result.enabled = (old_enabled == "1")
		local binpath = uci:get("adguardhome", "config", "binpath") or "/usr/bin/AdGuardHome"
		local configpath = uci:get("adguardhome", "config", "config_file") or "/etc/adguardhome/adguardhome.yaml"
		result.diag = collect_diag(binpath, configpath)
		result.message = (enabled == "1" and "AdGuardHome 启动失败，请检查日志 / AdGuardHome start failed, check logs")
			or "AdGuardHome 停止失败 / AdGuardHome stop failed"
	end

	http.prepare_content("application/json")
	http.write_json(result)
end

function do_update()
	fs.writefile("/var/run/lucilogpos", "0")
	http.prepare_content("application/json")
	http.write('{}')

	local arg = ""
	if luci.http.formvalue("force") == "1" then
		arg = "force"
	end

	local script = "/usr/share/AdGuardHome/update_core.sh"
	if fs.access("/var/run/update_core") then
		if arg == "force" then
			-- Security fix: script 路径是固定常量，arg 只能是 "force" 或 ""，无注入风险
			luci.sys.exec("pkill -f '" .. script .. "' 2>/dev/null; " .. script .. " " .. arg .. " >/tmp/AdGuardHome_update.log 2>&1 &")
		end
	else
		luci.sys.exec(script .. " " .. arg .. " >/tmp/AdGuardHome_update.log 2>&1 &")
	end
end

function get_log()
	local logfile = uci:get("adguardhome", "config", "logfile")

	if not logfile or logfile == "" then
		http.write("no log available\n")
		return
	end

	if logfile == "syslog" then
		if not fs.access("/var/run/AdGuardHomesyslog") then
			luci.sys.exec("(/usr/share/AdGuardHome/getsyslog.sh &); sleep 1;")
		end
		logfile = "/tmp/AdGuardHometmp.log"
		fs.writefile("/var/run/AdGuardHomesyslog", "1")
	elseif not fs.access(logfile) then
		http.write("")
		return
	end

	http.prepare_content("text/plain; charset=utf-8")

	local fdp = 0
	if fs.access("/var/run/lucilogreload") then
		fdp = 0
		fs.remove("/var/run/lucilogreload")
	else
		local pos = fs.readfile("/var/run/lucilogpos")
		fdp = tonumber(pos) or 0
	end

	local f = io.open(logfile, "r")
	if not f then
		http.write("")
		return
	end

	f:seek("set", fdp)
	local content = f:read(2048000) or ""
	fdp = f:seek()
	f:close()

	fs.writefile("/var/run/lucilogpos", tostring(fdp))
	http.write(content)
end

function do_dellog()
	local logfile = uci:get("adguardhome", "config", "logfile")
	if logfile and logfile ~= "" and logfile ~= "syslog" then
		fs.writefile(logfile, "")
	end
	http.prepare_content("application/json")
	http.write('{}')
end

function check_update()
	http.prepare_content("text/plain; charset=utf-8")

	local pos = fs.readfile("/var/run/lucilogpos")
	local fdp = tonumber(pos) or 0

	local f = io.open("/tmp/AdGuardHome_update.log", "r")
	if not f then
		http.write("")
		return
	end

	f:seek("set", fdp)
	local content = f:read(2048000) or ""
	fdp = f:seek()
	f:close()

	fs.writefile("/var/run/lucilogpos", tostring(fdp))

	if fs.access("/var/run/update_core") then
		http.write(content)
	else
		http.write(content .. "\0")
	end
end
