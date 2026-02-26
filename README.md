# check_pods_log.sh

A Bash utility to **scan Kubernetes pods for logs at any level** across all containers in a given namespace, with pretty-printed JSON output and timestamps in UTC+1.

---

## ✨ Features

- Iterates over **all pods** in a namespace automatically
- Supports **multi-container pods**
- Filters logs by any level: `ERROR`, `INFO`, `WARN`, etc. (defaults to `ERROR`)
- **Smart argument detection**: passing `--tail=1` as `$3` is automatically treated as `LOG_ARGS`, keeping `LOG_LEVEL` at its default
- Pretty-prints each log entry using `jq`
- Displays the **log timestamp converted to UTC+1**
- Accepts optional `kubectl logs` arguments (e.g. `--since=1h`, `--tail=100`)

---

## 📦 Prerequisites

| Tool        | Purpose                          |
|-------------|----------------------------------|
| `kubectl`   | Interact with the Kubernetes cluster |
| `jq`        | Parse and pretty-print JSON logs |
| `aws-cli`   | Authenticate via AWS profile     |

---

## 🔧 Usage

```bash
./check_pods_log.sh <kube_context> <namespace> [log_level] [log_args]
```

| Argument       | Required | Default    | Description                                                           |
|----------------|----------|------------|-----------------------------------------------------------------------|
| `kube_context` | ✅       |            | kubectl context to use (e.g. `prod`, `staging`)                       |
| `namespace`    | ✅       |            | Kubernetes namespace to scan                                          |
| `log_level`    | ❌       |  `ERROR`   | Log level to filter: `ERROR`, `INFO`, `WARN`, etc.                    |
| `log_args`     | ❌       | `--tail=1` | Extra args passed to `kubectl logs` (e.g. `--since=1h`, `--tail=100`) |

> **Smart detection:** if `$3` starts with `--` (e.g. `--tail=1`), it is automatically treated as `log_args` and `log_level` defaults to `ERROR`.

### Examples

```bash
# Pass kubectl flags only — log_level auto-defaults to ERROR
./check_pods_log.sh dev ns ERROR "--tail=50"
```

---

## 🖥️ Sample Output

```
Kube context: dev
Namespace: ns
Log level: ERROR
-------------------------------------
🔎 Starting pod error check...

🚨 Found ERROR logs in pod: app-sv-123ZXd, container app-sv:

🕐 Time (UTC+1): 2026-02-25T08:08:18 (UTC+1)
{
  "level": "ERROR",
  "message": "Failed to initialize private key for configuration [alias: uploader_2].",
  ...
}

-------------------------------------

✅ No ERROR logs found in pod: api-gateway-xyz, container api-gateway
-------------------------------------
```

---

## 📝 Notes

- Logs must be in **JSON format** with a `"level":"<LEVEL>"` field to be detected.
- The timestamp is read from `.mdc.timestamp` or `.timestamp` in the JSON log entry and displayed in **UTC+1**.
- If `jq` cannot parse a log line, it is printed as raw text.
- If `$3` starts with `--`, it is treated as `log_args` regardless of position, so common kubectl flags like `--tail` or `--since` work intuitively without specifying a log level.
