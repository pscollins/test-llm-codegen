OUT_LIB ?= ../.toolchain/lib/libperfsim.so
QEMU_INC ?= ../.toolchain/include
CC ?= clang

CFLAGS := -O3 -fPIC -Wall -Wextra -std=c11 -I$(QEMU_INC) $(shell pkg-config --cflags glib-2.0)
LDFLAGS := -shared

.PHONY: all clean

all: $(OUT_LIB)

$(OUT_LIB): src/perfsim.c src/rv64_decode.h $(QEMU_INC)/qemu-plugin.h
	@mkdir -p $(dir $(OUT_LIB))
	$(CC) $(CFLAGS) src/perfsim.c -o $@ $(LDFLAGS)

clean:
	rm -f $(OUT_LIB)
