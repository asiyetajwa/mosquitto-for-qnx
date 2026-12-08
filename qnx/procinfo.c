/* qnx-procinfo PID: a process's CPU times and virtual memory size, read the QNX way.
 *
 * Prints one line: "<user_ns> <system_ns> <vms_bytes>".
 * CPU times come from devctl(DCMD_PROC_INFO) and the virtual size is the sum of the process's mappings from
 * devctl(DCMD_PROC_MAPINFO), both on /proc/PID/ctl (QNX 8.0; /proc/PID/as on older releases).
 * Opening another process's /proc entry needs root on QNX 8.0, so the test target installs this setuid root;
 * it keeps root only for the open().
 * Used by the minimal psutil stand-in (qnx/psutil-qnx) that two of Mosquitto's upstream tests need.
 */
#define _QNX_SOURCE 1  /* EOK, devctl() and the procfs structures are QNX extensions */
#include <devctl.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/procfs.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	char path[64];
	int fd;
	procfs_info info;
	int count = 0;
	procfs_mapinfo *maps;
	uint64_t vms = 0;

	if(argc != 2){
		fprintf(stderr, "usage: qnx-procinfo PID\n");
		return 2;
	}
	snprintf(path, sizeof(path), "/proc/%s/ctl", argv[1]);
	fd = open(path, O_RDONLY);
	if(fd < 0){
		snprintf(path, sizeof(path), "/proc/%s/as", argv[1]);
		fd = open(path, O_RDONLY);
	}
	if(fd < 0){
		perror(path);
		return 1;
	}
	/* installed setuid root on the test target, because QNX 8.0 refuses an ordinary user's open of /proc/PID/ctl:
	 * give root back as soon as the entry is open */
	if(setuid(getuid()) != 0){
		perror("setuid");
		return 1;
	}
	if(devctl(fd, DCMD_PROC_INFO, &info, sizeof(info), NULL) != EOK){
		perror("DCMD_PROC_INFO");
		return 1;
	}
	if(devctl(fd, DCMD_PROC_MAPINFO, NULL, 0, &count) != EOK || count < 0){
		perror("DCMD_PROC_MAPINFO");
		return 1;
	}
	count += 16; /* the process may map more between the two calls */
	maps = calloc((size_t)count, sizeof(*maps));
	if(maps == NULL || devctl(fd, DCMD_PROC_MAPINFO, maps, (int)(sizeof(*maps) * (size_t)count), &count) != EOK){
		perror("DCMD_PROC_MAPINFO");
		return 1;
	}
	for(int i = 0; i < count; i++){
		vms += maps[i].size;
	}
	printf("%llu %llu %llu\n", (unsigned long long)info.utime, (unsigned long long)info.stime, (unsigned long long)vms);
	return 0;
}
