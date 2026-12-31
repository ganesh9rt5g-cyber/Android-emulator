# Offline & Online Guest Networking

## Offline Mode (`-nic none`)
- Passes `-nic none` to QEMU.
- Android receives **no** external network interface.
- Previously installed offline-capable APKs continue running with persistent QCOW2 storage.
- Zero cloud streaming or external host dependencies.

## Online Mode (User-Space NAT via `libslirp 4.9.9`)
- Passes:
  ```
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:5555-:5555
  -device virtio-net-pci,netdev=net0
  ```
- Relays TCP, UDP, and DNS connections through standard iOS BSD sockets inside the app sandbox.
- Does **not** require a second Android phone, external router, or restricted Apple Network Extension / bridged `vmnet` entitlement.

## Real iOS Sandbox Limitations
1. **No Raw ICMP Sockets:** `ping` inside Android will typically fail or time out because iOS restricts raw ICMP sockets in standard app sandboxes. Test connectivity with HTTP/HTTPS (`curl` or a browser inside Android) once booted.
2. **Host ≠ Guest Verification:** DroidBox explicitly separates iPhone host connectivity (`NWPathMonitor`) from Android guest connectivity. It never reports guest internet as working just because Wi-Fi/Cellular is active on the iPhone.
3. **Background Suspension:** Leaving DroidBox iOS suspends active sockets after iOS's brief background grace window.
4. **No Inbound LAN Hosting:** User-space NAT isolates the guest behind `10.0.2.0/24` (default `libslirp` subnet). Only explicit localhost forwards like `127.0.0.1:5555` are exposed internally.
