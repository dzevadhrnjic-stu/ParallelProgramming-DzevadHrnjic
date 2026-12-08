# Week 10 - GPU Programming Models

For this assignment, I tried the four programming models using WSL on Windows. My computer has an AMD Ryzen 5 5500 CPU and an AMD Radeon RX 570 graphics card. I could run three examples, but they ran on the CPU. I could not compile the CUDA example.

## OpenMP

The OpenMP example is written in C and uses OpenMP directives. I compiled it with GCC and ran it with GPU offloading disabled, so it used my CPU. The average time was `0.032264 seconds`.

![OpenMP result](screenshots/OpenMP.png)

## OpenACC

This example is also written in C, but it uses OpenACC directives. I compiled it with GCC and set `ACC_DEVICE_TYPE=host`, so it ran on the CPU instead of the GPU. The average time was `0.031530 seconds`.

![OpenACC result](screenshots/OpenACC.png)

## OpenCL

The OpenCL example has a C program and a separate kernel written in OpenCL C. The original program looks for a GPU, but WSL did not show my Radeon card as an OpenCL GPU. `clinfo` showed a CPU device from PoCL, so I tried running the example on my Ryzen CPU instead.

I made copies of the files and changed the program to use the CPU. I also reduced the array size to one million values, changed the helper copy so it would recognize my CPU, and changed the timer to wait for the OpenCL work to finish. The program completed without reporting errors.

The output says `msecs`, but the timer returns seconds. The kernel time was `0.001257 seconds` (1.257 ms), and the data transfer time was `0.004381 seconds` (4.381 ms). This is a CPU result, not a result from my Radeon GPU.

![OpenCL result](screenshots/OpenCL.png)

## CUDA

The CUDA example uses CUDA C++ and is in a `.cu` file. I could not compile it because `nvcc`, the CUDA compiler, is not installed in WSL. My graphics card is also AMD, while CUDA needs an NVIDIA GPU. Installing the compiler would not make my Radeon card support CUDA.

![CUDA result](screenshots/Cuda.png)

## Portability

OpenMP and OpenACC add directives to C code. The same code can be used with different compilers, but running it on a GPU needs a compiler and driver that support that GPU. OpenCL can work with different types of devices, but it still needs a working OpenCL runtime and driver. CUDA is for NVIDIA GPUs, so it does not work on my AMD card.

Being able to use code on another device does not mean it will run at the same speed. The hardware, compiler, driver, and data transfers all affect performance. My OpenMP, OpenACC, and OpenCL results were all from the CPU, so they are not GPU performance results.

## Bonus: How GPUs changed

I learned that GPUs were first made mainly to draw graphics. They had fixed jobs, so they were not easy to use for other kinds of work. Later, programmable shaders gave programmers more control over how graphics were made.

Over time, GPUs got many small processing cores. These cores can work on lots of similar calculations at once, which is useful for science and AI as well as graphics. Tools like CUDA and OpenCL made it possible to write programs for this kind of work.

Newer GPUs also have special parts for ray tracing and AI. In 2026, NVIDIA Rubin and AMD Instinct MI400 are examples of newer GPU designs made for large AI and science tasks. Both use HBM4 memory. The main change is that GPUs have grown from graphics hardware into processors that can do many types of work in parallel.
