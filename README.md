# Conntree

Conntree is a script for Linux systems that opens `/proc/net/nf_conntrack`
and organizes the connections into a tree format that's easier to read.
It is useful for quickly getting the state of connections on Linux workstations
and/or routers.

## Requirements

Lua 5.1 or later is required to run `conntree.lua`.
Run `lua -v` to check the installed version.

Linux must expose `/proc/net/nf_conntrack`
(not to be confused with `/proc/net/ip_conntrack`).
Most modern Linux distributions have `CONFIG_NF_CONNTRACK`
built into the kernel, but it might be an unloaded module or completely removed
on embedded/lightweight distributions.

Depending on your user permissions and distribution
the script may need to run as root (or sudo) to read `/proc/net/nf_conntrack`.

## Usage

Simply run `lua conntree.lua`
(or `./conntree.lua` if the script is set as an executable file).
If successful, the script prints all current connections in a tree format.
If no tree appears, there are no active connections.
To monitor the connections at a regular interval,
run `watch -n1 lua conntree.lua` and press `Ctrl + C` to stop.

## Understanding the output

In its simplest form, a connection is written like this:

```
src -> dst dport <- sport protocol state...
```

Note how the arrows (`->` and `<-`)
always point to the destination address and port
showing the original direction of the connection.

When the address and/or port number is the same for both source and destination
an `*` will appear to indicate that and reduce clutter:

```
127.0.0.1 -> * 80 <- 52642 tcp ESTABLISHED [ASSURED]
```

> Summary: `127.0.0.1:52642` connected to `127.0.0.1:80` over `tcp`;
> the state of this connection is `ESTABLISHED` and `[ASSURED]`

When conditions allow, all details of a connection session
will be written in a single line:

```
192.168.1.2 -> 192.168.1.1 53 <- 36253 udp
```

> Summary: `192.168.1.2:36253` connected to `192.168.1.1:53` over `udp`

Clients will often connect to the same address and/or port multiple times.
When this occurs, as much shared information as possible stays on the same line,
and the differences between connections are expanded in a branch below.
The number of expanded connections appears in square brackets (`[` and `]`)
where a single entry would normally appear:

```
192.168.1.2 -> 192.168.1.1 53 <- [5]
	34801 udp
	35333 udp
	47824 udp
	50579 udp
	58957 udp

```

> Summary: `192.168.1.2:34801`, `192.168.1.2:35333`, `192.168.1.2:47824`, `192.168.1.2:50579` and `192.168.1.2:58957`
> all connected to `192.168.1.1:53` over `udp`

The tree expands as necessary.
If the system is acting like a router or gateway for other devices,
the list will provide a summary of all connections passing through it
that will look somewhat like this:

```
192.168.1.1 -> [2]
	8.8.8.8 53 <- 34801 udp [ASSURED]
	8.8.4.4 53 <- 26542 udp

192.168.1.2 -> [2]
	192.168.1.1 [2]
		53 <- [5]
			34801 udp
			35333 udp
			47824 udp
			50579 udp
			58957 udp

		80 <- [4]
			49026 tcp TIME_WAIT [ASSURED]
			49040 tcp TIME_WAIT [ASSURED]
			49046 tcp ESTABLISHED [ASSURED]
			49048 tcp ESTABLISHED [ASSURED]

	192.168.1.3 443 <- [2]
		40760 tcp ESTABLISHED [ASSURED]
		41402 tcp TIME_WAIT [ASSURED]

192.168.1.3 -> 192.168.1.1 53 <- [2]
	28101 udp
	29484 udp

```

> Note: If this output was run on a router/gateway at `192.168.1.1`
> any connection between `192.168.1.2` and `192.168.1.3` will not appear here
> because the two machines are on the same LAN subnet
> and can connect directly to each other without any routing
