# Lab 12: File Operations for a Parallel World

## Setup of PC

- CPU: AMD Ryzen 5 5500 (6 cores / 12 threads), 16 GB RAM
- Ubuntu, SSD with ext4
- Open MPI 5.0.10, gcc 15.2.0

## Generating the dataset

First I compiled and ran `file_generator.c` without CLI arguments. I ran it in the `week-12` folder, so the examples can find the file at `../temperature_data.csv`:

```bash
gcc -O2 -o file_generator file_generator.c -lm
./file_generator
```

It created 15,000,000 records and it is about 880 MB. CSV is not pushed because it is too big for GitHub.

## Running the examples

I ran Example_01, Example_02 and Example_03 with 1, 2, 4, 6, 8 and 12 processes, 3 times each, using [run_benchmarks.sh](run_benchmarks.sh). All outputs are in [results/](results/).

```bash
mpirun --bind-to none --oversubscribe -n 12 ./version1
```

I needed `--oversubscribe` because Open MPI allows only 6 processes by default (one per physical core).

## Results

**Total time (seconds)**

| Processes | Example_01 (serial) | Example_02 (independent) | Example_03 (collective + hints) |
|---:|---:|---:|---:|
| 1 | 11.62 | 11.18 | 11.17 |
| 2 | 11.70 | 6.11 | 6.13 |
| 4 | 12.08 | 3.66 | 3.68 |
| 6 | 12.38 | 2.80 | 2.85 |
| 8 | 22.83 | 3.87 | 4.01 |
| 12 | 23.01 | 3.21 | 3.24 |

**Read and write time (seconds)**

| Processes | Ex01 read | Ex02 read | Ex03 read | Ex01 write | Ex02 write | Ex03 write |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 10.82 | 10.63 | 10.62 | 0.305 | 0.084 | 0.084 |
| 2 | 10.95 | 5.58 | 5.60 | 0.298 | 0.309 | 0.310 |
| 4 | 11.32 | 3.13 | 3.10 | 0.299 | 0.446 | 0.465 |
| 6 | 11.62 | 2.26 | 2.26 | 0.302 | 0.477 | 0.538 |
| 8 | 21.78 | 3.06 | 3.15 | 0.355 | 1.959 | 2.086 |
| 12 | 21.96 | 2.41 | 2.38 | 0.358 | 0.792 | 0.819 |

### Screenshots (12 processes)

The screenshots are from becasue I run the separately.

![Example_01 with 12 processes](screenshots/ex01-np12.png)

![Example_02 with 12 processes](screenshots/ex02-np12.png)

![Example_03 with 12 processes](screenshots/ex03-np12.png)

---

## 1. What are the main differences between executions?

The main difference between the executions is who is reading from the file and who is writing to the file.

**Example_01:** only rank 0 reads the CSV and sends the data to the other processes with `MPI_Scatter`. Then it collects everything with `MPI_Gather` and writes it to the file with `fwrite`. While rank 0 is reading and writing, the other processes are just waiting. This is the "Rank 0" strategy from the lecture.

**Example_02:** every process reads only its own part of the CSV, so there is no `MPI_Scatter` and no `MPI_Gather`. All processes open the same output file with `MPI_File_open`, and each one writes its part at its own offset with `MPI_File_write_at`, without waiting for the others.

**Example_03:** it reads like Example_02, but all processes write together with `MPI_File_write_all`. Before writing, every process sets its own part of the file with `MPI_File_set_view`. The file is opened with hints `MPI_Info` and the file size is set before writing with `MPI_File_set_size`.

## 2. What is the difference between execution times?

- Example_01 does not get faster with more processes. It stays at about 12 s, and with 8 and 12 processes it is slower (23 s).
- Example_02 and Example_03 get faster with more processes: from 11 s with 1 process to 2.8 s with 6 processes. With 12 processes they are faster than Example_01 - 3.2 s vs 23 s.
- After 6 processes there is no more speedup, because my CPU has only 6 real cores.
- Most of the time is reading the CSV, and computing takes less than 0.05 s. This program is limited by I/O and not by computation.
- Example_02 and Example_03 have almost the same times.

## 3. Why is there a drastic difference between Example_01 and Example_02/Example_03?

Because in Example_01 everything goes through rank 0:

- Rank 0 reads all 15M records alone while the other processes just wait.
- In Example_02/03 every process reads only its own part, so with 6 processes the reading goes from 11.6 s down to 2.3 s.
- Memory bottleneck is that rank 0 must keep the data of all processes in memory. It is called "memory wall": with bigger data or thousands of processes, one process does not have enough memory.
- All the data goes from rank 0 to the others and then back again, and rank 0 becomes bottleneck.
- Only one process writes.

In Example_02/03 there is no Scatter and no Gather. Every process holds only its own data and all processes read and write at the same time.

With 8 and 12 processes Example_01 got even slower. The waiting processes keep using CPU while they wait in `MPI_Scatter`, and with more processes than cores they slow down rank 0.

## 4. What does Example_03 bring to the table in terms of improvements? (focus on hints)

Example_03 uses collective I/O (`MPI_File_write_all`). 
All processes write together. Instead of every process writing on its own, a few processes (aggregators) collect the data from the others and write it in fewer, bigger blocks. It is that collective operations are the best for performance, because the library can do optimizations like this.

The hints are set in `setup_hints()` with `MPI_Info`:

| Hint | Value | What it does |
|---|---|---|
| `collective_buffering` | `true` | Collect the data on a few processes (aggregators) before writing |
| `cb_buffer_size` | 16 MB | Size of the buffer on each aggregator, so data is written in bigger pieces |
| `cb_nodes` | max 4 | Number of aggregators, the processes that actually write to the file |
| `romio_cb_write` | `enable` | Tells ROMIO to always use collective buffering for writing |

Example_03 also calls `MPI_File_set_size` before writing. This preallocates the file, so it does not have to grow during the writes.

On a real cluster you can also use striping hints (`striping_factor`, `striping_unit`) to spread the file over many disks. Example_03 does not use them.

Hints are only suggestions, and the MPI library can ignore them. I checked this with a small program ([hints_check/print_hints.c](hints_check/print_hints.c), output in [results/hints_in_use.txt](results/hints_in_use.txt)). On my PC Open MPI ignored `romio_cb_write`, because it is a ROMIO hint.

## 5. Comparing Example_02 and Example_03: why is Example_02 better, and when does Example_03 fit better?

On my PC **Example_02 was a little better**. The total time is almost the same, but the write in Example_02 is a bit faster (for example 0.48 s vs 0.54 s with 6 processes).

- Each process already writes one big continuous block of data. Collective buffering is made to join many small writes into big ones, so here it has nothing to improve and only adds extra work (data is first sent to the aggregators, then written).
- `MPI_File_write_all` is collective, so every process has to wait for the slowest one.
- Example_03 shows this as "write variance" (0.66 s with 12 processes). In Example_02 each process just writes and continues.

**When Example_03 is better:**

- On a cluster with many nodes and a parallel filesystem (Lustre, GPFS). If thousands of processes write independently, they all fight for the same file. Collective I/O with a few aggregators solves this.
- When each process writes many small or non-continuous pieces, for example parts of a 2D grid (like Example_04). Collective buffering then joins them into big writes.
- When the hints can be set for the real hardware (number of aggregators, buffer size, striping).