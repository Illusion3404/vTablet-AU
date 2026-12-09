# vTablet-AU development context

Start with ROADMAP.md for verified outcomes and the next hardware gate. Keep the MIT license and Teages attribution. Preserve the Flutter Android and web clients and their common binary protocol. Preserve the Windows Go backend and tray when changing Linux input.

Run Go commands from server/ and Flutter commands from client/. Follow the pinned Flutter version in the baseline CI workflow. Linux uses CGO, linux/uinput.h and GOAMD64=v1. The receiver is unprivileged and independent of a display server. Ask before privileged host configuration, never alter osu!, and push each completed, verified checkpoint to main on the owner’s Illusion3404/vTablet-AU fork using a regular fast-forward push.

Record the exact test environment and distinguish encoder benchmarks, submitted reports, receiver frames, touchscreen samples, RTT and physical end-to-end latency. Update ROADMAP.md after milestones. Require physical AppImage and smartphone results before claiming gameplay support.
