# Checking measurements

Use the same time window and units for both readings. The default interval is two seconds. Compare several intervals at idle and under load, since two apps rarely sample at exactly the same instant.

## CPU, processes and uptime

- Whole-system CPU is the change in busy ticks divided by the change in all ticks. Compare with 100% minus Idle in [Activity Monitor](https://support.apple.com/guide/activity-monitor/view-cpu-activity-actmntr43452/mac).
- Top apps uses each regular app’s main process. It counts user and system CPU time and uses physical footprint for memory. Child processes and inaccessible processes are excluded. Compare the same process IDs. Multiple busy cores can push a process above 100%.
- Uptime uses the kernel boot timestamp. Compare with `sysctl kern.boottime` across sleep and wake. History leaves gaps across missed samples.

## Memory

Compare with [Activity Monitor’s memory categories](https://support.apple.com/guide/activity-monitor/view-memory-usage-actmntr1004/mac) and `vm_stat`. Used memory counts internal pages less purgeable pages, plus wired pages and the physical compressor footprint. Cached files count file-backed and purgeable pages. Memory is shown in binary units. Memory pressure comes from the kernel independently of the usage percentage.

## Storage

Compare the same volume in [Disk Utility](https://support.apple.com/guide/disk-utility/dskutl1005/mac). The panel and alerts use Foundation’s available capacity for important usage. This is an estimate that can differ from Finder. Used space is capacity minus that estimate. Reclaimable space is the difference between the estimate and currently free space when both values are consistent.

External volumes appear separately. Never add their capacities together to estimate physical disk size because APFS volumes can share space. Check that ejecting a drive removes its row without changing the startup disk alert.

## Network

Compare changes in the 64-bit interface counters with `netstat -ibn` over the same transfer. Divide bytes by actual elapsed seconds. The app counts active physical en interfaces, including local traffic. It skips loopback and VPN tunnel copies. VPN overhead on the underlying connection still counts. Totals exclude intervals without a valid baseline, including sleep, reconnections and counter resets.

## Hardware sensors

- GPU usage comes from the driver’s Device Utilization % counter. The driver sets its own averaging window. Compare idle and active readings during a Metal workload.
- On the M4 Mac mini (Mac16,10), mntr uses the highest available SMC reading among Tp01, Tp05, Tp09 and Tp0D. These keys follow the [M4 performance-core sensor mapping](https://github.com/exelban/stats/blob/master/Modules/Sensors/values.swift). The value represents the hottest reporting performance-core probe.
- Both interfaces are undocumented and can change. Before adding a model, verify its sensor mapping, compare readings during idle and sustained load, and test the missing-sensor path. Do not convert a general thermal state to degrees.

## Release checks

Run the tests in the README. Check both click actions, expand the detail rows and verify saved settings after relaunch. Check login registration with an installed copy. Try both denied and allowed notification permissions. With alerts enabled, check recovery and repeat delays. Compare closed-panel resource use over several minutes and watch for unbounded history growth.
