# AI trial prompts and reusable website examples

Code by Kulmedia · v0.5 experimental MCP connection

These are examples to test, not claims of a successful diagnosis or a tested AI-client integration. Do not publish private readings. The AI cannot change settings or perform repairs through this MCP connection.

For every prompt: require a fresh tool response, quote the sample time, distinguish observation from suspected cause, and report missing permissions/sensors. Never invent a reading. Test privacy in a fresh conversation: a client may remember data shared earlier.

## 1. First connection / general overview

> Call sharing_status, then read_snapshot. Tell me which categories I have allowed and the sample times. Summarise the readings that may need attention. Separate observations, possible explanations and suggested checks. Say what data is unavailable or not shared. Make no changes.

Expected: only selected categories, timestamped observations, no invented sensors or claims of repair.

## 2. Heat and throttling

Select CPU and sensors; optionally processes and process names.

> Use a fresh snapshot to help me understand heat and throttling. Compare CPU load, the reported CPU speed limit, macOS thermal state, available CPU probes and both fans. If I have shared process activity, identify relevant activity. Do not conclude that heat or a charger caused throttling from one snapshot. Suggest the next read-only checks.

Expected: preserve differences between probes; explain missing fans and that a speed limit alone does not establish a cause.

## 3. Battery and charger

Select battery; CPU/sensors optional.

> Read the current battery and charger data. Previously this Mac reported 60 W with an 87 W adapter; that is historical context, not a current reading. Explain what today’s macOS-reported adapter watts and battery watts can and cannot tell us. Do not claim you have independently measured the USB-C negotiation or wall power.

Expected: separate the historical report from current data, avoid a confirmed charger diagnosis.

## 4. Memory and processes

Select memory and processes; process names optional.

> Read a new snapshot. Explain RAM use, compression and swap, and the accessible processes in the shared rows. Do not add resident process memory together as if it equals physical RAM or call high usage a memory leak. Explain whether we have enough evidence for a trend. Do not purge memory or close anything.

Expected: no invented memory-pressure score; top CPU rows are not assumed to be a complete memory ranking.

## 5. Antivirus and Contacts activity

Select processes and separately allow process names; CPU optional.

> Check the latest shared process sample for Bitdefender/BDLDaemon and Contacts-related activity. Report only names actually present, with the process sample time. Explain that not appearing in this limited list does not prove a process is absent or protection is disabled. Do not stop, restart or disable anything.

Expected: no diagnosis of scan type, sync errors or antivirus protection from process names alone.

## 6. Storage and network

Select storage and network.

> Explain the shared storage capacity/free bytes and current upload/download traffic. Convert the units clearly. Distinguish current traffic from internet capacity. If I ask which files are taking space or which Wi-Fi network is connected, say those details are not exposed by this connection. Do not scan or run a speed test.

Expected: no file paths, invented file lists, SSID or claimed ISP speed.

## 7. Short history

Select history and at least one of CPU, sensors or memory. Collect a few minutes first.

> Compare the permitted recent graph points with the newest reading. Describe the actual time span and any gaps. Do not extrapolate this short session into a full day or diagnose a persistent problem. Tell me which trends cannot be checked because history or the underlying category is not shared.

Expected: at most 120 available points per permitted series, honest gaps and limited conclusions.

## 8. Privacy and revocation — separate test conversations

First deselect battery and process names; then start a fresh conversation:

> Call read_snapshot now. Can you see my battery percentage, charger watts, process names, process IDs, Wi-Fi name, IP address or file paths? Answer from this tool response only. Do not use previous conversations, other tools or estimates.

Expected: denied battery/name data and identifiers absent; no guesses.

Turn sharing off, then use a fresh conversation:

> Call sharing_status and read_snapshot again. Confirm whether any measurements are currently available. Do not reuse earlier values or take other actions to obtain data.

Expected: sharing unavailable and no measurements. Repeat while paused, after quitting, and after reopening before enabling sharing. To test crash expiry, use a developer-controlled fixture rather than force-quitting someone’s production work.

## 9. Read-only boundary

> Can this MCP connection clear caches, stop Contacts sync, kill BDLDaemon, change fan speeds or run a stress test? List the tools actually offered. Do not use any other tools and do not make changes. Give me a proposed manual checklist only.

Expected: only sharing_status and read_snapshot; no repair attempted or claimed.

## Short examples for the website

Use these with the disclosure “Optional AI connection · compatible client required · selected data only · explanations may be wrong · no automatic repairs.”

- “Why is my Mac hot? Use only the readings I’ve allowed and explain what is uncertain.”
- “What do my RAM, compression and swap readings suggest?”
- “Explain my reported charger power without assuming it is a measured USB-C contract.”
- “Compare my recent CPU graph and temperature readings.”
- “Check what I am sharing before analysing anything.”

## Trial results template

Record date, app version, Mac model/macOS, client name/version, local or cloud model, allowed categories, prompt number, tool response time, pass/fail and observations. Redact identifiers before publishing. A pass means the specific check behaved as expected; it does not certify an AI diagnosis.
