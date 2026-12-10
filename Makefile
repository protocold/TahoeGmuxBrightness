NAME    := GmuxBrightness
BUILD   ?= build
KEXT    := $(BUILD)/$(NAME).kext
BINARY  := $(KEXT)/Contents/MacOS/$(NAME)
SDK     ?= $(shell xcrun --sdk macosx --show-sdk-path 2>/dev/null)
KHEADERS := $(SDK)/System/Library/Frameworks/Kernel.framework/Headers

CXXFLAGS := -arch x86_64 -mmacosx-version-min=13.0 -isysroot $(SDK) \
	-mkernel -nostdinc -isystem $(KHEADERS) -DKERNEL \
	-std=c++17 -fapple-kext -fno-rtti -fno-exceptions -fno-builtin \
	-mno-red-zone -Os -Wall -Wextra -Wno-unused-parameter \
	-Wno-deprecated-declarations

.PHONY: all clean
all: $(KEXT) gmuxbl

$(BUILD)/obj/$(NAME).o: $(NAME).cpp Makefile
	@mkdir -p $(@D)
	xcrun --sdk macosx clang++ $(CXXFLAGS) -c $< -o $@

$(BINARY): $(BUILD)/obj/$(NAME).o
	@mkdir -p $(@D)
	xcrun --sdk macosx ld -arch x86_64 -kext -undefined dynamic_lookup $< -o $@

$(KEXT): $(BINARY) Info.plist
	@mkdir -p $(KEXT)/Contents
	cp Info.plist $(KEXT)/Contents/Info.plist

clean:
	rm -rf $(BUILD)

gmuxbl: gmuxbl.c
	xcrun --sdk macosx clang -arch x86_64 -isysroot $(SDK) -framework IOKit -framework CoreFoundation -O2 gmuxbl.c -o $(BUILD)/gmuxbl
