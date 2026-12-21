// Opens a file with the same hints as Example_03 and prints which hints
// the MPI-IO library actually uses (MPI_File_get_info).
// Build: mpicc -O2 -o print_hints print_hints.c
// Run:   mpirun -n 4 ./print_hints                    (Open MPI default: OMPIO)
//        mpirun --mca io romio341 -n 4 ./print_hints  (ROMIO)
#include <stdio.h>
#include <mpi.h>

int main(int argc, char *argv[]) {
    MPI_Init(&argc, &argv);
    int rank, nprocs;
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &nprocs);

    MPI_Info info;
    MPI_Info_create(&info);
    MPI_Info_set(info, "collective_buffering", "true");
    MPI_Info_set(info, "cb_buffer_size", "16777216");
    char cb_nodes[32];
    sprintf(cb_nodes, "%d", (nprocs < 4) ? nprocs : 4);
    MPI_Info_set(info, "cb_nodes", cb_nodes);
    MPI_Info_set(info, "romio_cb_write", "enable");

    MPI_File fh;
    MPI_File_open(MPI_COMM_WORLD, "hints_test.dat",
                  MPI_MODE_CREATE | MPI_MODE_WRONLY | MPI_MODE_DELETE_ON_CLOSE, info, &fh);

    MPI_Info used;
    MPI_File_get_info(fh, &used);
    if (rank == 0) {
        int nkeys;
        MPI_Info_get_nkeys(used, &nkeys);
        printf("Hints in use (%d):\n", nkeys);
        for (int i = 0; i < nkeys; i++) {
            char key[MPI_MAX_INFO_KEY + 1], val[MPI_MAX_INFO_VAL + 1];
            int flag;
            MPI_Info_get_nthkey(used, i, key);
            MPI_Info_get(used, key, MPI_MAX_INFO_VAL, val, &flag);
            printf("  %-28s = %s\n", key, val);
        }
    }
    MPI_Info_free(&used);
    MPI_File_close(&fh);
    MPI_Info_free(&info);
    MPI_Finalize();
    return 0;
}
