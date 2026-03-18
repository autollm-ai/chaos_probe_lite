# Chaos Probe Lite

Minimal single-purpose client to trigger a Chaos Probe scan via the AutoLLM API. No local scanning, no schema mapping — just calls the API.

## Build

```bash
git clone https://github.com/autollm-ai/chaos_probe_lite.git
cd chaos_probe_lite
./build.sh
```

The build script automatically creates a virtual environment, installs dependencies, and packages a single binary at `dist/chaos-probe-lite`.

## Usage

```bash
./dist/chaos-probe-lite --scan-id <ID> --auth-token <TOKEN>

# With environment variables
export CHAOS_PROBE_SCAN_ID=<ID>
export CHAOS_PROBE_AUTH_TOKEN=<TOKEN>
./dist/chaos-probe-lite

# All options
./dist/chaos-probe-lite \
  --scan-id <ID> \
  --auth-token <TOKEN> \
  --api-url https://autollm.ai \
  --multi-turn \
  --output json
```

| Flag             | Env Variable              | Description                          | Default                     |
|------------------|---------------------------|--------------------------------------|-----------------------------|
| `--scan-id`      | `CHAOS_PROBE_SCAN_ID`     | Scan ID from the dashboard           | —                           |
| `--auth-token`   | `CHAOS_PROBE_AUTH_TOKEN`   | Bearer token for the API             | —                           |
| `--api-url`      | `CHAOS_PROBE_API_URL`     | API base URL                         | `https://api.autollm.ai`   |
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
