# Week 09 - BabelStream Results

### CPU - OpenMP

## Results

![CPU OpenMP benchmark output](screenshots/CPURun.png)

### Dedicated GPU - OpenCL

![AMD RX 570 OpenCL benchmark output](screenshots/DedicatedGPURun.png)

I ran BabelStream on the CPU with OpenMP and on the AMD graphics card with
OpenCL. I used double precision, 100 iterations, and an array size of 268.4 MB
(805.3 MB total for the three arrays) in both runs.

| Test | Implementation | Device | Environment |
|---|---|---|---|
| CPU | OpenMP 5.0 | AMD Ryzen 5 5500, 12 threads | Ubuntu on WSL |
| GPU | OpenCL 3.4 | AMD Radeon RX 570 dGPU (`Ellesmere`) | Windows |

For the CPU test, I used the OpenMP Makefile from the Chapter9 BabelStream
repository. I ran the OpenCL test with the course code in `week-09/ocl`. I had
to run the GPU test in Windows because WSL did not detect a usable OpenCL
device.

## Results

The table shows the measured bandwidth in MB/s. The last column compares the
GPU result with the CPU result.

| Kernel | CPU/OpenMP (MB/s) | GPU/OpenCL (MB/s) | GPU/CPU |
|---|---:|---:|---:|
| Copy | 21,136.056 | 169,258.461 | 8.01x |
| Mul | 20,699.526 | 165,833.975 | 8.01x |
| Add | 23,855.502 | 177,697.294 | 7.45x |
| Triad | 23,594.584 | 177,685.532 | 7.53x |
| Dot | 35,822.086 | 180,013.047 | 5.03x |

The RX 570 had higher bandwidth than the CPU for all five kernels. The biggest
difference was for Copy and Mul. Dot had the smallest relative difference.

## Hardware and limitations

My AMD Ryzen 5 5500 does not have integrated graphics. The only GPU I could
test was my dedicated AMD Radeon RX 570, so the OpenCL results are for a dGPU,
not an iGPU.

I ran the CPU test in WSL and the GPU test in Windows. The outputs also show
different BabelStream versions: 5.0 for OpenMP and 3.4 for OpenCL.
