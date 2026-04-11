#!/usr/bin/env lua

local tree = {}

local f, e = io.open("/proc/net/nf_conntrack")
if not f then print(e) os.exit(1) end

for line in f:lines() do
	local _, _, proto, _, _, state, src, dst, sport, dport =
		line:match("^(%S+)%s+(%S+)%s+(%S+)%s+(%d+)%s+(%d+)")

	state = {}

	for token in line:gmatch("%S+") do
		if token:match("^%[?[A-Z_]+%]?$") then
			table.insert(state, token)
		end
	end

	state = table.concat(state, " ")

	for token in line:gmatch("%S+") do
		if not src then
			src = token:match("^src=(%S+)")
		elseif not dst then
			dst = token:match("^dst=(%S+)")
		elseif not sport then
			sport = token:match("^sport=(%d+)")
		elseif not dport then
			dport = token:match("^dport=(%d+)")
		end
	end

	if src and dst and sport and dport then
		tree[src] = tree[src] or {}
		tree[src][dst] = tree[src][dst] or {}
		tree[src][dst][dport] = tree[src][dst][dport] or {}

		tree[src][dst][dport][sport] = {
			proto = proto,
			state = state,
		}
	end
end

f:close()

local function sorted_keys(t)
	local keys = {}
	for k in pairs(t) do keys[#keys + 1] = k end
	table.sort(keys)
	return keys
end

local function count_keys(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

local function print_details(sport, flow)
	return string.format("%s %s %s",
		sport,
		flow.proto or "?",
		flow.state or "?"
	)
end

local depth, reset = 0, false
local function pad() reset = true return string.rep("\t", depth) end
local function push() depth = depth + 1 end
local function pop() depth = depth - 1 if reset then reset = false io.write('\n') end end

local function print_ports(tree, src, dst)

	local function print_sports(data, dport)

		local count = count_keys(data)
		if count ~= 1 then
			io.write(" <- [", count, "]\n")

			push()

			for _, sport in ipairs(sorted_keys(data)) do
				io.write(pad(), print_details((sport == dport and "*" or sport), data[sport]), "\n")
			end

			pop()
		else
			local sport
			for s in pairs(data) do sport = s break end
			io.write(" <- ", print_details((sport == dport and "*" or sport), data[sport]), "\n")
		end
	end

	local count = count_keys(tree[src][dst])
	if count == 1 then
		local dport
		for d in pairs(tree[src][dst]) do dport = d break end
		io.write(" ", dport)
		print_sports(tree[src][dst][dport], dport)
	else
		io.write(" [", count, "]\n")
		push()

		for _, dport in ipairs(sorted_keys(tree[src][dst])) do
			io.write(pad(), dport)
			print_sports(tree[src][dst][dport], dport)
		end

		pop()
	end
end

for _, src in ipairs(sorted_keys(tree)) do
	local count = count_keys(tree[src])
	if count == 1 then
		local dst for d in pairs(tree[src]) do dst = d break end
		io.write(src, " -> ", (src == dst and "*" or dst))
		print_ports(tree, src, dst)
	else
		io.write(src, " -> [" .. count .. "]\n")

		push()

		for _, dst in ipairs(sorted_keys(tree[src])) do
			io.write(pad(), (src == dst and "*" or dst))
			print_ports(tree, src, dst)
		end

		pop()
	end
end
