#!/bin/bash
# Runs Example_01..03 with different process counts and saves outputs to results/.
# Usage: ./run_benchmarks.sh   (run from week-12/, temperature_data.csv must exist here)

cd "$(dirname "$0")"
NPS="1 2 4 6 8 12"
REPEATS=3
# Ryzen 5 5500 has 6 cores / 12 hardware threads. Open MPI allows only 6 slots by default,
# so --oversubscribe is needed for 8 and 12 processes. --bind-to none lets Linux place the
# processes (with --use-hwthread-cpus rank 0 and 1 were pinned to the SAME physical core).
MPIRUN="mpirun --mca accelerator null --bind-to none --oversubscribe"
rm -rf results && mkdir -p results

# Delete old outputs before every run. Otherwise fopen("wb") in Example_01 truncates
# an existing file and ext4 (auto_da_alloc) forces it to disk on fclose -> unfair timing.
clean() { rm -f Example_01/output_serial.dat Example_02/output_independent.dat Example_03/output_collective.dat; }

# Hide harmless AMD GPU (HSA) warnings printed by Open MPI
filter() { grep -v -e 'HSA exception' -e 'doorbell' -e '^$'; }

for ex in 1 2 3; do make -s -C Example_0$ex >/dev/null 2>&1; done

for ex in 1 2 3; do
  for np in $NPS; do
    for r in $(seq 1 $REPEATS); do
      out="results/ex0${ex}_np${np}_run${r}.txt"
      echo ">>> Example_0$ex  np=$np  run=$r"
      clean
      (cd Example_0$ex && $MPIRUN -n $np ./version$ex 2>&1) | filter > "$out"
    done
  done
done

# Extra: Example_02/03 with ROMIO instead of Open MPI's default OMPIO,
# because the hints in Example_03 (romio_cb_write, cb_nodes...) are ROMIO hints.
for ex in 2 3; do
  for np in 4 12; do
    for r in $(seq 1 $REPEATS); do
      out="results/ex0${ex}_romio_np${np}_run${r}.txt"
      echo ">>> Example_0$ex (ROMIO)  np=$np  run=$r"
      clean
      (cd Example_0$ex && $MPIRUN --mca io romio341 -n $np ./version$ex 2>&1) | filter > "$out"
    done
  done
done

# Correctness check: all three outputs use the same layout and the same data split
echo ">>> Comparing output files (fresh np=12 run of each example)"
clean
for ex in 1 2 3; do (cd Example_0$ex && $MPIRUN -n 12 ./version$ex >/dev/null 2>&1); done
cmp Example_01/output_serial.dat Example_02/output_independent.dat && echo "ex01 == ex02"
cmp Example_02/output_independent.dat Example_03/output_collective.dat && echo "ex02 == ex03"
echo "DONE"
