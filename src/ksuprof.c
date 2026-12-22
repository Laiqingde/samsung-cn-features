// 给指定应用关闭 KernelSU 的「卸载模块」（不授予 root）。用法: ksuprof <管理器uid> <包名> <uid> [<包名> <uid>...]
// 依赖 KernelSU v3.3.0 的内部接口（uapi/supercall.h、uapi/app_profile.h），升级 KernelSU 后要复核。
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>
#include <errno.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <sys/syscall.h>

struct root_profile {
    int32_t uid, gid; uint32_t groups_count; int32_t groups[32];
    struct { uint64_t effective, permitted, inheritable; } capabilities;
    char selinux_domain[64]; int32_t namespaces; uint64_t flags;
};
struct app_profile {
    uint32_t version; char key[256]; int32_t curr_uid; bool allow_su;
    union {
        struct { bool use_default; char template_name[256]; struct root_profile profile; } rp;
        struct { bool use_default; bool umount_modules; } nrp;
    };
};
_Static_assert(sizeof(struct app_profile) == 784, "app_profile 大小与 v3.3.0 不符");
_Static_assert(offsetof(struct app_profile, nrp) == 272, "nrp 偏移不符");
#define GET_PROFILE 0xC0004B0Bu
#define SET_PROFILE 0x40004B0Cu

int main(int argc, char **argv) {
    if (argc < 4 || (argc % 2) != 0) { fprintf(stderr, "用法: %s <管理器uid> <包名> <uid>...\n", argv[0]); return 2; }
    int fd = -1, rc = 0;
    syscall(SYS_reboot, 0xDEADBEEF, 0xCAFEBABE, 0, &fd);
    if (fd < 0) { fprintf(stderr, "拿不到 KernelSU 接口\n"); return 1; }
    // 设置接口只接受管理器的 uid
    if (setresuid(atoi(argv[1]), atoi(argv[1]), atoi(argv[1]))) { perror("setresuid"); return 1; }
    for (int i = 2; i + 1 < argc; i += 2) {
        struct app_profile p; memset(&p, 0, sizeof p);
        p.curr_uid = atoi(argv[i + 1]);
        int r = ioctl(fd, GET_PROFILE, &p);
        if (r == 0 && p.allow_su) { printf("%s: 已有 root 授权，不改\n", argv[i]); continue; }
        if (r == 0 && !p.nrp.use_default && !p.nrp.umount_modules) { printf("%s: 已关闭\n", argv[i]); continue; }
        if (r != 0 && errno != ENOENT) { printf("%s: 读取失败 errno=%d\n", argv[i], errno); rc = 1; continue; }
        memset(&p, 0, sizeof p);
        p.version = 4; strncpy(p.key, argv[i], sizeof p.key - 1); p.curr_uid = atoi(argv[i + 1]);
        if (ioctl(fd, SET_PROFILE, &p)) { printf("%s: 设置失败 errno=%d\n", argv[i], errno); rc = 1; continue; }
        printf("%s: 已设置\n", argv[i]);
    }
    return rc;
}
