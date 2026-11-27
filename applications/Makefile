CC ?= gcc
CFLAGS ?= -O2 -Wall -Wextra -std=gnu11 -D_POSIX_C_SOURCE=200809L $(shell pkg-config --cflags gtk+-3.0)
LDFLAGS ?= $(shell pkg-config --libs gtk+-3.0)

TARGETS = samir-settings samir-monitor samir-network samir-software samir-installer samir-power samir-about

all: $(TARGETS)

samir-settings: src/samir_settings.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_settings.c $(LDFLAGS)

samir-monitor: src/samir_monitor.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_monitor.c $(LDFLAGS)

samir-network: src/samir_network.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_network.c $(LDFLAGS)

samir-software: src/samir_software.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_software.c $(LDFLAGS)

samir-installer: src/samir_installer.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_installer.c $(LDFLAGS)

samir-power: src/samir_power.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_power.c $(LDFLAGS)

samir-about: src/samir_about.c src/samir_common.h
	$(CC) $(CFLAGS) -o $@ src/samir_about.c $(LDFLAGS)

clean:
	rm -f $(TARGETS)
