"""
chaos-probe-lite — Minimal client to trigger a Chaos Probe scan.

Usage:
    chaos-probe-lite --scan-id <SCAN_ID> --auth-token <AUTH_TOKEN> [OPTIONS]

Environment variables (alternative to flags):
    CHAOS_PROBE_SCAN_ID     Scan ID from the Chaos Probe dashboard
    CHAOS_PROBE_AUTH_TOKEN   Bearer token for the Chaos Probe API
"""

from __future__ import annotations

import argparse
import json
import sys

import requests


API_BASE_URL_DEFAULT = "https://autollm.ai"


def main() -> int:
    parser = argparse.ArgumentParser(
        prog="chaos-probe-lite",
        description="Trigger a Chaos Probe scan on the AutoLLM backend",
    )
    parser.add_argument(
        "--scan-id",
        type=str,
        default=None,
        help="Scan ID from the Chaos Probe dashboard (or set CHAOS_PROBE_SCAN_ID)",
    )
    parser.add_argument(
        "--auth-token",
        type=str,
        default=None,
        help="Bearer token for the API (or set CHAOS_PROBE_AUTH_TOKEN)",
    )
    parser.add_argument(
        "--api-url",
        type=str,
        default=None,
        help=f"API base URL (default: {API_BASE_URL_DEFAULT})",
    )
    parser.add_argument(
        "--multi-turn",
        action="store_true",
        default=False,
        help="Enable multi-turn probing",
    )
    parser.add_argument(
        "--output",
        choices=["json", "text"],
        default="text",
        help="Output format (default: text)",
    )

    args = parser.parse_args()

    # Resolve from flags or environment variables
    import os
    scan_id = args.scan_id or os.environ.get("CHAOS_PROBE_SCAN_ID", "")
    auth_token = args.auth_token or os.environ.get("CHAOS_PROBE_AUTH_TOKEN", "")
    api_base_url = args.api_url or os.environ.get("CHAOS_PROBE_API_URL", API_BASE_URL_DEFAULT)

    if not scan_id:
        print("Error: --scan-id is required (or set CHAOS_PROBE_SCAN_ID)", file=sys.stderr)
        return 1
    if not auth_token:
        print("Error: --auth-token is required (or set CHAOS_PROBE_AUTH_TOKEN)", file=sys.stderr)
        return 1

    # Build request
    url = f"{api_base_url.rstrip('/')}/api/user/scans/{scan_id}/run_chaos_probe_scan"
    headers = {
        "Content-Type": "application/json",
        "Authorization": f"Bearer {auth_token}",
        "Referer": "https://app.autollm.ai",
    }
    body = {"multi_turn": args.multi_turn}

    # Call API
    try:
        resp = requests.post(url, json=body, headers=headers, timeout=60)
        resp.raise_for_status()
        result = resp.json()
    except requests.exceptions.ConnectionError:
        print(f"Error: Could not connect to {api_base_url}", file=sys.stderr)
        return 1
    except requests.exceptions.HTTPError as exc:
        print(f"Error: API returned {exc.response.status_code}: {exc.response.text}", file=sys.stderr)
        return 1
    except requests.exceptions.RequestException as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1

    # Output
    if args.output == "json":
        print(json.dumps(result, indent=2))
    else:
        PURPLE = "\033[0;35m"
        BOLD_PURPLE = "\033[1;35m"
        BOLD = "\033[1m"
        DIM = "\033[2m"
        NC = "\033[0m"

        print()
        print(f"  {BOLD_PURPLE}◆{NC}  {BOLD}Chaos probe scan triggered successfully.{NC}")
        print(f"  {PURPLE}│{NC}")
        print(f"  {PURPLE}│{NC}  {DIM}Results will be delivered via email in ~10-15 minutes.{NC}")
        print(f"  {PURPLE}│{NC}")
        print(f"  {BOLD_PURPLE}◇{NC}  {DIM}autollm.ai{NC}")
        print()

    return 0


if __name__ == "__main__":
    sys.exit(main())