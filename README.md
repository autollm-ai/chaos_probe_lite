# Chaos Probe Lite

Minimal single-purpose client to trigger a Chaos Probe scan via the AutoLLM API. No local scanning, no schema mapping — just calls the API.

## Install

```bash
curl -fsSL https://app.autollm.ai/install-lite.sh | sh
```

## Usage

```bash
# With flags
chaos-probe-lite --scan-id aB3cD4eF5gH6iJ7k --auth-token <TOKEN>

# With environment variables
export CHAOS_PROBE_SCAN_ID=aB3cD4eF5gH6iJ7k
export CHAOS_PROBE_AUTH_TOKEN=<TOKEN>
chaos-probe-lite

# Options
chaos-probe-lite \
  --scan-id <ID> \
  --auth-token <TOKEN> \
  --api-url https://app.autollm.ai \
  --multi-turn \
  --output json
```

| Flag             | Env Variable              | Description                          | Default                     |
|------------------|---------------------------|--------------------------------------|-----------------------------|
| `--scan-id`      | `CHAOS_PROBE_SCAN_ID`     | Scan ID from the dashboard           | —                           |
| `--auth-token`   | `CHAOS_PROBE_AUTH_TOKEN`   | Bearer token for the API             | —                           |
| `--api-url`      | `CHAOS_PROBE_API_URL`     | API base URL                         | `https://app.autollm.ai`   |
| `--multi-turn`   | —                         | Enable multi-turn probing            | `false`                     |
| `--output`       | —                         | Output format (`json` or `text`)     | `text`                      |

Results are delivered via email in ~10-15 minutes.

## CI/CD

```yaml
- name: Trigger Chaos Probe Scan
  run: |
    chaos-probe-lite \
      --scan-id ${{ secrets.CHAOS_PROBE_SCAN_ID }} \
      --auth-token ${{ secrets.CHAOS_PROBE_TOKEN }}
```

## Build

```bash
pip install pyarmor pyinstaller requests
./build.sh
# Output: dist/chaos-probe-lite
```