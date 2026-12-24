#!/usr/bin/env bash
# A pretend unplug in the middle of traffic: the USB data switch stays open for 6 seconds. Needs the cable.
cd "$(dirname "$0")/../.."
scripts/phone.sh 'cat > /run/replug.py; systemd-run -q --collect --unit=replug python3 /run/replug.py' <<'P'
import fcntl,os,subprocess,time
time.sleep(1); subprocess.run(['systemctl','stop','usb-link'])
f=os.open("/dev/i2c-1",os.O_RDWR); fcntl.ioctl(f,0x0706,0x25)
p=subprocess.Popen(['ping','-q','-i','0.002','172.16.42.2'],stdout=subprocess.DEVNULL); time.sleep(1)
os.write(f,bytes([0x93,0])); time.sleep(6); p.kill(); subprocess.run(['systemctl','start','usb-link'])
P
for i in $(seq 1 8); do sleep 1; lsusb | grep -q 1d6b:0104 || { echo "unplugged"; break; }; done
for i in $(seq 1 20); do lsusb | grep -q 1d6b:0104 && break; sleep 1; done; echo "plugged back"; sleep 4
r=0; for i in 1 2 3; do ping -c2 -W1 172.16.42.1 >/dev/null && { echo "traffic flows (try $i)"; r=1; break; }; done; [ $r = 1 ] || echo "STUCK: connected, but no traffic"
[ $r = 1 ]
