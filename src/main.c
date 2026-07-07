/*
 * DemoFirmware - minimal demo application.
 *
 * Exists so that the lint workflow (cppcheck, clang-format) and CodeQL
 * have real C code to analyse. On the target image it is installed as
 * /usr/bin/demofirmware by the meta-demofirmware layer.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "version.h"

static int self_test(void)
{
    const char *banner = "DemoFirmware";

    if (strlen(banner) == 0) {
        return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}

int main(int argc, char **argv)
{
    if (argc > 1 && strcmp(argv[1], "--version") == 0) {
        printf("%s\n", DEMOFW_VERSION);
        return EXIT_SUCCESS;
    }

    printf("DemoFirmware %s starting\n", DEMOFW_VERSION);

    if (self_test() != EXIT_SUCCESS) {
        fprintf(stderr, "self test failed\n");
        return EXIT_FAILURE;
    }

    printf("DemoFirmware ready\n");
    return EXIT_SUCCESS;
}
