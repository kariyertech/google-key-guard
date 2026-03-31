<p align="center">
  <img src="./assets/kariyer-net-logo.png" alt="kariyer.net" width="320" />
</p>

<h1 align="center">Google Key Guard</h1>

<p align="center">
  Terminal-first validation toolkit for exposed Google API keys and unintended Gemini access.
</p>

<p align="center">
  <strong>Powered by Kariyer.net Security Team</strong>
</p>

<p align="center">
  <img alt="bash" src="https://img.shields.io/badge/Bash-3.2%2B-111827?style=for-the-badge&logo=gnu-bash&logoColor=white" />
  <img alt="security" src="https://img.shields.io/badge/Security-Validation-5B21B6?style=for-the-badge" />
  <img alt="cli" src="https://img.shields.io/badge/Interface-CLI-0F766E?style=for-the-badge" />
  <img alt="scope" src="https://img.shields.io/badge/Use-Authorized%20Testing-C2410C?style=for-the-badge" />
  <a href="https://github.com/kariyertech/MoleHealScanner">
    <img alt="MoleHealScanner" src="https://img.shields.io/badge/Discovery-MoleHealScanner-6D28D9?style=for-the-badge&logo=github&logoColor=white" />
  </a>
  <a href="./README_TR.md">
    <img alt="Turkish Documentation" src="https://img.shields.io/badge/TR-T%C3%BCrk%C3%A7e%20Dok%C3%BCman-E11D48?style=for-the-badge&logo=markdown&logoColor=white" />
  </a>
</p>

<p align="center">
  <a href="#quick-start"><strong>Quick Start</strong></a> ·
  <a href="#command-surface"><strong>Command Surface</strong></a> ·
  <a href="#command-examples"><strong>Command Examples</strong></a>
</p>

---

## Why This Exists

`google_key_guard.sh` exists to make one question easy to answer with confidence:

> Can a publicly exposed Google API key reach Gemini endpoints, list metadata, or complete a live model request?

The tool is designed for low-friction triage during internal security reviews. It helps us move from “this key is visible” to “this key is actually risky” with a consistent CLI workflow.

---

## Discovery Workflow

Initial repository-level discovery for this workflow was performed with
[MoleHealScanner](https://github.com/kariyertech/MoleHealScanner), kariyertech's advanced security scanner for identifying sensitive data patterns across codebases.

Used together, the flow is straightforward:

| Tool | Role |
| --- | --- |
| [MoleHealScanner](https://github.com/kariyertech/MoleHealScanner) | Finds candidate secrets and exposed credential patterns at repository scale. |
| `google_key_guard.sh` | Verifies whether a visible Google API key can actually reach Gemini endpoints and escalate into a real security issue. |

This pairing is especially effective when we want to move from large-scale discovery to focused impact validation without losing speed.

---

## Command Surface

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>discovery</h3>
      <p>Repository-scale discovery is handled by <a href="https://github.com/kariyertech/MoleHealScanner">MoleHealScanner</a>, which helps surface candidate Google API keys and other sensitive patterns before validation.</p>
    </td>
    <td width="50%" valign="top">
      <h3>audit</h3>
      <p>Performs low-impact metadata checks against <code>models</code>, <code>files</code>, and <code>cachedContents</code> to classify exposure and risk.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>inspect</h3>
      <p>Lists <code>files</code> and <code>cachedContents</code> metadata, then expands the first item in each collection for a quick detail view.</p>
    </td>
    <td width="50%" valign="top">
      <h3>chat</h3>
      <p>Runs a controlled <code>generateContent</code> validation when explicit live testing is approved.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>doctor</h3>
      <p>Checks the local execution environment for required tooling such as <code>bash</code>, <code>curl</code>, <code>jq</code>, and <code>rg</code>.</p>
    </td>
    <td width="50%" valign="top">
      <h3>help</h3>
      <p>Provides a compact command reference with supported flags, usage patterns, and examples.</p>
    </td>
  </tr>
</table>

---

## Quick Start

```bash
chmod +x ./google_key_guard.sh
./google_key_guard.sh doctor
./google_key_guard.sh audit AIza...
./google_key_guard.sh inspect AIza...
```

### Recommended Flow

1. Run [MoleHealScanner](https://github.com/kariyertech/MoleHealScanner) to locate visible secrets and candidate Google API keys in source.
2. Run `audit` to determine whether Gemini-relevant metadata endpoints are reachable.
3. Run `inspect` if `files` or `cachedContents` returns `allowed`.
4. Run `chat` only when you need an explicit live `generateContent` proof.

---

## Command Examples

### Audit a single key

```bash
./google_key_guard.sh audit AIza...
```

### Audit a list of keys

```bash
./google_key_guard.sh audit -f keys.txt -v
```

### Inspect metadata after a positive audit

```bash
./google_key_guard.sh inspect -n 5 AIza...
```

### Run a controlled live prompt

```bash
./google_key_guard.sh chat AIza... "Merhaba, kendini kisaca tanit."
```

---

## PoC Walkthrough

All screenshots below are sanitized for public sharing. No real API keys, tenant-specific identifiers, or production secrets are included.

### 1. Audit confirms exposed Gemini reachability

<p>
  <img src="./src/poc1.png" alt="Audit output showing allowed models, files, cached contents and critical risk" width="100%" />
</p>

This stage answers the first operational question: is the visible Google API key merely exposed, or is it actually useful against Gemini endpoints?

- `models = allowed` shows the key can reach Gemini metadata.
- `files = allowed` and `cachedContents = allowed` raise the finding to a materially higher impact level.
- `risk = critical` makes the triage outcome immediately visible for responders.

### 2. Inspect clarifies artifact visibility without downloading content

<p>
  <img src="./src/poc2.png" alt="Inspect output showing file and cached content metadata results" width="100%" />
</p>

This step is intentionally metadata-first.

- `inspect` lists `files` and `cachedContents` records when present.
- If no entries exist, the tool still proves whether the route is reachable and whether metadata enumeration is possible.
- The command is designed not to download file bytes or expose cached content bodies by default.

### 3. Chat provides explicit live impact validation

<p>
  <img src="./src/poc3.png" alt="Chat output showing a live Gemini response in the CLI" width="100%" />
</p>

This is the strongest end-to-end proof in the workflow.

- `chat` shows that the same key can complete a real `generateContent` request.
- In practice, this is the point where a finding moves from theoretical exposure to confirmed live misuse potential.
- We recommend using this step only in approved PoC scenarios after `audit` and `inspect`.

---

## Output Semantics

| Label | Meaning |
| --- | --- |
| `allowed` | The endpoint accepted the key and returned data. |
| `blocked` | The service or method is not usable with that key. |
| `restricted` | App or referrer restrictions are preventing direct use. |
| `critical` | `files` or `cachedContents` is reachable, which increases impact significantly. |
| `high` | `models` is reachable even if artifact endpoints are not. |
| `low` | No meaningful Gemini exposure was detected in the audited set. |

<p align="center">
  Built for practical security validation inside the kariyer.net engineering environment.
</p>

---

## Ethical Use

This repository is provided for authorized security validation, internal proof-of-concept work, and defensive testing only.

- All validation activities must be performed within an explicitly approved scope.
- Any live testing, impact verification, or follow-up actions are the responsibility of the person running the tool.
- This project is not intended for unauthorized access, exploitation, disruption, or testing against systems you do not own or have permission to assess.
- Before sharing findings publicly, always remove real API keys, tenant identifiers, and any other sensitive or customer-linked data.
- If a key is confirmed to expose Gemini access, the correct next step is remediation: rotate, restrict, separate, and retest.

In short: this is a PoC-oriented security validation tool. Use it responsibly, use it lawfully, and use it only where you are explicitly authorized to do so.
