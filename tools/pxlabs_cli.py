#!/usr/bin/env python3
"""
pxlabs_cli.py
CLI bridge for QGC PXLABS pages to control companion/relay via SSH.
"""

import argparse
import json
import os
import socket
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

import keyring
import paramiko

SCRIPT_DIR = Path(__file__).resolve().parent
CONFIG_PATH = SCRIPT_DIR / "config" / "ssh_config.json"


def _default_config():
    return {
        "primary_ip": "10.5.6.100",
        "primary_port": "2222",
        "secondary_ip": None,
        "secondary_port": "22",
        "username": "roz",
        "relay_ip": "10.5.6.100",
        "relay_ssh_port": "22",
        "relay_username": "vind-admin",
    }


def load_config():
    cfg = _default_config()
    if CONFIG_PATH.exists():
        with CONFIG_PATH.open("r", encoding="utf-8") as f:
            data = json.load(f)
        cfg.update(data)
    return cfg


def save_config(cfg):
    CONFIG_PATH.parent.mkdir(parents=True, exist_ok=True)
    with CONFIG_PATH.open("w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)


def get_password(username, env_key):
    pw = os.environ.get(env_key, "")
    if pw:
        return pw
    return keyring.get_password("Drone-Control", username) or ""


def is_reachable(ip, port, timeout=5):
    try:
        socket.create_connection((ip, int(port)), timeout=timeout).close()
        return True
    except Exception:
        return False


def pick_companion_host(cfg):
    primary_ip = cfg.get("primary_ip")
    primary_port = cfg.get("primary_port", "22")
    secondary_ip = cfg.get("secondary_ip")
    secondary_port = cfg.get("secondary_port", "22")

    if primary_ip and is_reachable(primary_ip, primary_port):
        return primary_ip, primary_port
    if secondary_ip and is_reachable(secondary_ip, secondary_port):
        return secondary_ip, secondary_port
    return primary_ip, primary_port


def ssh_exec(host, port, username, password, command):
    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    try:
        ssh.connect(host, int(port), username, password, timeout=10)
        if command.startswith("sudo "):
            cmd = f"echo {password} | sudo -S {command[5:]}"
        else:
            cmd = command
        stdin, stdout, stderr = ssh.exec_command(cmd)
        exit_status = stdout.channel.recv_exit_status()
        out = stdout.read().decode(errors="ignore")
        err = stderr.read().decode(errors="ignore")
        return exit_status == 0, out, err, exit_status
    finally:
        try:
            ssh.close()
        except Exception:
            pass


def sftp_get(host, port, username, password, remote_path, local_path):
    ssh = paramiko.SSHClient()
    ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    try:
        ssh.connect(host, int(port), username, password, timeout=10)
        sftp = ssh.open_sftp()
        sftp.get(remote_path, local_path)
        sftp.close()
        return True
    except Exception as e:
        print(f"ERROR: file transfer failed: {e}", file=sys.stderr)
        return False
    finally:
        try:
            ssh.close()
        except Exception:
            pass


def run_cmd(ok, out, err, exit_status):
    if out:
        print(out.strip())
    if err:
        print(err.strip(), file=sys.stderr)
    return 0 if ok else (exit_status if exit_status is not None else 1)


def companion_camera_device(swap, front=True):
    if swap:
        return "/dev/video2" if front else "/dev/video0"
    return "/dev/video0" if front else "/dev/video2"


def companion_actions(args, cfg):
    ip, port = pick_companion_host(cfg)
    username = cfg.get("username", "roz")

    if args.action == "front-switch":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        device = companion_camera_device(swap, front=True)
        return run_cmd(*ssh_exec(ip, port, username, password, f"sudo vision_config_manager {device}"))
    if args.action == "bottom-switch":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        device = companion_camera_device(swap, front=False)
        return run_cmd(*ssh_exec(ip, port, username, password, f"sudo vision_config_manager {device}"))
    if args.action == "split-front-bottom":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        if swap:
            cmd = "sudo vision_config_manager /dev/video2 /dev/video0"
        else:
            cmd = "sudo vision_config_manager /dev/video0 /dev/video2"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))
    if args.action == "split-bottom-front":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        if swap:
            cmd = "sudo vision_config_manager /dev/video0 /dev/video2"
        else:
            cmd = "sudo vision_config_manager /dev/video2 /dev/video0"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))
    if args.action == "wifi-temp":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        cmd = r"""bash -lc '
iface=$(ls -1 /proc/net/rtl88x2eu 2>/dev/null | grep -E "^wl" | head -n1 || true)
if [ -n "$iface" ] && [ -r "/proc/net/rtl88x2eu/$iface/thermal_state" ]; then
  awk -F: "/temperature:/ {gsub(/ /,\"\",$2); print $2}" "/proc/net/rtl88x2eu/$iface/thermal_state" | sort -nr | head -n1
  exit 0
fi
for p in /sys/class/ieee80211/*/device/hwmon/*/temp1_input /sys/class/hwmon/hwmon*/temp1_input; do
  [ -r "$p" ] || continue
  v=$(cat "$p" 2>/dev/null) || continue
  if [ -n "$v" ]; then
    if [ "$v" -gt 200 ]; then awk "BEGIN { printf \"%.1f\", $v/1000.0 }"; else echo "$v"; fi
    exit 0
  fi
done
echo "N/A"
'"""
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))
    if args.action == "camera-apply":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        if not args.device or not args.resolution or not args.fps or not args.format:
            print("ERROR: --device, --resolution, --fps, --format are required", file=sys.stderr)
            return 1
        cmd = f"sudo vision_config_manager set-cam-params {args.device} {args.resolution} {args.fps} --format {args.format}"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))
    if args.action == "camera-query":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        if not args.device:
            print("ERROR: --device is required", file=sys.stderr)
            return 1
        cmd = f"sudo vision_config_manager list-details {args.device}"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))
    if args.action == "capture-front" or args.action == "capture-bottom":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        front = args.action == "capture-front"
        device = companion_camera_device(swap, front=front)
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        remote_path = f"/home/roz/Model_image/Rozcam_{timestamp}.jpg"
        local_path = Path.home() / "Pictures" / f"Rozcam_{timestamp}.jpg"
        local_path.parent.mkdir(parents=True, exist_ok=True)
        ok, out, err, code = ssh_exec(ip, port, username, password, f"Rozcam -i {device}")
        if not ok:
            return run_cmd(ok, out, err, code)
        time.sleep(2)
        if sftp_get(ip, port, username, password, remote_path, str(local_path)):
            print(f"Saved: {local_path}")
            return 0
        return 1
    if args.action == "record-front" or args.action == "record-bottom":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        swap = args.swap
        if not args.duration or args.duration <= 0:
            print("ERROR: --duration required for record", file=sys.stderr)
            return 1
        front = args.action == "record-front"
        device = companion_camera_device(swap, front=front)
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        remote_path = f"/home/roz/Model_video/Rozcam_{timestamp}.mp4"
        local_path = Path.home() / "Videos" / f"Rozcam_{timestamp}.mp4"
        local_path.parent.mkdir(parents=True, exist_ok=True)
        ok, out, err, code = ssh_exec(ip, port, username, password, f"Rozcam -v {device} {args.duration}")
        if not ok:
            return run_cmd(ok, out, err, code)
        time.sleep(int(args.duration) + 2)
        if sftp_get(ip, port, username, password, remote_path, str(local_path)):
            print(f"Saved: {local_path}")
            return 0
        return 1
    if args.action == "reboot":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        return run_cmd(*ssh_exec(ip, port, username, password, "sudo reboot"))
    if args.action == "shutdown":
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
        if not password:
            print("ERROR: companion password not found (keyring or env PXLABS_COMPANION_PASSWORD)", file=sys.stderr)
            return 1
        return run_cmd(*ssh_exec(ip, port, username, password, "sudo shutdown now"))
    if args.action == "ssh-terminal":
        if sys.platform.startswith("win"):
            cmd = f'start cmd /k "ssh -p {port} {username}@{ip}"'
            subprocess.Popen(["cmd.exe", "/c", cmd], shell=False)
            return 0
        subprocess.Popen(["/bin/sh", "-lc", f"gnome-terminal -- ssh -p {port} {username}@{ip}"])
        return 0

    print("ERROR: unknown companion action", file=sys.stderr)
    return 1


def relay_actions(args, cfg):
    ip = cfg.get("relay_ip", "")
    port = cfg.get("relay_ssh_port", "22")
    username = cfg.get("relay_username", "vind-admin")

    if args.action == "reboot":
        password = get_password(username, "PXLABS_RELAY_PASSWORD")
        if not password:
            print("ERROR: relay password not found (keyring or env PXLABS_RELAY_PASSWORD)", file=sys.stderr)
            return 1
        return run_cmd(*ssh_exec(ip, port, username, password, "sudo reboot"))
    if args.action == "shutdown":
        password = get_password(username, "PXLABS_RELAY_PASSWORD")
        if not password:
            print("ERROR: relay password not found (keyring or env PXLABS_RELAY_PASSWORD)", file=sys.stderr)
            return 1
        return run_cmd(*ssh_exec(ip, port, username, password, "sudo shutdown now"))
    if args.action == "ssh-terminal":
        if sys.platform.startswith("win"):
            cmd = f'start cmd /k "ssh -p {port} {username}@{ip}"'
            subprocess.Popen(["cmd.exe", "/c", cmd], shell=False)
            return 0
        subprocess.Popen(["/bin/sh", "-lc", f"gnome-terminal -- ssh -p {port} {username}@{ip}"])
        return 0

    if args.action == "wfb":
        password = get_password(username, "PXLABS_RELAY_PASSWORD")
        if not password:
            print("ERROR: relay password not found (keyring or env PXLABS_RELAY_PASSWORD)", file=sys.stderr)
            return 1
        if args.wfb_action == "refresh":
            cmd = "bash -lc 'sa=$(systemctl is-active wifibroadcast@gs.service 2>/dev/null || echo unknown); ca=$(systemctl is-active wifibroadcast-cluster@gs.service 2>/dev/null || echo unknown); n=$(/usr/local/sbin/wfb-rlyctl get-nics 2>/dev/null || true); echo \"SA:$sa\"; echo \"CA:$ca\"; echo \"NICS:$n\"'"
            return run_cmd(*ssh_exec(ip, port, username, password, cmd))
        if args.wfb_action == "switch":
            if args.mode not in ("standalone", "cluster"):
                print("ERROR: --mode standalone|cluster", file=sys.stderr)
                return 1
            cmd = "sudo /usr/local/sbin/wfb-rlyctl use-standalone" if args.mode == "standalone" else "sudo /usr/local/sbin/wfb-rlyctl use-cluster"
            return run_cmd(*ssh_exec(ip, port, username, password, cmd))
        if args.wfb_action == "status":
            return run_cmd(*ssh_exec(ip, port, username, password, "/usr/local/sbin/wfb-rlyctl status"))
        if args.wfb_action == "logs":
            cmd = 'sh -lc "echo \\"### wifibroadcast@gs.service\\"; journalctl -u wifibroadcast@gs.service -n 120 --no-pager 2>&1; echo; echo \\"### wifibroadcast-cluster@gs.service\\"; journalctl -u wifibroadcast-cluster@gs.service -n 120 --no-pager 2>&1"'
            return run_cmd(*ssh_exec(ip, port, username, password, cmd))
        if args.wfb_action == "view-config":
            cmd = r'''bash -lc "
printf '%s\n' '### /etc/default/wifibroadcast';
(sudo -n cat /etc/default/wifibroadcast 2>/dev/null || cat /etc/default/wifibroadcast 2>/dev/null || echo '(missing or no permission)');
echo;
printf '%s\n' '### /etc/wifibroadcast.cfg';
(sudo -n cat /etc/wifibroadcast.cfg 2>/dev/null || cat /etc/wifibroadcast.cfg 2>/dev/null || echo '(missing or no permission)');
echo;
printf '%s\n' '### /etc/wifibroadcast.cfg ([cluster] section)';
if [ -f /etc/wifibroadcast.cfg ]; then
  sed -n '/^\[cluster\]/{:a;p;n;/^\[/{q};ba}' /etc/wifibroadcast.cfg 2>/dev/null || echo '(unable to parse)';
else
  echo '(missing)';
fi
"'''
            return run_cmd(*ssh_exec(ip, port, username, password, cmd))
        if args.wfb_action == "list-nics":
            return run_cmd(*ssh_exec(ip, port, username, password, "/usr/local/sbin/wfb-rlyctl list-nics"))
        if args.wfb_action == "set-nics":
            if not args.nics:
                print("ERROR: --nics required", file=sys.stderr)
                return 1
            return run_cmd(*ssh_exec(ip, port, username, password, f"sudo /usr/local/sbin/wfb-rlyctl set-nics {args.nics}"))

    print("ERROR: unknown relay action", file=sys.stderr)
    return 1


def services_actions(args, cfg):
    target = args.target
    services = cfg.get("important_services") or [
        "avahi-daemon.service",
        "cron.service",
        "dbus.service",
        "fwupd.service",
        "lttng-sessiond.service",
        "mavlink.router.service",
        "microxrce-agent.service",
        "polkit.service",
        "ros2_px4_translation_node.service",
        "rsyslog.service",
        "snapd.service",
        "ssh.service",
        "systemd-journald.service",
        "systemd-logind.service",
        "systemd-resolved.service",
        "systemd-timesyncd.service",
        "systemd-udevd.service",
        "tfmini.service",
        "udisks2.service",
        "unattended-upgrades.service",
        "vision_streaming.service",
        "wifibroadcast@drone.service",
        "rc_control_node.service",
    ]

    if target == "companion":
        ip, port = pick_companion_host(cfg)
        username = cfg.get("username", "roz")
        password = get_password(username, "PXLABS_COMPANION_PASSWORD")
    else:
        ip = cfg.get("relay_ip", "")
        port = cfg.get("relay_ssh_port", "22")
        username = cfg.get("relay_username", "vind-admin")
        password = get_password(username, "PXLABS_RELAY_PASSWORD")

    if not password:
        print("ERROR: password not found for target", file=sys.stderr)
        return 1

    if args.action == "refresh":
        svc_list = " ".join([f'"{s}"' for s in services])
        cmd = f"bash -lc 'for s in {svc_list}; do a=$(systemctl is-active \"$s\" 2>/dev/null || echo unknown); e=$(systemctl is-enabled \"$s\" 2>/dev/null || echo unknown); echo \"$s|$a|$e\"; done'"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))

    if args.action in ("start", "stop", "restart", "enable", "disable"):
        if not args.service:
            print("ERROR: --service required", file=sys.stderr)
            return 1
        if args.action == "enable":
            cmd = f"sudo systemctl enable --now {args.service}"
        elif args.action == "disable":
            cmd = f"sudo systemctl disable --now {args.service}"
        else:
            cmd = f"sudo systemctl {args.action} {args.service}"
        return run_cmd(*ssh_exec(ip, port, username, password, cmd))

    print("ERROR: unknown services action", file=sys.stderr)
    return 1


def config_actions(args, cfg):
    if args.action == "show":
        print(json.dumps(cfg, indent=2))
        return 0

    if args.action == "set":
        updates = {
            "primary_ip": args.primary_ip,
            "primary_port": args.primary_port,
            "secondary_ip": args.secondary_ip,
            "secondary_port": args.secondary_port,
            "username": args.username,
            "relay_ip": args.relay_ip,
            "relay_ssh_port": args.relay_ssh_port,
            "relay_username": args.relay_username,
            "temp_poll_enabled": args.temp_poll_enabled,
            "temp_poll_ms": args.temp_poll_ms,
            "connection_check_enabled": args.connection_check_enabled,
            "connection_check_interval": args.connection_check_interval,
            "timeout": args.timeout,
            "max_attempts": args.max_attempts,
        }
        for key, value in updates.items():
            if value is not None:
                cfg[key] = value
        save_config(cfg)
        print("Config updated")
        return 0

    print("ERROR: unknown config action", file=sys.stderr)
    return 1


def main():
    parser = argparse.ArgumentParser(description="PXLABS CLI for QGC integration")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_comp = sub.add_parser("companion")
    p_comp.add_argument("action", choices=[
        "front-switch", "bottom-switch", "split-front-bottom", "split-bottom-front",
        "camera-apply", "camera-query",
        "wifi-temp",
        "capture-front", "capture-bottom", "record-front", "record-bottom",
        "reboot", "shutdown", "ssh-terminal"
    ])
    p_comp.add_argument("--swap", action="store_true", help="swap camera mapping")
    p_comp.add_argument("--duration", type=int, help="record duration in seconds")
    p_comp.add_argument("--device", help="camera device path (e.g. /dev/video0)")
    p_comp.add_argument("--resolution", help="camera resolution (e.g. 1920x1080)")
    p_comp.add_argument("--fps", help="camera fps")
    p_comp.add_argument("--format", help="camera format (e.g. MJPG)")

    p_relay = sub.add_parser("relay")
    p_relay.add_argument("action", choices=["reboot", "shutdown", "ssh-terminal", "wfb"])
    p_relay.add_argument("wfb_action", nargs="?", choices=["refresh", "switch", "status", "logs", "view-config", "list-nics", "set-nics"])
    p_relay.add_argument("--mode", choices=["standalone", "cluster"])
    p_relay.add_argument("--nics")

    p_svc = sub.add_parser("services")
    p_svc.add_argument("action", choices=["refresh", "start", "stop", "restart", "enable", "disable"])
    p_svc.add_argument("--target", required=True, choices=["companion", "relay"])
    p_svc.add_argument("--service")

    p_cfg = sub.add_parser("config")
    p_cfg.add_argument("action", choices=["show", "set"])
    p_cfg.add_argument("--primary-ip")
    p_cfg.add_argument("--primary-port")
    p_cfg.add_argument("--secondary-ip")
    p_cfg.add_argument("--secondary-port")
    p_cfg.add_argument("--username")
    p_cfg.add_argument("--relay-ip")
    p_cfg.add_argument("--relay-ssh-port")
    p_cfg.add_argument("--relay-username")
    p_cfg.add_argument("--temp-poll-enabled", type=int, choices=[0, 1])
    p_cfg.add_argument("--temp-poll-ms", type=int)
    p_cfg.add_argument("--connection-check-enabled", type=int, choices=[0, 1])
    p_cfg.add_argument("--connection-check-interval", type=int)
    p_cfg.add_argument("--timeout", type=int)
    p_cfg.add_argument("--max-attempts", type=int)

    args = parser.parse_args()
    cfg = load_config()

    if args.cmd == "companion":
        return companion_actions(args, cfg)
    if args.cmd == "relay":
        return relay_actions(args, cfg)
    if args.cmd == "services":
        return services_actions(args, cfg)
    if args.cmd == "config":
        return config_actions(args, cfg)
    return 1


if __name__ == "__main__":
    sys.exit(main())
