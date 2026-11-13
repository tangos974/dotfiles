// Auto-open the VNC window when the stealth MCP hands the live browser to a
// human (stealth_request_control), and close it on stealth_release_control.
//
// OpenCode v2 plugin API (@opencode/plugin): default-export Plugin.define({ id,
// setup }), hooks register on ctx.tool.hook("execute.after"). MCP tools keep the
// v1 naming <server>_<tool>, so the names below are unchanged.
//
// The hook only ever runs the fixed script below — nothing from the MCP tool
// output is interpolated into a shell command, so untrusted remote/web content
// in the tool result cannot inject anything.

import { Plugin } from "@opencode/plugin"
import { execFile } from "node:child_process"

const SCRIPT = "/home/tang/dotfiles/bin/stealth-vnc.sh"
const SERVICE = "stealth-takeover"

const log = (level, message) => (level === "error" ? console.error : console.log)(`[${SERVICE}] ${message}`)

// Run the fixed script with one fixed argument; resolve to the exit code.
const run = (arg) =>
	new Promise((resolve) => {
		execFile(SCRIPT, [arg], { timeout: 30_000 }, (err) => {
			if (!err) return resolve(0)
			resolve(typeof err.code === "number" ? err.code : 1)
		})
	})

// Tool results are { output?, title?, metadata? }; dig out a log snippet from
// whatever shape is there (MCP output may be text or structured content).
const dig = (v) => {
	if (v == null) return ""
	if (typeof v === "string") return v
	if (typeof v === "object") {
		if (typeof v.text === "string") return v.text + " " + dig(v.content)
		if (Array.isArray(v)) return v.map(dig).join(" ")
		return dig(Object.values(v))
	}
	return String(v)
}

const snippet = (event) =>
	dig(event.status === "completed" ? [event.result?.output, event.result?.metadata] : [event.error?.message])
		.replace(/\s+/g, " ")
		.trim()
		.slice(0, 200)

export default Plugin.define({
	id: "stealth.takeover",
	async setup(ctx) {
		log("info", "plugin loaded")

		await ctx.tool.hook("execute.after", async (event) => {
			const name = event.tool ?? ""
			if (!name.startsWith("stealth_")) return

			const failed = event.status === "error"
			log("info", `hook fired tool=${name} status=${event.status} ${snippet(event)}`)

			if (name === "stealth_request_control") {
				if (failed) {
					log("info", "request_control failed; not opening window")
					return
				}
				const code = await run("open")
				log(code === 0 ? "info" : "error", code === 0 ? "vnc window opened" : `vnc open failed (exit ${code})`)
			}

			if (name === "stealth_release_control") {
				const code = await run("close")
				log(code === 0 ? "info" : "error", code === 0 ? "vnc window closed" : `vnc close failed (exit ${code})`)
			}
		})
	},
})
