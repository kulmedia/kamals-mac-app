# Optional AI connection — v0.5 test preview

Code by Kulmedia · Intel Macs · macOS 14+ · experimental, read-only MCP

Kamal’s Mac App contains no AI model. A separate compatible AI client can request the measurements you explicitly choose. The app supplies observations; the AI supplies explanations. This preview does not diagnose hardware faults or perform fixes.

## Install and connect

1. Quit the previous app. Download and install the **v0.5 Intel test installer** from [the project page](https://kulmedia.com/kamals-mac-app/). It is unsigned and not notarised. Installation may request administrator authentication; the MCP connection itself does not request elevated privileges.
2. Open Applications → KamalsMacApp and choose **AI connection** in the sidebar.
3. Select categories individually or choose **Select all** / **Deselect all**, then enable **Allow AI access this session**. Category/name choices persist locally; Allow AI access always starts off on launch. Select all keeps process names hidden; names require their own switch. To identify antivirus or Contacts activity by name, enable both **Top process activity** and **Also share process names**.
4. Choose **Copy MCP configuration**. Add the configuration to an AI client that supports local **stdio MCP servers**, following that client’s own instructions. Restart its MCP connection if needed. No Node, Python or model download is required by our companion. Your chosen AI software has its own requirements.
5. Keep the app open and unpaused. While sharing is enabled, its existing five-second sampler also runs when you switch to another app. The companion never polls sensors itself.
6. Ask the AI to call `sharing_status`, then `read_snapshot`. Use the [test prompts](MCP_TEST_PROMPTS.md) below to check usefulness and privacy before relying on its advice.

Typical configuration after installation (the app copies its actual executable path):

```json
{
  "mcpServers": {
    "kamals-mac-app": {
      "command": "/Applications/KamalsMacApp.app/Contents/MacOS/KamalsMacApp",
      "args": ["--mcp"]
    }
  }
}
```

Client configuration formats differ. A model runner alone is not necessarily an MCP client. Use a compatible host connected to your preferred model. No particular client/model combination has yet been approved through the user trial.

## Your sharing choices

| Category | Shared when selected |
|---|---|
| CPU & throttling | CPU load, macOS CPU speed-limit percentage and thermal state. |
| Temperatures & fans | Dashboard probe values/units and availability, including both fan channels where readable. No automatic sensor discovery. |
| Memory & swap | Aggregate memory breakdown, compressed memory and swap. |
| Battery & charger | Charge, health, cycles, reported adapter watts and battery watts where available. Adapter watts are a macOS report, not an independently verified negotiation or wall-power measurement. |
| Storage totals | Capacity and free bytes for the monitored home volume. No file/folder lists, drive names or disk scans. |
| Network traffic totals | Current observed aggregate and Wi-Fi upload/download bytes per second. No SSID, address, channel, interface name or internet speed test. |
| Top process activity | Up to 20 accessible processes sorted by CPU, CPU percentage and resident bytes. No process IDs or paths. Names require a separate opt-in; anonymous row labels may change between samples. Process CPU 100% means one logical core. |
| Hardware | Best-effort GPU utilisation and aggregate disk read/write activity; unsupported values remain unavailable. |
| Recent session graphs | Last 120 points per permitted CPU, temperature and memory graph. Each underlying category must also be selected. The separate local history database is not exposed through MCP. |

All responses label real readings, timestamps, age, paused state and unavailable values. `null` means unavailable. Process sampling occurs every third five-second sample, so its own timestamp may be older. A missing permission and an unavailable sensor are different; the AI should explain which applies.

## How the lightweight connection works

The app creates a bounded, redacted JSON snapshot only while sharing is enabled, categories are selected and sampling is unpaused. The companion is the same compiled native executable launched with `--mcp`; it performs no sensor reads, network requests or background scans. There is no web server, listening network port, model runtime, login item or daemon.

The local hand-off is `~/Library/Application Support/com.kulmedia.kamalsmacapp/AI/snapshot.json`. The app uses a private directory (0700), file (0600) and atomic replacement; the companion refuses symlinks, wrong ownership/permissions, oversized files and snapshots published more than 20 seconds ago. File size is capped at 256 KiB and incoming protocol messages at 64 KiB. Each companion limits snapshot/status reads to eight requests per second. Regular updates replace this single hand-off file. Separate optional numeric local history is bounded to 30 days and is not exposed through MCP. Overall CPU, memory and energy still need real-world profiling; “lightweight” is a design goal, not a measured guarantee.

Only two tools are offered:

- `sharing_status`: sharing availability, selected categories, sample time and paused state; no measurements.
- `read_snapshot`: the current user-approved snapshot, with no arguments.

The companion supports newline-delimited JSON-RPC over stdio, initialization/version negotiation, ping and tool listing/calls. It does not offer arbitrary file access, commands, program installation, stress tests, cleanup, process termination or settings changes. Tool annotations describe read-only behaviour, and the implementation enforces the limited operations independently of the model. Process names are marked as untrusted data.

## Revoke, pause and privacy

- Turn sharing off, deselect all data, pause sampling or quit normally: the app removes its hand-off file. Category changes replace it without the removed data. Sharing returns to off on the next app launch.
- If the app crashes or freezes, the last snapshot is rejected after its 20-second publication lease. There can be a brief interval before that expiry. A request already in flight and data already received by a client cannot be recalled.
- The AI client may retain previous readings in chat, logs or memory. Test revocation in a new conversation and require a fresh tool call. Removing a category does not erase old conversations.
- A local AI model can analyse data on the Mac. A cloud-backed client may transmit shared data to its provider. MCP is a connection protocol, not a promise of local inference. Review your client’s settings and retention policy.
- These are user-owned local files, not a protection boundary against other software running as your account or an administrator. Other independently granted AI tools are outside this bridge’s permissions.
- The normal developer `--probe` mode is separate and includes identifiers; MCP does not invoke it. Do not use probe output as a public example.

## Trial checklist

Use a fresh conversation for each privacy check. Verify the displayed app version is 0.5. Confirm both tools are listed; check the allowlist, name opt-in, missing sensors, pause, revocation, quit/restart and stale-data behaviour. Confirm the AI never claims to have repaired anything. Compare returned values with the dashboard and allow for sample timing.

Automated tests exercise projection/privacy, file protection and expiry, lifecycle/JSON-RPC, rejected commands/paths and real stdio transport. They do not establish compatibility with every AI client, prove AI advice accurate or replace an end-to-end user trial. No automatic stress workload or internet speed test is run.

If connection fails, verify the executable path, local-stdio support, current app launch, selected data and pause state. Reset the client’s connection after configuration changes. Keep unavailable sensors labelled unavailable; do not grant extra system permissions to force a reading.

Protocol references: [MCP transports](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports), [lifecycle](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle), [tools](https://modelcontextprotocol.io/specification/2025-11-25/server/tools).
