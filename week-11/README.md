# Lab 11: Batch Schedulers

## My computer and Slurm setup

I ran the lab in an Ubuntu virtual machine. The VM was running in KVM.

| Item | Result |
|---|---|
| Host name | `ubuntu` |
| CPUs shown by `nproc` | 4 |
| Cores / threads per core | 4 / 1 |
| Memory shown by `sudo slurmd -C` | 15475 MiB |

I used the output of `sudo slurmd -C` in `/etc/slurm/slurm.conf`. The node and controller name were both set to `ubuntu`. The partition was named `debug`.

## 1. `compute.sh`

The original script starts four background processes. Each process runs `bc` 50,000 times. I first tried the original script. Job 1 stopped at its five-minute time limit. I then gave the original script 4 tasks and a 15-minute limit, but job 2 also reached its time limit.

To get completed runs, I made `compute-local.sh`, a separate copy with 5,000 iterations instead of 50,000. I did not change the original `compute.sh`. I submitted the copy with:

```bash
sbatch --ntasks=4 --time=00:05:00 compute-local.sh
```

Jobs 3, 4 and 5 all finished. Each output says that all four processes completed. The runs took about four minutes each.

| Job | Result file |
|---|---|
| 1 | [work_1.out](work_1.out) — reached the 5-minute time limit |
| 2 | [work_2.out](work_2.out) — reached the 15-minute time limit |
| 3 | [work_3.out](work_3.out) — completed |
| 4 | [work_4.out](work_4.out) — completed |
| 5 | [work_5.out](work_5.out) — completed |

### Screenshots

**Job 3**

![Job 3: CPU use in top](screenshots/compute-3-top.png)

![Job 3: running in squeue](screenshots/compute-3-squeue.png)

![Job 3: completed output](screenshots/compute-3-result.png)

**Job 4**

![Job 4: running in squeue](screenshots/compute-4-squeue.png)

![Job 4: CPU use in top](screenshots/compute-4-top.png)

![Job 4: completed output](screenshots/compute-4-result.png)

**Job 5**

![Job 5: CPU use in top](screenshots/compute-5-top.png)

![Job 5: completed output](screenshots/compute-5-result.png)

I did not save an `squeue` screenshot while job 5 was running.

## 2. `overload.sh` with Slurm

The stress test was run with four CPU workers for 60 seconds. Job 6 did not run because `stress` was not installed yet. After installing it, jobs 7, 8, 9, 10 and 11 completed.

The script's printed messages still said “1 CPU”, but the `stress` output says it dispatched four CPU workers. I used the output files to check that the tests completed:

| Job | Result file | Result |
|---|---|---|
| 6 | [overload_6.out](overload_6.out) | Failed: `stress` was not installed |
| 7 | [overload_7.out](overload_7.out) | Completed with 4 CPU workers |
| 8 | [overload_8.out](overload_8.out) | Completed with 4 CPU workers |
| 9 | [overload_9.out](overload_9.out) | Completed with 4 CPU workers |
| 10 | [overload_10.out](overload_10.out) | Completed with 4 CPU workers |
| 11 | [overload_11.out](overload_11.out) | Completed with 4 CPU workers |

I saved screenshots of the output for jobs 7, 8 and 9:

![Job 7 output](screenshots/overload-7-result.png)

![Job 8 output](screenshots/overload-8-result.png)

![Job 9 output](screenshots/overload-9-result.png)

I could not save `top` or active `squeue` screenshots for these batch stress jobs because the VM became unresponsive while the stress tests were running.

## 3. Running stress without Slurm

I first tried two copies with four workers each. This made the VM unresponsive, so I did not continue with that full load. I then used `overload-manual.sh`, with one worker for 15 seconds, and started two copies with `nice -n 19 bash overload-manual.sh`.

The screenshot shows two `stress` processes running. These direct runs were not submitted to Slurm, so they do not appear as jobs in `squeue`.

![Two direct stress processes in top](screenshots/manual-top.png)

## 4. Interactive test with `salloc`

I requested one node and one Slurm task:

```bash
salloc -N 1 -n 1 -t 00:05:00
```

Inside the allocation, I ran the stress tests one after another:

```bash
srun --ntasks=1 stress --cpu 2 --timeout 30s
srun --ntasks=1 stress --cpu 4 --timeout 30s
```

The `top` screenshots below show stress processes during the tests. They do not show the commands in the terminal, so they do not prove which screenshot belongs to the 2-worker run and which belongs to the 4-worker run.

![Stress processes during the interactive test](screenshots/stress-top-1.png)

![Stress processes during the interactive test](screenshots/stress-top-2.png)

![Stress processes during the interactive test](screenshots/stress-top-3.png)

After the tests, I left the allocation with `exit`.

## What I learned

Slurm lets me submit jobs, see them in `squeue`, and request resources before a job starts. Without Slurm, both commands start immediately and compete for the VM's CPUs. Running too many CPU workers made my VM unresponsive.

My Slurm configuration used `TaskPlugin=task/none`. This means the allocation did not strictly limit how many CPU workers a program could start. The `-n` option requests Slurm tasks; it does not by itself stop a program from creating more CPU workers.
