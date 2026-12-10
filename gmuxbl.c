/* gmuxbl: user-space CLI for the GmuxBrightness kext. */
#include <stdio.h>
#include <stdlib.h>
#include <IOKit/IOKitLib.h>

int main(int argc, char **argv)
{
	io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("GmuxBrightness"));
	if (!s) { fprintf(stderr, "GmuxBrightness service not found\n"); return 1; }
	io_connect_t conn;
	kern_return_t r = IOServiceOpen(s, mach_task_self(), 0, &conn);
	IOObjectRelease(s);
	if (r != KERN_SUCCESS) { fprintf(stderr, "open failed: 0x%x\n", r); return 1; }

	if (argc > 1) {
		uint64_t val = strtoull(argv[1], NULL, 0);
		uint64_t in[1] = { val };
		r = IOConnectCallScalarMethod(conn, 1, in, 1, NULL, NULL);
		if (r != KERN_SUCCESS) { fprintf(stderr, "set failed: 0x%x\n", r); return 1; }
		printf("set brightness -> %llu\n", val);
	} else {
		uint64_t out[2] = {0, 0};
		uint32_t outcount = 2;
		r = IOConnectCallScalarMethod(conn, 0, NULL, 0, out, &outcount);
		if (r != KERN_SUCCESS) { fprintf(stderr, "get failed: 0x%x\n", r); return 1; }
		printf("brightness %llu / max %llu\n", out[0], out[1]);
	}
	IOServiceClose(conn);
	return 0;
}
