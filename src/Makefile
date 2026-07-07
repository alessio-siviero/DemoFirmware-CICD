CC      ?= gcc
CFLAGS  ?= -O2 -std=c11 -Wall -Wextra -Werror -Wformat=2 -D_FORTIFY_SOURCE=2
TARGET   = demofirmware

all: $(TARGET)

$(TARGET): main.c version.h
	$(CC) $(CFLAGS) -o $@ main.c

clean:
	rm -f $(TARGET)

.PHONY: all clean
