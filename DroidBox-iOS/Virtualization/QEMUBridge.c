//
//  QEMUBridge.c
//  DroidBox-iOS
//
//  Honest C bridge to libqemu-system-aarch64 with thread-safe framebuffer
//  callback registration and a bounded ring buffer for touch/keyboard input.
//  Define DROIDBOX_HAVE_LIBQEMU=1 in Xcode Build Settings only after running
//  Scripts/build.sh on macOS to produce Frameworks/QEMU.xcframework.
//

#include "QEMUBridge.h"

#include <pthread.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

#ifdef __APPLE__
#include <os/proc.h>
#include <sys/sysctl.h>
#include <sys/types.h>
#include <unistd.h>
#endif

#ifndef DROIDBOX_HAVE_LIBQEMU
#define DROIDBOX_HAVE_LIBQEMU 0
#endif

#define DBX_INPUT_QUEUE_CAP 128

static pthread_mutex_t g_vm_mutex = PTHREAD_MUTEX_INITIALIZER;
static bool g_vm_running = false;

static pthread_mutex_t g_display_mutex = PTHREAD_MUTEX_INITIALIZER;
static dbx_framebuffer_callback_t g_fb_callback = NULL;
static void *g_fb_context = NULL;

static pthread_mutex_t g_input_mutex = PTHREAD_MUTEX_INITIALIZER;
static dbx_input_event_t g_input_queue[DBX_INPUT_QUEUE_CAP];
static size_t g_input_head = 0;
static size_t g_input_tail = 0;

#if DROIDBOX_HAVE_LIBQEMU
extern void qemu_init(int argc, char **argv);
extern int qemu_main_loop(void);
extern void qemu_cleanup(int status);
extern void qemu_system_powerdown_request(void);
extern void qemu_system_shutdown_request(int reason);

// Optional weak hooks implemented when embedding QEMU's display/input surface
// (e.g. via utmapp/qemu DisplayChangeListener or local VNC loopback bridge).
__attribute__((weak)) void dbx_platform_push_input_event(const dbx_input_event_t *event);
#endif

bool dbx_qemu_is_linked(void) {
#if DROIDBOX_HAVE_LIBQEMU
    return true;
#else
    return false;
#endif
}

const char *dbx_qemu_version_string(void) {
#if DROIDBOX_HAVE_LIBQEMU
    return "QEMU-iOS (libqemu-system-aarch64 linked)";
#else
    return "Not Linked (build Frameworks/QEMU.xcframework on macOS)";
#endif
}

bool dbx_process_is_traced(void) {
#ifdef __APPLE__
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    struct kinfo_proc info;
    size_t size = sizeof(info);
    memset(&info, 0, sizeof(info));
    if (sysctl(mib, 4, &info, &size, NULL, 0) == 0) {
        return (info.kp_proc.p_flag & P_TRACED) != 0;
    }
#endif
    return false;
}

uint64_t dbx_available_memory_bytes(void) {
#ifdef __APPLE__
    return (uint64_t)os_proc_available_memory();
#else
    return 0;
#endif
}

void dbx_qemu_set_framebuffer_callback(dbx_framebuffer_callback_t cb, void *context) {
    pthread_mutex_lock(&g_display_mutex);
    g_fb_callback = cb;
    g_fb_context = context;
    pthread_mutex_unlock(&g_display_mutex);
}

// Helper for platform display listener when DROIDBOX_HAVE_LIBQEMU=1.
void dbx_internal_notify_framebuffer(
    const uint8_t *bgra_pixels,
    uint32_t width,
    uint32_t height,
    uint32_t stride_bytes
) {
    pthread_mutex_lock(&g_display_mutex);
    dbx_framebuffer_callback_t cb = g_fb_callback;
    void *ctx = g_fb_context;
    pthread_mutex_unlock(&g_display_mutex);

    if (cb != NULL && bgra_pixels != NULL && width > 0 && height > 0) {
        cb(bgra_pixels, width, height, stride_bytes, ctx);
    }
}

dbx_status_t dbx_qemu_send_input_event(const dbx_input_event_t *event) {
    if (event == NULL) {
        return DBX_ERR_INVALID_ARGS;
    }

    pthread_mutex_lock(&g_vm_mutex);
    bool running = g_vm_running;
    pthread_mutex_unlock(&g_vm_mutex);

    if (!running) {
#if !DROIDBOX_HAVE_LIBQEMU
        return DBX_ERR_ENGINE_NOT_LINKED;
#else
        return DBX_ERR_NOT_RUNNING;
#endif
    }

#if DROIDBOX_HAVE_LIBQEMU
    if (dbx_platform_push_input_event != NULL) {
        dbx_platform_push_input_event(event);
        return DBX_OK;
    }
#endif

    pthread_mutex_lock(&g_input_mutex);
    size_t next = (g_input_head + 1) % DBX_INPUT_QUEUE_CAP;
    if (next == g_input_tail) {
        // Drop oldest event to keep UI touch thread non-blocking
        g_input_tail = (g_input_tail + 1) % DBX_INPUT_QUEUE_CAP;
    }
    g_input_queue[g_input_head] = *event;
    g_input_head = next;
    pthread_mutex_unlock(&g_input_mutex);

    return DBX_OK;
}

dbx_status_t dbx_qemu_start(
    int argc,
    const char *const *argv,
    dbx_accel_mode_t accel_mode,
    dbx_log_callback_t log_cb,
    void *context
) {
    if (argc <= 0 || argv == NULL) {
        return DBX_ERR_INVALID_ARGS;
    }

    pthread_mutex_lock(&g_vm_mutex);
    if (g_vm_running) {
        pthread_mutex_unlock(&g_vm_mutex);
        return DBX_ERR_ALREADY_RUNNING;
    }

#if !DROIDBOX_HAVE_LIBQEMU
    (void)accel_mode;
    pthread_mutex_unlock(&g_vm_mutex);
    if (log_cb != NULL) {
        log_cb(
            2,
            "QEMU native library is not linked in this build. Run Scripts/build.sh on macOS "
            "and enable DROIDBOX_HAVE_LIBQEMU=1 to boot a real ARM64 Android guest.",
            context
        );
    }
    return DBX_ERR_ENGINE_NOT_LINKED;
#else
    if (accel_mode == DBX_ACCEL_TCG_JIT && !dbx_process_is_traced()) {
        if (log_cb != NULL) {
            log_cb(
                1,
                "TCG JIT requested without an attached debugger (TXM/CS_DEBUGGED required on iOS). "
                "Caller should either authorize JIT via StikDebug/Xcode or select TCI mode.",
                context
            );
        }
    }

    pthread_mutex_lock(&g_input_mutex);
    g_input_head = 0;
    g_input_tail = 0;
    pthread_mutex_unlock(&g_input_mutex);

    g_vm_running = true;
    pthread_mutex_unlock(&g_vm_mutex);

    if (log_cb != NULL) {
        log_cb(0, "Calling qemu_init() for ARM64 guest...", context);
    }

    qemu_init(argc, (char **)argv);
    int exit_code = qemu_main_loop();
    qemu_cleanup(exit_code);

    pthread_mutex_lock(&g_vm_mutex);
    g_vm_running = false;
    pthread_mutex_unlock(&g_vm_mutex);

    return (exit_code == 0) ? DBX_OK : DBX_ERR_INIT_FAILED;
#endif
}

dbx_status_t dbx_qemu_request_shutdown(void) {
    pthread_mutex_lock(&g_vm_mutex);
    bool running = g_vm_running;
    pthread_mutex_unlock(&g_vm_mutex);

    if (!running) {
        return DBX_ERR_NOT_RUNNING;
    }

#if DROIDBOX_HAVE_LIBQEMU
    qemu_system_powerdown_request();
    return DBX_OK;
#else
    return DBX_ERR_ENGINE_NOT_LINKED;
#endif
}

dbx_status_t dbx_qemu_force_stop(void) {
    pthread_mutex_lock(&g_vm_mutex);
    bool running = g_vm_running;
    pthread_mutex_unlock(&g_vm_mutex);

    if (!running) {
        return DBX_ERR_NOT_RUNNING;
    }

#if DROIDBOX_HAVE_LIBQEMU
    qemu_system_shutdown_request(1 /* SHUTDOWN_CAUSE_HOST_UI */);
    return DBX_OK;
#else
    return DBX_ERR_ENGINE_NOT_LINKED;
#endif
}

bool dbx_qemu_is_running(void) {
    pthread_mutex_lock(&g_vm_mutex);
    bool running = g_vm_running;
    pthread_mutex_unlock(&g_vm_mutex);
    return running;
}
